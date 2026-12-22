import QtQuick
import "../../" as Theme

// Hour over minute, as large as they go, with the day tucked in beside them.
Face {
    id: root
    Column {
        id: digits
        anchors { left: parent.left; bottom: parent.bottom; leftMargin: 48; bottomMargin: 6 }
        spacing: -148
        Text { text: String(root.h12).padStart(2, "0"); color: Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: 330; font.weight: Font.Black; font.letterSpacing: -16 }
        Text { text: root.mins; color: Theme.Shizuku.peach; font.family: Theme.Fonts.family; font.pixelSize: 330; font.weight: Font.Black; font.letterSpacing: -16 }
    }
    Column {
        anchors { left: digits.right; leftMargin: 34; bottom: parent.bottom; bottomMargin: 92 }
        spacing: 0
        Text { text: Qt.formatDate(root.now, "dddd"); color: Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: 34; font.weight: Font.Black }
        Text { text: Qt.formatDate(root.now, "d MMMM"); color: Theme.Shizuku.fgDim; font.family: Theme.Fonts.family; font.pixelSize: 24; font.weight: Font.Bold }
        Text { topPadding: 10; text: root.outside; color: Theme.Shizuku.fgDim; font.family: Theme.Fonts.family; font.pixelSize: 17; font.weight: Font.DemiBold }
    }
}
