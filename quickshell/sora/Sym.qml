import QtQuick
import "../" as Theme

// a line icon
Text {
    property int size: 18
    color: Theme.Shizuku.fg
    font.family: "JetBrainsMono Nerd Font Propo"      // whole-width icons, so they centre
    font.pixelSize: size
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
}
