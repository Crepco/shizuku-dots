import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import "../" as Theme

// Everything one app sent. The newest three, the rest a click away.
Rectangle {
    id: root
    required property var modelData
    property bool all: false
    readonly property var items: all ? modelData.items : modelData.items.slice(0, 3)
    height: body.implicitHeight + 24
    radius: 12
    color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.045)
    HoverHandler { id: hov }

    ColumnLayout {
        id: body
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
        spacing: 9
        RowLayout {
            Layout.fillWidth: true
            spacing: 9
            Item {
                implicitWidth: 20; implicitHeight: 20
                IconImage { id: ic; anchors.fill: parent; source: root.modelData.icon; visible: root.modelData.icon !== "" && status === Image.Ready }
                Text { anchors.centerIn: parent; visible: !ic.visible; text: root.modelData.glyph || "\u{F009A}"; color: Theme.Shizuku.peach; font.family: Theme.Fonts.mono; font.pixelSize: 17 }
            }
            Text { text: root.modelData.app; textFormat: Text.PlainText; color: Theme.Shizuku.peach; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm; font.weight: Font.ExtraBold; Layout.maximumWidth: 220; elide: Text.ElideRight }
            Item { Layout.fillWidth: true }
            Text {
                visible: root.modelData.items.length > 3
                text: root.all ? "Show less" : "+" + (root.modelData.items.length - 3) + " more"
                color: mma.containsMouse ? Theme.Shizuku.peach : Theme.Shizuku.fgDim
                font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm; font.weight: Font.Bold
                MouseArea { id: mma; anchors.fill: parent; anchors.margins: -5; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.all = !root.all }
            }
            Text {
                text: "\u{F0156}"
                opacity: hov.hovered ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 120 } }
                color: xma.containsMouse ? Theme.Shizuku.peach : Theme.Shizuku.muted
                font.family: Theme.Fonts.mono; font.pixelSize: 15
                MouseArea { id: xma; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Theme.Notifs.removeApp(root.modelData.app) }
            }
        }
        Repeater {
            model: root.items
            Item {
                id: one
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: txt.implicitHeight
                ColumnLayout {
                    id: txt
                    width: parent.width
                    spacing: 0
                    RowLayout {
                        Layout.fillWidth: true
                        Text { Layout.fillWidth: true; text: one.modelData.summary; textFormat: Text.PlainText; color: oma.containsMouse ? Theme.Shizuku.peachHi : Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd; font.weight: Font.Bold; elide: Text.ElideRight }
                        Text { text: oma.containsMouse ? "remove" : Theme.Notifs.ago(one.modelData.time); color: Theme.Shizuku.muted; font.family: Theme.Fonts.mono; font.pixelSize: 11 }
                    }
                    Text {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: one.modelData.body; textFormat: Text.PlainText
                        color: Theme.Shizuku.fgDim
                        font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm + 1
                        wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                    }
                }
                MouseArea { id: oma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Theme.Notifs.remove(one.modelData.id) }
            }
        }
    }
}
