import QtQuick
import "../" as Theme

// a small square-shouldered switch
Rectangle {
    id: root
    property bool on: false
    signal flipped()
    width: 32; height: 19; radius: 6
    color: on ? Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.55) : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.09)
    Behavior on color { ColorAnimation { duration: 140 } }
    Rectangle {
        x: root.on ? 16 : 3; y: 3; width: 13; height: 13; radius: 4
        color: root.on ? Theme.Shizuku.light ? Theme.Shizuku.bg : Theme.Shizuku.fg : Theme.Shizuku.muted
        Behavior on x { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
    }
    MouseArea { anchors { fill: parent; margins: -8 } cursorShape: Qt.PointingHandCursor; onClicked: root.flipped() }
}
