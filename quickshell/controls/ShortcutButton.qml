import QtQuick
import QtQuick.Layouts
import "../" as Theme

// Quiet icon + label link: no surface until the pointer is on it.
Item {
    id: root
    property string icon: ""
    property string text: ""
    signal tapped()

    Layout.fillWidth: true
    Layout.preferredWidth: 1
    implicitHeight: 34

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: Theme.Shizuku.alpha(Theme.Shizuku.fg, ma.pressed ? 0.10 : ma.containsMouse ? 0.06 : 0)
        Behavior on color { ColorAnimation { duration: 120 } }
    }
    Row {
        anchors.centerIn: parent
        spacing: 7
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.icon
            color: ma.containsMouse ? Theme.Shizuku.peach : Theme.Shizuku.muted
            font.family: Theme.Fonts.mono
            font.pixelSize: 15
            Behavior on color { ColorAnimation { duration: 120 } }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            color: ma.containsMouse ? Theme.Shizuku.fg : Theme.Shizuku.fgDim
            font.family: Theme.Fonts.family
            font.pixelSize: Theme.Fonts.sizeSm + 1
            font.weight: Font.Bold
            Behavior on color { ColorAnimation { duration: 120 } }
        }
    }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.tapped() }
}
