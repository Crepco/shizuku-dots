import QtQuick
import "../../" as Theme

// One line, out of the way of the picture.
Face {
    id: root
    Row {
        anchors { left: parent.left; bottom: parent.bottom; leftMargin: 40; bottomMargin: 32 }
        spacing: 22
        Text { id: t; text: root.h12 + ":" + root.mins + " " + root.half.toLowerCase(); color: Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: 30; font.weight: Font.Black }
        Text { anchors.baseline: t.baseline; text: Qt.formatDate(root.now, "dddd, d MMMM"); color: Theme.Shizuku.fgDim; font.family: Theme.Fonts.family; font.pixelSize: 19; font.weight: Font.Bold }
        Text { anchors.baseline: t.baseline; text: root.outside; color: Theme.Shizuku.fgDim; font.family: Theme.Fonts.family; font.pixelSize: 19; font.weight: Font.Bold }
    }
}
