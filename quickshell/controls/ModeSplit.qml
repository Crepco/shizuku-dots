import QtQuick
import Quickshell.Widgets
import "../" as Theme

// Light / dark, shown as your wallpaper cut in two on the picker's slant. The
// side in use takes most of the room; click the other one to switch.
ClippingRectangle {
    id: root
    implicitHeight: 104
    radius: 12
    color: Theme.Shizuku.surface
    border.width: 1
    border.color: Theme.Shizuku.alpha(Theme.Shizuku.border, 0.55)

    readonly property real slant: Theme.Shizuku.lean
    readonly property bool light: Theme.Shizuku.light
    // both looks at once, so these can't come from the current palette
    readonly property real hue: Math.max(0, Theme.Shizuku.bg.hslHue)
    readonly property color paper: Qt.hsla(hue, 0.28, 0.95, 1)
    readonly property color ink: Qt.hsla(hue, 0.22, 0.11, 1)

    property real cut: light ? 0.64 : 0.36       // where the slant crosses the middle
    Behavior on cut { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
    readonly property real cutX: width * cut

    component Wall: Image {
        width: root.width; height: root.height
        source: "file://" + Theme.Shizuku.wallStill
        sourceSize.width: 640
        fillMode: Image.PreserveAspectCrop
        verticalAlignment: Image.AlignBottom     // the strip above shows the middle
        asynchronous: true
    }

    Item {
        anchors.fill: parent
        Wall {}
        Rectangle { anchors.fill: parent; color: root.paper; opacity: lightMa.containsMouse || root.light ? 0.52 : 0.72; Behavior on opacity { NumberAnimation { duration: 160 } } }
    }
    // the dark side, in a leaning window; the picture inside stays upright
    Item {
        id: darkSide
        x: root.cutX; width: root.width; height: root.height
        clip: true
        transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -root.slant, 0, root.slant * root.height / 2, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
        Item {
            x: -darkSide.x
            width: root.width; height: root.height
            transform: Matrix4x4 { matrix: Qt.matrix4x4(1, root.slant, 0, -root.slant * root.height / 2, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
            Wall {}
            Rectangle { anchors.fill: parent; color: root.ink; opacity: darkMa.containsMouse || !root.light ? 0.70 : 0.82; Behavior on opacity { NumberAnimation { duration: 160 } } }
        }
    }

    // the cut itself, drawn on top so its edges are smooth
    Rectangle {
        x: root.cutX - 1.5; width: 3; height: root.height
        antialiasing: true
        color: Theme.Shizuku.peach
        transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -root.slant, 0, root.slant * root.height / 2, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
    }

    component Side: Column {
        id: side
        property string icon: ""
        property string label: ""
        property bool on: false
        property color tone: "white"
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: side.icon; color: side.tone
            font.family: Theme.Fonts.mono; font.pixelSize: side.on ? 26 : 20
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: side.label; color: side.tone
            font.family: Theme.Fonts.family
            font.pixelSize: side.on ? 20 : Theme.Fonts.sizeMd
            font.weight: side.on ? Font.Black : Font.Bold
        }
    }
    Side { x: (root.cutX - width) / 2; icon: "\u{F0599}"; label: "Light"; on: root.light; tone: root.ink }
    Side { x: root.cutX + (root.width - root.cutX - width) / 2; icon: "\u{F0594}"; label: "Dark"; on: !root.light; tone: root.paper }

    MouseArea { id: lightMa; width: root.cutX; height: parent.height; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Theme.Shizuku.setMode("light") }
    MouseArea { id: darkMa; x: root.cutX; width: root.width - x; height: parent.height; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Theme.Shizuku.setMode("dark") }
}
