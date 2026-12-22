import QtQuick
import "../" as Theme

// Flat round button for the players.
Rectangle {
    id: root
    property string glyph: ""
    property bool big: false
    property bool on: false
    property color accent: Theme.Media.accent
    signal tapped()
    implicitWidth: big ? 44 : 34; implicitHeight: implicitWidth
    radius: width / 2
    color: big ? accent
         : on ? Theme.Shizuku.alpha(accent, 0.26)
         : ma.containsMouse ? Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.18) : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.09)
    Behavior on color { ColorAnimation { duration: 130 } }
    scale: ma.pressed ? 0.92 : 1
    Behavior on scale { NumberAnimation { duration: 110 } }
    Text {
        anchors.centerIn: parent
        text: root.glyph
        color: root.big ? Theme.Shizuku.bg : root.on ? root.accent : Theme.Shizuku.fg
        font.family: Theme.Fonts.mono
        font.pixelSize: root.width * 0.48
    }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.tapped() }
}
