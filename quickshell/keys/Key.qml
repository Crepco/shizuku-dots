import QtQuick
import "../" as Theme

// One key of the drawn keyboard. Lit in its group's colour when the layer on
// show has a shortcut on it, with what it does printed on the cap.
Item {
    id: root
    property string cap: ""
    property string label: ""          // what it does, "" = nothing here
    property color accent: Theme.Shizuku.peach
    property bool pressed: false       // a modifier of the layer on show
    property bool faded: false         // the search is about other keys
    readonly property bool bound: label !== ""
    readonly property alias hovered: ma.containsMouse
    signal tapped()

    opacity: faded ? 0.28 : 1
    Behavior on opacity { NumberAnimation { duration: 140 } }

    // the side of the cap, seen under its face
    Rectangle {
        anchors.fill: parent
        radius: 9
        color: root.pressed ? Qt.darker(Theme.Shizuku.peach, 1.35)
             : root.bound ? Qt.tint(Theme.Shizuku.surfaceAlt, Theme.Shizuku.alpha(root.accent, 0.34))
             : Theme.Shizuku.alpha(Theme.Shizuku.border, 0.45)
        Behavior on color { ColorAnimation { duration: 140 } }
    }
    Rectangle {
        id: face
        width: parent.width
        height: parent.height - (root.pressed || ma.containsMouse && root.bound ? 1 : 4)
        y: root.pressed || ma.containsMouse && root.bound ? 2 : 0
        Behavior on y { NumberAnimation { duration: 80 } }
        radius: 9
        color: root.pressed ? Theme.Shizuku.peach
             : root.bound ? Qt.tint(Theme.Shizuku.surfaceAlt, Theme.Shizuku.alpha(root.accent, ma.containsMouse ? 0.24 : 0.14))
             : Theme.Shizuku.surfaceAlt
        border.width: root.bound && !root.pressed ? 1 : 0
        border.color: Theme.Shizuku.alpha(root.accent, 0.38)
        Behavior on color { ColorAnimation { duration: 140 } }

        Text {
            x: 9; y: 5
            text: root.cap
            color: root.pressed ? Theme.Shizuku.bg : root.bound ? root.accent : Theme.Shizuku.alpha(Theme.Shizuku.muted, 0.6)
            font.family: Theme.Fonts.mono
            font.pixelSize: root.cap.length > 1 ? 11 : 15
            font.weight: Font.Bold
        }
        Text {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 9; rightMargin: 4; bottomMargin: 5 }
            text: root.label
            color: Theme.Shizuku.fg
            font.family: Theme.Fonts.family
            font.pixelSize: 11
            font.weight: Font.Bold
            lineHeight: 0.88
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
        }
    }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: root.tapped() }
}
