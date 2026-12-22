import QtQuick
import "../" as Theme

// A pressable surface: a faint veil on hover, a little more when held, and a small
// give under the finger.
Rectangle {
    id: root
    property bool on: false
    property color fill: "transparent"
    property color fillOn: Theme.Shizuku.peach
    property color veil: on ? Theme.Shizuku.bg : Theme.Shizuku.fg
    readonly property bool hot: ma.containsMouse
    readonly property color ink: on ? Theme.Shizuku.bg : Theme.Shizuku.fg
    signal tapped()
    signal held()
    radius: 12
    color: Qt.tint(on ? fillOn : fill, Theme.Shizuku.alpha(veil, ma.pressed ? 0.16 : ma.containsMouse ? 0.08 : 0))
    Behavior on color { ColorAnimation { duration: 140 } }
    scale: ma.pressed ? 0.96 : 1
    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: e => e.button === Qt.RightButton ? root.held() : root.tapped()
    }
}
