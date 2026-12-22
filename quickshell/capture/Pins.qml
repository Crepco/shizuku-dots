// Screenshots pinned above the windows, right where they were taken. Drag to
// move, scroll to resize, double click or the cross to take one down.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "../" as Theme

Variants {
    model: Theme.Shots.pins
    PanelWindow {
        id: win
        required property var modelData
        screen: Quickshell.screens.find(s => s.name === modelData.mon) ?? Quickshell.screens[0]
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "quickshell-pin"
        color: "transparent"
        mask: Region { item: pic }

        ClippingRectangle {
            id: pic
            // a whole-screen shot starts at a third of the screen
            readonly property real start: Math.min(win.modelData.w, win.width * (win.modelData.w > win.width * 0.8 ? 0.34 : 0.8))
            property real zoom: 1
            width: Math.max(60, start * zoom)
            height: width * win.modelData.h / win.modelData.w
            x: win.modelData.x; y: win.modelData.y
            radius: 10
            color: Theme.Shizuku.surface
            scale: drag.pressed ? 1.015 : 1
            Behavior on scale { NumberAnimation { duration: 120 } }
            NumberAnimation on opacity { from: 0; to: 1; duration: 160 }

            Image {
                anchors.fill: parent
                source: "file://" + win.modelData.path
                asynchronous: true
                mipmap: true
            }
            Rectangle {
                anchors.fill: parent
                radius: 10
                color: "transparent"
                border.width: 2
                border.color: hover.hovered ? Theme.Shizuku.peach : Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.55)
            }
            HoverHandler { id: hover }
            MouseArea {
                id: drag
                anchors.fill: parent
                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                drag.target: pic
                drag.minimumX: 60 - pic.width; drag.maximumX: win.width - 60
                drag.minimumY: 0; drag.maximumY: win.height - 40
                onDoubleClicked: Theme.Shots.unpin(win.modelData.id)
                onWheel: w => {
                    // grows around the pointer
                    const z = Math.max(0.2, Math.min(3, pic.zoom * (w.angleDelta.y > 0 ? 1.1 : 1 / 1.1)))
                    const fx = w.x / pic.width, fy = w.y / pic.height, ow = pic.width, oh = pic.height
                    pic.zoom = z
                    pic.x -= (pic.width - ow) * fx; pic.y -= (pic.height - oh) * fy
                }
            }
            Rectangle {
                anchors { top: parent.top; right: parent.right; margins: 8 }
                visible: hover.hovered
                width: 26; height: 26; radius: 13
                color: xm.containsMouse ? Theme.Shizuku.rose : Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.88)
                Text { anchors.centerIn: parent; text: "\u{F0156}"; color: xm.containsMouse ? Theme.Shizuku.bg : Theme.Shizuku.fg; font.family: Theme.Fonts.mono; font.pixelSize: 14 }
                MouseArea { id: xm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Theme.Shots.unpin(win.modelData.id) }
            }
        }
    }
}
