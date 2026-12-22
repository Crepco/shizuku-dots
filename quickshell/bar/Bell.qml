import QtQuick
import QtQuick.Layouts
import "../" as Theme

// The bell beside the status icons; opens the inbox. A number while something
// is unread, crossed out while popups are silenced.
Rectangle {
    id: root
    Layout.preferredHeight: 26
    Layout.rightMargin: 3
    readonly property int unread: Theme.Notifs.unread
    implicitWidth: unread > 0 ? 44 : 30
    Behavior on implicitWidth { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    radius: 6
    color: ma.containsMouse || Theme.Controls.open === "inbox" ? Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.18) : "transparent"
    Behavior on color { ColorAnimation { duration: 150 } }
    onUnreadChanged: if (unread > 0 && !Theme.Controls.dnd) shake.restart()

    Row {
        anchors.centerIn: parent
        spacing: 5
        Text {
            id: bell
            anchors.verticalCenter: parent.verticalCenter
            text: Theme.Controls.dnd ? "\u{F009B}" : "\u{F009A}"
            color: root.unread > 0 ? Theme.Shizuku.peach : Theme.Controls.dnd ? Theme.Shizuku.muted : Theme.Shizuku.fg
            font.family: Theme.Fonts.mono
            font.pixelSize: Theme.Fonts.sizeMd + 1
            transformOrigin: Item.Top
            SequentialAnimation {
                id: shake
                NumberAnimation { target: bell; property: "rotation"; to: 16; duration: 70 }
                NumberAnimation { target: bell; property: "rotation"; to: -13; duration: 110 }
                NumberAnimation { target: bell; property: "rotation"; to: 8; duration: 100 }
                NumberAnimation { target: bell; property: "rotation"; to: 0; duration: 120 }
            }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.unread > 0
            text: root.unread > 99 ? "99" : root.unread
            color: Theme.Shizuku.peach
            font.family: Theme.Fonts.mono; font.pixelSize: Theme.Fonts.sizeSm; font.weight: Font.Bold
        }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m => m.button === Qt.RightButton ? Theme.Controls.dnd = !Theme.Controls.dnd : Theme.Controls.toggle("inbox")
    }
}
