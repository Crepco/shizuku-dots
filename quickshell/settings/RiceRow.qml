import QtQuick
import QtQuick.Layouts
import "../" as Theme
import "../sora" as Sora

// The two rices side by side, each in the wallpaper and colours it last wore.
RowLayout {
    id: root
    spacing: 12
    Repeater {
        model: Theme.Rice.all
        Rectangle {
            id: tile
            required property var modelData
            readonly property bool on: modelData.id === Theme.Rice.current
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            implicitHeight: 100
            radius: 14
            color: Theme.Shizuku.alpha(Theme.Shizuku.surface, ma.containsMouse && !on ? 0.7 : 0.4)
            border.width: on ? 2 : 1
            border.color: on ? Theme.Shizuku.peach : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.08)
            Behavior on color { ColorAnimation { duration: 120 } }
            Sora.RiceMini { id: mini; x: 10; y: 10; width: 142; height: 80; radius: 8; rice: tile.modelData.id; look: Theme.Rice.look(tile.modelData.id) }
            Column {
                anchors { left: mini.right; leftMargin: 14; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                spacing: 2
                Text { text: tile.modelData.name; color: tile.on ? Theme.Shizuku.peach : Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd + 2; font.weight: Font.ExtraBold }
                Text { width: parent.width; text: tile.on ? "In use now" : tile.modelData.line; color: Theme.Shizuku.muted; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm; wrapMode: Text.WordWrap }
            }
            MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: tile.on ? Qt.ArrowCursor : Qt.PointingHandCursor; onClicked: Theme.Rice.set(tile.modelData.id) }
        }
    }
}
