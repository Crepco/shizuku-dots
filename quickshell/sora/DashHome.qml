import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import "../" as Theme

// Time, weather over the month, how the machine is doing, and the music.
Item {
    id: root
    implicitWidth: 816
    implicitHeight: 316
    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property date now: clock.date

    // ── time ──
    Panel {
        width: 132; height: 316
        Column {
            anchors.centerIn: parent
            spacing: 2
            Repeater {
                model: [Qt.formatTime(root.now, "hh ap").slice(0, 2), Qt.formatTime(root.now, "mm")]
                Text {
                    required property string modelData
                    required property int index
                    anchors.horizontalCenter: parent?.horizontalCenter
                    text: modelData
                    color: index ? Theme.Shizuku.peach : Theme.Shizuku.fg
                    font.family: Theme.Fonts.display; font.pixelSize: 68; font.weight: Font.DemiBold
                    lineHeight: 0.92
                }
            }
            Say { anchors.horizontalCenter: parent.horizontalCenter; topPadding: 6; size: 13; color: Theme.Shizuku.muted; text: Qt.formatTime(root.now, "ap") }
            Say { anchors.horizontalCenter: parent.horizontalCenter; topPadding: 12; size: 14; font.weight: Font.DemiBold; text: Qt.formatDate(root.now, "dddd") }
            Say { anchors.horizontalCenter: parent.horizontalCenter; size: 13; color: Theme.Shizuku.fgDim; text: Qt.formatDate(root.now, "d MMMM") }
        }
    }

    // ── weather ──
    Panel {
        x: 144; width: 318; height: 82
        Sym { x: 20; height: parent.height; width: 44; size: 40; text: Theme.Weather.icon; color: Theme.Shizuku.cream }
        Text {
            id: deg
            x: 80; anchors.verticalCenter: parent.verticalCenter
            text: Theme.Weather.ready ? Math.round(Theme.Weather.temp) + "°" : "–"
            color: Theme.Shizuku.fg; font.family: Theme.Fonts.display; font.pixelSize: 36; font.weight: Font.DemiBold
        }
        Column {
            anchors { left: deg.right; leftMargin: 14; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
            spacing: 2
            Say { width: parent.width; size: 14; font.weight: Font.DemiBold; text: Theme.Weather.label }
            Say { width: parent.width; size: 12; color: Theme.Shizuku.fgDim; text: Theme.Weather.outlook }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Theme.Controls.dashTab = 2 }
    }

    // ── the month; scroll to turn the page, click its name to come back ──
    Panel {
        id: cal
        x: 144; y: 94; width: 318; height: 222
        property int off: 0
        readonly property date first: new Date(root.now.getFullYear(), root.now.getMonth() + off, 1)
        readonly property int lead: (first.getDay() + 6) % 7
        Say {
            x: 20; y: 12; size: 13; font.weight: Font.DemiBold
            color: Theme.Shizuku.peach
            text: Qt.formatDate(cal.first, cal.off === 0 ? "MMMM" : "MMMM yyyy")
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: cal.off = 0 }
        }
        Row {
            anchors { right: parent.right; rightMargin: 12; top: parent.top; topMargin: 6 }
            Repeater {
                model: ["\u{F0141}", "\u{F0142}"]
                Tap { required property string modelData; required property int index; width: 28; height: 28; radius: 9; onTapped: cal.off += index ? 1 : -1; Sym { anchors.centerIn: parent; size: 18; text: modelData; color: Theme.Shizuku.fgDim } }
            }
        }
        Grid {
            x: 12; y: 38
            columns: 7
            Repeater {
                model: ["M", "T", "W", "T", "F", "S", "S"]
                Say { required property string modelData; width: 42; height: 22; size: 11; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: modelData; color: Theme.Shizuku.muted }
            }
            Repeater {
                model: 42
                Item {
                    id: day
                    required property int index
                    readonly property date d: new Date(cal.first.getFullYear(), cal.first.getMonth(), 1 - cal.lead + index)
                    readonly property bool mine: d.getMonth() === cal.first.getMonth()
                    readonly property bool today: d.toDateString() === root.now.toDateString()
                    width: 42; height: 25
                    Rectangle { anchors.centerIn: parent; visible: day.today; width: 30; height: 24; radius: 9; color: Theme.Shizuku.peach }
                    Say { anchors.centerIn: parent; size: 13; text: day.d.getDate(); color: day.today ? Theme.Shizuku.bg : day.mine ? Theme.Shizuku.fg : Theme.Shizuku.borderMid; font.weight: day.today ? Font.Bold : Font.Medium }
                }
            }
        }
        Theme.WheelSteps { id: notch }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.NoButton; onWheel: e => { const n = notch.take(e); if (n) cal.off -= n } }
    }

    // ── processor, memory, storage ──
    Panel {
        x: 474; width: 112; height: 316
        Row {
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; bottom: parent.bottom; topMargin: 18; bottomMargin: 14 }
            spacing: 14
            Repeater {
                model: [ { v: Theme.SysStats.cpu, g: "\u{F0EE0}", c: Theme.Shizuku.peach }, { v: Theme.SysStats.mem, g: "\u{F035B}", c: Theme.Shizuku.cream }, { v: Theme.SysStats.disk, g: "\u{F02CA}", c: Theme.Shizuku.slateBlue } ].length
                Item {
                    id: res
                    required property int index
                    readonly property real v: [Theme.SysStats.cpu, Theme.SysStats.mem, Theme.SysStats.disk][index]
                    readonly property color c: [Theme.Shizuku.peach, Theme.Shizuku.cream, Theme.Shizuku.slateBlue][index]
                    width: 18; height: parent.height
                    Rectangle {
                        width: 10; anchors.horizontalCenter: parent.horizontalCenter; height: parent.height - 32; radius: 5; color: Theme.Shizuku.surface
                        Rectangle {
                            anchors.bottom: parent.bottom; width: parent.width; radius: 5; color: res.c
                            height: Math.max(10, parent.height * res.v / 100)
                            Behavior on height { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
                        }
                    }
                    Sym { anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter } size: 17; text: ["\u{F0EE0}", "\u{F035B}", "\u{F02CA}"][res.index]; color: res.c }
                }
            }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Theme.Controls.dashTab = 3 }
    }

    // ── music ──
    Panel {
        x: 598; width: 218; height: 316
        Item {
            id: disc
            anchors.horizontalCenter: parent.horizontalCenter
            y: 16; width: 128; height: 128
            Theme.Pie { anchors.fill: parent; from: -150; sweep: 300; value: Theme.Media.progress; thickness: 5; color: Theme.Shizuku.peach; track: Theme.Shizuku.surface }
            ClippingRectangle {
                anchors.centerIn: parent; width: 106; height: 106; radius: 53
                color: Theme.Shizuku.surface
                Sym { anchors.centerIn: parent; size: 34; text: "\u{F075A}"; color: Theme.Shizuku.borderMid }
                Image { anchors.fill: parent; source: Theme.Media.art; sourceSize.width: 212; fillMode: Image.PreserveAspectCrop; asynchronous: true }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Theme.Controls.dashTab = 1 }
        }
        Say { id: tt; x: 14; y: 150; width: parent.width - 28; horizontalAlignment: Text.AlignHCenter; size: 14; font.weight: Font.DemiBold; text: Theme.Media.player ? Theme.Media.title : "Nothing playing" }
        Say { x: 14; y: 170; width: parent.width - 28; horizontalAlignment: Text.AlignHCenter; size: 12; color: Theme.Shizuku.fgDim; text: Theme.Media.artist }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 193; spacing: 6
            visible: Theme.Media.player !== null
            Repeater {
                model: 3
                Tap {
                    required property int index
                    width: index === 1 ? 44 : 34; height: 34; radius: 12
                    on: index === 1
                    onTapped: { const p = Theme.Media.player; index === 0 ? p.previous() : index === 1 ? p.togglePlaying() : p.next() }
                    Sym { anchors.centerIn: parent; size: 18; color: parent.ink; text: parent.index === 0 ? "\u{F04AE}" : parent.index === 2 ? "\u{F04AD}" : Theme.Media.playing ? "\u{F03E4}" : "\u{F040A}" }
                }
            }
        }
        Theme.Dancer { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 6 } who: Theme.Crew.walker(1); size: Theme.Media.player ? 76 : 116; hop: 6 }
    }
}
