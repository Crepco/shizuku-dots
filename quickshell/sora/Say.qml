import QtQuick
import "../" as Theme

// text
Text {
    property int size: 14
    color: Theme.Shizuku.fg
    font.family: Theme.Fonts.family
    font.pixelSize: size
    font.weight: Font.Medium
    elide: Text.ElideRight
}
