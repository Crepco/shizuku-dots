import QtQuick
import Quickshell.Services.UPower
import "../" as Theme

// Volume and brightness side by side, as tall sliders you can also drag. A charger
// or a change of window layout shows itself here too.
Item {
    id: root
    readonly property var o: Theme.OsdState
    property string type: o.type
    Connections { target: root.o; function onTypeChanged() { if (root.o.type) root.type = root.o.type } }
    readonly property bool pair: type === "volume" || type === "brightness"
    implicitWidth: pair ? 120 : 132
    implicitHeight: pair ? 268 : 132

    component Tube: Item {
        id: tube
        property real value: 0                // 0 … 1
        property string icon: ""
        property color tone: Theme.Shizuku.peach
        property bool lead: false             // the one being changed
        signal moved(real v)
        width: 40; height: 236
        Rectangle {
            anchors.fill: parent
            radius: 14
            color: Theme.Shizuku.surface
            Rectangle {
                id: fill
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height: 40 + (parent.height - 40) * Math.max(0, Math.min(1, tube.value))
                radius: 14
                color: tube.lead ? tube.tone : Theme.Shizuku.alpha(tube.tone, 0.45)
                Behavior on height { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation { duration: 200 } }
                Sym { width: 40; height: 40; size: 18; text: tube.icon; color: Theme.Shizuku.bg }
            }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            function put(e) { tube.moved(Math.max(0, Math.min(1, 1 - (e.y - 20) / (height - 40)))) }
            onPressed: e => put(e)
            onPositionChanged: e => { if (pressed) put(e) }
        }
    }

    Row {
        visible: root.pair
        anchors.centerIn: parent
        spacing: 8
        Tube {
            readonly property var a: root.o.sink?.audio ?? null
            readonly property real v: a?.volume ?? 0
            lead: root.type === "volume"
            value: a?.muted ? 0 : v
            icon: a?.muted || v === 0 ? "\u{F075F}" : v < 0.34 ? "\u{F057F}" : v < 0.67 ? "\u{F0580}" : "\u{F057E}"
            onMoved: x => { if (a) { a.muted = false; a.volume = x } root.o.show("volume") }
        }
        Tube {
            lead: root.type === "brightness"
            tone: Theme.Shizuku.cream
            value: Theme.Brightness.percent / 100
            icon: "\u{F00E0}"
            onMoved: x => { Theme.Brightness.setPercent(x * 100); root.o.show("brightness") }
        }
    }
    Column {
        visible: !root.pair
        anchors.centerIn: parent
        spacing: 12
        Theme.LayoutGlyph { visible: root.type === "layout"; anchors.horizontalCenter: parent.horizontalCenter; scale: 1.5; layout: Theme.Layouts.shown; color: Theme.Shizuku.peach }
        Sym { visible: root.type === "power"; anchors.horizontalCenter: parent.horizontalCenter; size: 34; text: root.o.icon; color: root.o.tone }
        Say {
            anchors.horizontalCenter: parent.horizontalCenter
            size: 15; font.weight: Font.DemiBold
            text: root.type === "layout" ? Theme.Layouts.nameOf(Theme.Layouts.shown) : Math.round(root.o.value) + " %"
        }
    }
}
