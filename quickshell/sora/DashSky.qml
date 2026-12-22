import QtQuick
import "../" as Theme

// Now on the left, the next day in three-hour steps, and the week as bars on one scale.
Item {
    id: root
    implicitWidth: 780
    implicitHeight: 304
    readonly property var w: Theme.Weather
    Panel {
        width: 212; height: parent.height
        Column {
            anchors.centerIn: parent
            spacing: 2
            Sym { anchors.horizontalCenter: parent.horizontalCenter; size: 68; text: root.w.icon; color: Theme.Shizuku.cream }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(root.w.temp) + "°"; color: Theme.Shizuku.fg; font.family: Theme.Fonts.display; font.pixelSize: 54; font.weight: Font.DemiBold }
            Say { anchors.horizontalCenter: parent.horizontalCenter; size: 15; font.weight: Font.DemiBold; text: root.w.label }
            Say { anchors.horizontalCenter: parent.horizontalCenter; width: 180; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; maximumLineCount: 2; size: 12; color: Theme.Shizuku.fgDim; text: root.w.outlook }
            Say { anchors.horizontalCenter: parent.horizontalCenter; topPadding: 10; size: 12; color: Theme.Shizuku.muted; text: root.w.city }
        }
    }
    Panel {
        x: 224; width: 556; height: 118
        Row {
            anchors.centerIn: parent
            Repeater {
                model: root.w.hours.filter((h, i) => i % 3 === 0).slice(0, 8)
                Column {
                    required property var modelData
                    required property int index
                    width: 66; spacing: 5
                    Say { anchors.horizontalCenter: parent.horizontalCenter; size: 12; color: parent.index ? Theme.Shizuku.fgDim : Theme.Shizuku.peach; text: parent.index ? root.w.hourName(parent.modelData.date) : "Now" }
                    Sym { anchors.horizontalCenter: parent.horizontalCenter; size: 24; text: root.w.glyph(parent.modelData.code, parent.modelData.day); color: Theme.Shizuku.cream }
                    Say { anchors.horizontalCenter: parent.horizontalCenter; size: 14; font.weight: Font.DemiBold; text: Math.round(parent.modelData.temp) + "°" }
                    Say { anchors.horizontalCenter: parent.horizontalCenter; size: 11; color: Theme.Shizuku.slateBlue; opacity: parent.modelData.rain >= 10 ? 1 : 0; text: parent.modelData.rain + " %" }
                }
            }
        }
    }
    Panel {
        x: 224; y: 130; width: 556; height: 174
        readonly property real lo: Math.min(...root.w.days.map(d => d.lo))
        readonly property real hi: Math.max(...root.w.days.map(d => d.hi))
        id: week
        Row {
            anchors.centerIn: parent
            Repeater {
                model: root.w.days
                Item {
                    id: d
                    required property var modelData
                    required property int index
                    width: 75; height: 150
                    function at(t) { return 46 + 64 * (1 - (t - week.lo) / Math.max(1, week.hi - week.lo)) }
                    Say { anchors.horizontalCenter: parent.horizontalCenter; size: 12; color: d.index ? Theme.Shizuku.fgDim : Theme.Shizuku.peach; text: d.index ? Qt.formatDate(d.modelData.date, "ddd") : "Today" }
                    Rectangle { x: 34; width: 7; radius: 3.5; y: d.at(d.modelData.hi); height: Math.max(7, d.at(d.modelData.lo) - y); gradient: Gradient { GradientStop { position: 0; color: Theme.Shizuku.peach } GradientStop { position: 1; color: Theme.Shizuku.slateBlue } } }
                    Say { anchors.horizontalCenter: parent.horizontalCenter; y: d.at(d.modelData.hi) - 19; size: 13; font.weight: Font.DemiBold; text: Math.round(d.modelData.hi) + "°" }
                    Say { anchors.horizontalCenter: parent.horizontalCenter; y: Math.max(d.at(d.modelData.lo), d.at(d.modelData.hi) + 7) + 2; size: 12; color: Theme.Shizuku.muted; text: Math.round(d.modelData.lo) + "°" }
                    Sym { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom } size: 19; text: root.w.glyph(d.modelData.code, true); color: Theme.Shizuku.cream }
                }
            }
        }
    }
}
