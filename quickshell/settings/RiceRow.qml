import QtQuick
import QtQuick.Layouts
import "../" as Theme
import "../modes" as Rices

// The rices side by side, each in the wallpaper and colours it last wore.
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
            implicitHeight: mini.height + 54
            radius: 14
            color: Theme.Shizuku.alpha(Theme.Shizuku.surface, ma.containsMouse && !on ? 0.7 : 0.4)
            border.width: on ? 2 : 1
            border.color: on ? Theme.Shizuku.peach : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.08)
            Behavior on color { ColorAnimation { duration: 120 } }
            Rices.RiceMini { id: mini; x: 8; y: 8; width: tile.width - 16; height: width * 9 / 16; radius: 8; rice: tile.modelData.id; look: Theme.Rice.look(tile.modelData.id) }
            Text { id: name; x: 14; anchors.verticalCenter: mini.bottom; anchors.verticalCenterOffset: 23; text: tile.modelData.name; color: tile.on ? Theme.Shizuku.peach : Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd + 2; font.weight: Font.ExtraBold }
            Text { anchors { right: parent.right; rightMargin: 14; baseline: name.baseline } visible: tile.on; text: "In use"; color: Theme.Shizuku.muted; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm }
            MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: tile.on ? Qt.ArrowCursor : Qt.PointingHandCursor; onClicked: Theme.Rice.set(tile.modelData.id) }
        }
    }
}
