import QtQuick
import QtQuick.Layouts
import "../" as Theme
import "../dashboard"

// The island while a timer runs, and when it rings.
RowLayout {
    id: root
    property bool short: false          // beside a song: only the ring and the number
    readonly property var ringing: Theme.Timers.ringing
    readonly property var t: Theme.Timers.next
    height: 26
    spacing: 8

    Ring {
        visible: root.ringing === null
        implicitWidth: 18; implicitHeight: 18; thickness: 3
        // whole steps, so the bar isn't redrawn for changes nobody can see
        value: root.t ? Math.ceil(Theme.Timers.part(root.t) * 60) / 60 : 0
    }
    Text {
        id: bell
        visible: root.ringing !== null
        text: "\u{F0020}"
        color: Theme.Shizuku.peach
        font.family: Theme.Fonts.mono; font.pixelSize: 17
        SequentialAnimation on rotation {
            running: bell.visible; loops: Animation.Infinite; alwaysRunToEnd: true
            NumberAnimation { to: 14; duration: 90 } NumberAnimation { to: -14; duration: 140 }
            NumberAnimation { to: 10; duration: 120 } NumberAnimation { to: 0; duration: 100 }
            PauseAnimation { duration: 900 }
        }
    }
    Text {
        visible: root.ringing === null
        text: root.t ? Theme.Timers.clock(Theme.Timers.left(root.t)) : ""
        color: Theme.Shizuku.fg
        font.family: Theme.Fonts.mono; font.pixelSize: Theme.Fonts.sizeMd; font.weight: Font.Bold
    }
    Text {
        visible: !root.short && text !== ""
        Layout.maximumWidth: 180
        text: root.ringing ? (root.ringing.label || "Time's up") : root.t?.label ?? ""
        textFormat: Text.PlainText
        color: root.ringing ? Theme.Shizuku.fg : Theme.Shizuku.fgDim
        font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm + 1; font.weight: Font.DemiBold
        elide: Text.ElideRight
    }
    Repeater {
        model: root.ringing && !root.short ? [["5 more", () => Theme.Timers.snooze(5)], ["Done", () => Theme.Timers.hush()]] : []
        Rectangle {
            id: b
            required property var modelData
            required property int index
            implicitWidth: bt.implicitWidth + 18; implicitHeight: 24; radius: 8
            color: bma.containsMouse ? Theme.Shizuku.peach : Theme.Shizuku.alpha(Theme.Shizuku.peach, index ? 0.28 : 0.12)
            Behavior on color { ColorAnimation { duration: 120 } }
            Text { id: bt; anchors.centerIn: parent; text: b.modelData[0]; color: bma.containsMouse ? Theme.Shizuku.bg : Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm; font.weight: Font.Bold }
            MouseArea { id: bma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.modelData[1]() }
        }
    }
}
