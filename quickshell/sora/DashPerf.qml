import QtQuick
import "../" as Theme

// Three gauges with their openings at the bottom, the middle one larger, and the network underneath.
Item {
    id: root
    implicitWidth: 760
    implicitHeight: 296
    readonly property var s: Theme.SysStats
    component Gauge: Item {
        id: g
        property real value: 0
        property string big: ""
        property string what: ""
        property string more: ""
        property color tone: Theme.Shizuku.peach
        Theme.Pie {
            anchors.fill: parent; from: -135; sweep: 270; thickness: g.width * 0.05
            value: g.shown; color: g.tone; track: Theme.Shizuku.surface
        }
        property real shown: value
        Behavior on shown { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
        Component.onCompleted: { const v = value; shown = 0; shown = Qt.binding(() => g.value) }
        Column {
            anchors.centerIn: parent
            spacing: 0
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: g.big; color: Theme.Shizuku.fg; font.family: Theme.Fonts.display; font.pixelSize: g.width * 0.21; font.weight: Font.DemiBold }
            Say { anchors.horizontalCenter: parent.horizontalCenter; size: 13; color: Theme.Shizuku.fgDim; text: g.what }
        }
        Say { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: g.width * 0.03 } size: 13; font.weight: Font.DemiBold; color: g.tone; text: g.more }
    }
    Gauge { x: 26; y: 24; width: 196; height: 196; value: root.s.mem / 100; tone: Theme.Shizuku.cream; big: root.s.memUsed.toFixed(1); what: "GiB in use"; more: Math.round(root.s.mem) + " %" }
    Gauge { x: 266; y: 0; width: 228; height: 228; value: root.s.cpu / 100; big: Math.round(root.s.cpu) + " %"; what: "Processor"; more: root.s.temp > 0 ? Math.round(root.s.temp) + " °C" : ""; tone: root.s.temp >= 85 ? Theme.Shizuku.rose : Theme.Shizuku.peach }
    Gauge { x: 538; y: 24; width: 196; height: 196; value: root.s.disk / 100; tone: Theme.Shizuku.slateBlue; big: Math.round(root.s.diskUsed); what: "GiB on disk"; more: Math.round(root.s.disk) + " %" }
    Row {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
        spacing: 12
        component Fact: Panel {
            property string glyph
            property string said
            property color tone: Theme.Shizuku.fgDim
            width: Math.max(150, r.width + 32); height: 40; radius: 13
            Row { id: r; anchors.centerIn: parent; spacing: 9
                Sym { anchors.verticalCenter: parent.verticalCenter; size: 16; text: parent.parent.glyph; color: parent.parent.tone }
                Say { anchors.verticalCenter: parent.verticalCenter; size: 13; text: parent.parent.said } }
        }
        Fact { glyph: "\u{F01DA}"; said: root.s.fmtRate(root.s.rx); tone: Theme.Shizuku.peach }
        Fact { glyph: "\u{F0552}"; said: root.s.fmtRate(root.s.tx); tone: Theme.Shizuku.cream }
        Fact { glyph: "\u{F0954}"; said: "Up " + root.s.uptime }
    }
}
