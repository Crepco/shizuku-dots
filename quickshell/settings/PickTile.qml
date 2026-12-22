import QtQuick
import Quickshell.Widgets
import "../" as Theme

// A picture you choose by clicking, with its name under it.
Column {
    id: root
    property string name: ""
    property bool current: false
    property real ratio: 9 / 16
    default property alias scene: view.data
    signal picked()
    spacing: 7
    Item {
        width: root.width; height: width * root.ratio
        ClippingRectangle {
            id: view
            anchors.fill: parent
            radius: 10
            color: Theme.Shizuku.surface
        }
        Rectangle {
            anchors.fill: parent; radius: 10
            color: "transparent"
            border.width: root.current ? 3 : 1
            border.color: root.current ? Theme.Shizuku.peach : Theme.Shizuku.alpha(Theme.Shizuku.fg, ma.containsMouse ? 0.4 : 0.12)
            Behavior on border.color { ColorAnimation { duration: 140 } }
        }
        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.picked() }
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.name
        color: root.current ? Theme.Shizuku.peach : Theme.Shizuku.fgDim
        font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm + 1; font.weight: root.current ? Font.ExtraBold : Font.DemiBold
    }
}
