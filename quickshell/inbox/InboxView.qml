import QtQuick
import QtQuick.Layouts
import "../" as Theme
import "../controls"

// The right island's panel: timers on top, everything that was sent to you below,
// by app, newest first.
Item {
    id: root
    implicitHeight: head.implicitHeight + 14 + timers.implicitHeight + 14 + feed.height

    RowLayout {
        id: head
        width: parent.width
        spacing: 10
        Text {
            text: "Inbox"
            color: Theme.Shizuku.fg
            font.family: Theme.Fonts.family; font.pixelSize: 24; font.weight: Font.Black
        }
        Text {
            Layout.fillWidth: true
            Layout.topMargin: 6
            text: Theme.Notifs.count === 0 ? "" : Theme.Notifs.count
            color: Theme.Shizuku.muted
            font.family: Theme.Fonts.mono; font.pixelSize: Theme.Fonts.sizeMd; font.weight: Font.Bold
        }
        Text {
            text: "Silent"
            color: Theme.Shizuku.fgDim
            font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm; font.weight: Font.DemiBold
        }
        Switch { checked: Theme.Controls.dnd; onToggled: Theme.Controls.dnd = !Theme.Controls.dnd }
    }

    TimerStrip { id: timers; anchors { top: head.bottom; topMargin: 14 } width: parent.width }

    Flickable {
        id: feed
        anchors { top: timers.bottom; topMargin: 14 }
        width: parent.width
        height: Theme.Notifs.count === 0 ? 168 : Math.min(contentHeight, 430)
        Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        contentHeight: col.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Column {
            id: col
            width: parent.width
            spacing: 10
            Repeater {
                model: Theme.Notifs.groups
                InboxGroup { width: col.width }
            }
            Rectangle {
                visible: Theme.Notifs.count > 0
                width: parent.width; height: 34; radius: 10
                color: cma.containsMouse ? Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.16) : "transparent"
                Text { anchors.centerIn: parent; text: "Clear everything"; color: Theme.Shizuku.peach; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm; font.weight: Font.Bold }
                MouseArea { id: cma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Theme.Notifs.clear() }
            }
        }
        Item {
            visible: Theme.Notifs.count === 0
            width: parent.width; height: 168
            Theme.Dancer { anchors { horizontalCenter: parent.horizontalCenter; bottom: quiet.top; bottomMargin: 12 } who: Theme.Crew.walker(3); size: 96 }
            Text {
                id: quiet
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 14 }
                text: Theme.Controls.dnd ? "Popups are off. Whatever comes in lands here." : "Nothing new"
                color: Theme.Shizuku.fgDim
                font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd; font.weight: Font.DemiBold
            }
        }
    }
}
