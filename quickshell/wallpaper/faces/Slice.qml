import QtQuick
import "../../" as Theme

// Two leaning tiles, one filling up as the minute goes by.
Face {
    id: root
    readonly property real lean: Theme.Shizuku.lean
    Item {
        id: tiles
        anchors { left: parent.left; bottom: parent.bottom; leftMargin: 44; bottomMargin: 78 }
        width: 500; height: 190
        Theme.Slab {
            width: 280; height: parent.height; radius: 14
            color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.80)
            Text { anchors.centerIn: parent; text: root.h12; color: Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: 148; font.weight: Font.Black; font.letterSpacing: -7 }
        }
        Theme.Slab {
            x: 228; width: 280; height: parent.height; radius: 14
            color: Theme.Shizuku.peach
            Text { anchors.centerIn: parent; text: root.mins; color: Theme.Shizuku.bg; font.family: Theme.Fonts.family; font.pixelSize: 148; font.weight: Font.Black; font.letterSpacing: -7 }
        }
        Row {       // the minute, five seconds a piece
            y: parent.height + 12; x: -5
            spacing: 0
            Repeater {
                model: 12
                Item {
                    required property int index
                    width: 37.6; height: 10
                    Theme.Slab { width: 35; height: 10; radius: 2; color: root.now.getSeconds() >= index * 5 ? Theme.Shizuku.peach : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.22) }
                }
            }
        }
    }
    Repeater {      // the lines keep to the slope of the tile
        model: [[Qt.formatDate(root.now, "dddd"), 32, 0], [Qt.formatDate(root.now, "d MMMM"), 23, 1], [root.outside, 18, 2]]
        Text {
            required property var modelData
            readonly property real at: 92 + modelData[2] * 40
            x: tiles.x + 528 - root.lean * at + 4; y: tiles.y + at - 30
            text: modelData[0]
            color: modelData[2] ? Theme.Shizuku.fgDim : Theme.Shizuku.fg
            font.family: Theme.Fonts.family; font.pixelSize: modelData[1]; font.weight: modelData[2] ? Font.Bold : Font.Black
        }
    }
}
