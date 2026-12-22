import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import "../" as Theme
import "../sky"

// Weather tab. The sky outside, wall to wall, with the next 24 hours drawn
// across it: move over the line and the sky becomes that hour. The week stands
// underneath as slats.
ColumnLayout {
    id: root
    spacing: 12

    readonly property var hours: Theme.Weather.hours
    property int peek: -1
    readonly property var shown: hours[peek] ?? null

    ClippingRectangle {
        id: view
        Layout.fillWidth: true
        Layout.preferredHeight: 268
        radius: 12
        color: Theme.Shizuku.surface

        Sky { anchors.fill: parent; at: root.shown; detail: 1.1 }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: "#2015131a" }
                GradientStop { position: 0.45; color: "#1015131a" }
                GradientStop { position: 1; color: "#a015131a" }
            }
        }

        Row {
            x: 24; y: 12
            spacing: 18
            Text {
                id: big
                text: !Theme.Weather.ready ? "--°" : Math.round(root.shown?.temp ?? Theme.Weather.temp) + "°"
                color: "#f8f3f1"
                font.family: Theme.Fonts.family; font.pixelSize: 96; font.weight: Font.Black; font.letterSpacing: -4
            }
            Column {
                anchors.verticalCenter: big.verticalCenter
                spacing: 1
                Text {
                    text: root.shown ? Theme.Weather.describe(root.shown.code) : Theme.Weather.ready ? Theme.Weather.label : "Waiting for the forecast"
                    color: "#f8f3f1"
                    font.family: Theme.Fonts.family; font.pixelSize: 24; font.weight: Font.ExtraBold
                }
                Text {
                    text: root.shown ? (root.peek === 0 ? "This hour" : "At " + Theme.Weather.hourName(root.shown.date)) + (root.shown.rain >= 5 ? ", " + root.shown.rain + "% chance of rain" : "")
                        : Theme.Weather.outlook
                    color: "#d8f8f3f1"
                    font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd; font.weight: Font.DemiBold
                }
            }
        }
        // facts, upper right
        Row {
            anchors { right: parent.right; top: parent.top; margins: 22 }
            spacing: 26
            visible: Theme.Weather.ready
            Fact { name: "Feels like"; value: Math.round(Theme.Weather.feels) + "°" }
            Fact { name: "Humidity"; value: Theme.Weather.humidity + "%" }
            Fact { name: "Wind"; value: Math.round(Theme.Weather.wind) + " km/h" }
            Fact { name: "UV today"; value: Math.round(Theme.Weather.uv) }
            Fact { name: Theme.Weather.isDay ? "Sunset" : "Sunrise"; value: Theme.Weather.clockOf(Theme.Weather.isDay ? Theme.Weather.sunset : Theme.Weather.sunrise) }
        }

        // ── the next 24 hours ──
        Item {
            id: line
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 30; rightMargin: 30; bottomMargin: 10 }
            height: 124
            visible: root.hours.length > 2
            readonly property var temps: root.hours.map(h => h.temp)
            readonly property real lo: Math.min(...temps)
            readonly property real hi: Math.max(...temps)
            function px(i) { return i * width / Math.max(1, root.hours.length - 1) }
            function py(t) { return 22 + (1 - (t - lo) / Math.max(1, hi - lo)) * 48 }

            Canvas {
                id: curve
                anchors.fill: parent
                readonly property var src: [line.temps, width, Theme.Shizuku.light]
                onSrcChanged: requestPaint()
                onPaint: {
                    const g = getContext("2d"); g.reset()
                    const n = root.hours.length
                    if (n < 3) return
                    const X = i => line.px(i), Y = i => line.py(line.temps[i])
                    g.beginPath(); g.moveTo(X(0), Y(0))
                    for (let i = 0; i < n - 1; i++) {       // smooth, without overshooting
                        const m = (X(i) + X(i + 1)) / 2
                        g.bezierCurveTo(m, Y(i), m, Y(i + 1), X(i + 1), Y(i + 1))
                    }
                    g.lineWidth = 2.5; g.strokeStyle = "rgba(255,248,244,0.92)"; g.lineCap = "round"; g.stroke()
                    g.lineTo(X(n - 1), 96); g.lineTo(X(0), 96); g.closePath()
                    const f = g.createLinearGradient(0, 14, 0, 96)
                    f.addColorStop(0, "rgba(255,248,244,0.26)"); f.addColorStop(1, "rgba(255,248,244,0)")
                    g.fillStyle = f; g.fill()
                }
            }
            Repeater {
                model: root.hours.length
                Item {
                    required property int index
                    readonly property var h: root.hours[index]
                    x: line.px(index)
                    Text {      // the temperature, every third hour
                        visible: index % 3 === 0 && index !== root.peek
                        x: -width / 2; y: line.py(parent.h.temp) - 20
                        text: Math.round(parent.h.temp) + "°"
                        color: "#e8f8f3f1"
                        font.family: Theme.Fonts.mono; font.pixelSize: 11; font.weight: Font.Bold
                    }
                    Text {
                        visible: index % 3 === 0
                        x: -width / 2; y: 104
                        text: index === 0 ? "now" : Theme.Weather.hourName(parent.h.date)
                        color: "#c0f8f3f1"
                        font.family: Theme.Fonts.family; font.pixelSize: 11; font.weight: Font.DemiBold
                    }
                    Theme.Slab {      // chance of rain
                        x: -width / 2; y: 96 - height
                        visible: parent.h.rain >= 5
                        width: 13; height: Math.max(3, parent.h.rain * 0.26)
                        radius: 1.5
                        color: "#a8c6ea"
                        opacity: 0.75
                    }
                }
            }
            // the hour being looked at
            Item {
                visible: root.shown !== null
                x: line.px(Math.max(0, root.peek))
                Behavior on x { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
                Rectangle { x: -0.75; y: 0; width: 1.5; height: 96; color: "#80f8f3f1" }
                Rectangle { x: -6; y: line.py(root.shown?.temp ?? line.lo) - 6; width: 12; height: 12; radius: 6; color: "#f8f3f1"; border.width: 3; border.color: Theme.Shizuku.peach }
            }
            MouseArea {
                anchors.fill: parent
                anchors.margins: -20
                hoverEnabled: true
                onPositionChanged: m => root.peek = Math.max(0, Math.min(root.hours.length - 1, Math.round((m.x - 20) / line.width * (root.hours.length - 1))))
                onExited: root.peek = -1
            }
        }
    }

    // ── the week ──
    Item {
        id: week
        Layout.fillWidth: true
        Layout.preferredHeight: 104
        readonly property var days: Theme.Weather.days
        readonly property real lean: Theme.Shizuku.lean * height
        readonly property real step: (width - lean + 6) / 7
        readonly property real lo: Math.min(...days.map(d => d.lo))
        readonly property real hi: Math.max(...days.map(d => d.hi))
        Repeater {
            model: week.days
            Theme.Slab {
                id: dayTile
                required property var modelData
                required property int index
                x: index * week.step
                width: week.step + week.lean - 6; height: week.height
                radius: 8
                color: index === 0 ? Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.20) : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.055)
                Text {
                    x: parent.width / 2 - width / 2 + 13; y: 10
                    text: dayTile.index === 0 ? "Today" : Qt.formatDate(dayTile.modelData.date, "dddd").slice(0, 3)
                    color: dayTile.index === 0 ? Theme.Shizuku.peach : Theme.Shizuku.fgDim
                    font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm; font.weight: Font.ExtraBold
                }
                Text {
                    x: parent.width / 2 - width / 2 - 14; y: 34
                    text: Theme.Weather.glyph(dayTile.modelData.code, true)
                    color: Theme.Shizuku.cream
                    font.family: Theme.Fonts.mono; font.pixelSize: 28
                }
                Text {
                    x: parent.width / 2 + 10; y: 34
                    text: Math.round(dayTile.modelData.hi) + "°"
                    color: Theme.Shizuku.fg
                    font.family: Theme.Fonts.family; font.pixelSize: 21; font.weight: Font.Black
                }
                // where this day sits in the week's range
                Item {
                    x: parent.width / 2 - width / 2 - 9; y: 76
                    width: 74; height: 14
                    Text { text: Math.round(dayTile.modelData.lo) + "°"; color: Theme.Shizuku.muted; font.family: Theme.Fonts.mono; font.pixelSize: 10; anchors.verticalCenter: parent.verticalCenter }
                    Rectangle {
                        x: 26; anchors.verticalCenter: parent.verticalCenter
                        width: 50; height: 4; radius: 2
                        color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.10)
                        Rectangle {
                            readonly property real span: Math.max(1, week.hi - week.lo)
                            x: (dayTile.modelData.lo - week.lo) / span * parent.width
                            width: Math.max(4, (dayTile.modelData.hi - dayTile.modelData.lo) / span * parent.width)
                            height: 4; radius: 2
                            gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Theme.Shizuku.slateBlue } GradientStop { position: 1; color: Theme.Shizuku.peach } }
                        }
                    }
                }
            }
        }
        Text {
            anchors.centerIn: parent
            visible: week.days.length === 0
            text: "The week shows up here once you're online"
            color: Theme.Shizuku.muted
            font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd
        }
    }

    component Fact: Column {
        property string name: ""
        property var value: ""
        spacing: -1
        Text { text: parent.name; color: "#c0f8f3f1"; font.family: Theme.Fonts.family; font.pixelSize: 11; font.weight: Font.DemiBold }
        Text { text: parent.value; color: "#f8f3f1"; font.family: Theme.Fonts.family; font.pixelSize: 16; font.weight: Font.ExtraBold }
    }
}
