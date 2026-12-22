import QtQuick
import Quickshell.Widgets
import "../" as Theme
import QtQuick.Shapes
import "../sora/outline.js" as Outline

// A rice in miniature: its own wallpaper and colours, with the bones of its bar and
// panels drawn on top. For the chooser.
ClippingRectangle {
    id: root
    property string rice: "shizuku"
    property var look: ({})
    readonly property var c: look.colors ?? Theme.Rice.firstLook[rice].colors
    readonly property real k: width / 640
    color: c.bg
    Image { anchors.fill: parent; source: root.look.still ? "file://" + root.look.still : ""; sourceSize.width: 1280; fillMode: Image.PreserveAspectCrop; asynchronous: true }

    component Bar_: Rectangle { color: root.c.fg; radius: height / 2 }

    // ── three islands, the middle one open ──
    Item {
        anchors.fill: parent
        visible: root.rice === "shizuku"
        component Isle: Rectangle { color: Theme.Shizuku.alpha(Qt.color(root.c.bg), 0.93); bottomLeftRadius: 9 * root.k; bottomRightRadius: 9 * root.k }
        Isle {
            width: 108 * root.k; height: 17 * root.k; bottomLeftRadius: 0
            Row { x: 9 * root.k; anchors.verticalCenter: parent.verticalCenter; spacing: 8 * root.k
                Repeater { model: 5; Rectangle { required property int index; anchors.verticalCenter: parent.verticalCenter; width: (index === 1 ? 13 : 4) * root.k; height: (index === 1 ? 11 : 4) * root.k; radius: (index === 1 ? 3 : 2) * root.k; color: index === 1 ? root.c.peach : root.c.fg; opacity: index === 1 ? 1 : 0.5 } } }
        }
        Isle { anchors.right: parent.right; width: 82 * root.k; height: 17 * root.k; bottomRightRadius: 0
            Row { anchors.centerIn: parent; spacing: 7 * root.k; Repeater { model: 4; Rectangle { width: 7 * root.k; height: width; radius: 2 * root.k; color: root.c.fg; opacity: 0.6 } } } }
        Isle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 300 * root.k; height: 148 * root.k
            Bar_ { anchors.horizontalCenter: parent.horizontalCenter; y: 7 * root.k; width: 58 * root.k; height: 5 * root.k }
            Row {
                x: 14 * root.k; y: 28 * root.k; spacing: 3 * root.k
                Repeater { model: 7; Theme.Slab { required property int index; lean: 0.32; width: 40 * root.k; height: 34 * root.k; radius: 4 * root.k; color: index === 2 ? root.c.peach : root.c.surface } }
            }
            Rectangle { x: 14 * root.k; y: 72 * root.k; width: 128 * root.k; height: 62 * root.k; radius: 7 * root.k; color: root.c.surface; Rectangle { x: 10 * root.k; anchors.verticalCenter: parent.verticalCenter; width: 42 * root.k; height: width; radius: width / 2; color: root.c.cream } Bar_ { x: 62 * root.k; y: 22 * root.k; width: 50 * root.k; height: 5 * root.k } Bar_ { x: 62 * root.k; y: 34 * root.k; width: 34 * root.k; height: 4 * root.k; opacity: 0.5 } }
            Rectangle { x: 150 * root.k; y: 72 * root.k; width: 136 * root.k; height: 62 * root.k; radius: 7 * root.k; color: root.c.surfaceAlt; Row { anchors.centerIn: parent; spacing: 7 * root.k; Repeater { model: 5; Rectangle { required property int index; anchors.bottom: parent?.bottom; width: 9 * root.k; height: [22, 34, 16, 28, 12][index] * root.k; radius: 3 * root.k; color: [root.c.peach, root.c.cream, root.c.slateBlue, root.c.peach, root.c.cream][index] } } } }
        }
    }

    // ── the frame, with the dashboard and a corner of notifications pushed out of it ──
    Item {
        id: frame
        anchors.fill: parent
        visible: root.rice === "sora"
        readonly property real k: root.k
        readonly property var box: ({ x0: 26 * k, y0: 5 * k, x1: width - 5 * k, y1: height - 5 * k })
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: root.c.bg; strokeWidth: -1; fillRule: ShapePath.OddEvenFill
                PathSvg { path: frame.width < 1 ? "" : "M0 0H" + frame.width + "V" + frame.height + "H0Z" + Outline.hole(frame.box, {
                    top: [{ a: 180 * frame.k, b: 470 * frame.k, d: 122 * frame.k }], right: [{ a: 128 * frame.k, b: 262 * frame.k, d: 38 * frame.k }], bottom: [], left: [] }, 13 * frame.k) }
            }
        }
        Column {
            x: 6 * root.k; y: 26 * root.k; spacing: 6 * root.k
            Repeater { model: 5; Rectangle { required property int index; width: 14 * root.k; height: (index === 1 ? 26 : 12) * root.k; radius: 5 * root.k; color: index === 1 ? root.c.peach : root.c.surface } }
        }
        Rectangle { x: 6 * root.k; y: parent.height - 72 * root.k; width: 14 * root.k; height: 48 * root.k; radius: 5 * root.k; color: root.c.surface }
        Row {
            x: 192 * root.k; y: 16 * root.k; spacing: 7 * root.k
            Rectangle { width: 46 * root.k; height: 98 * root.k; radius: 8 * root.k; color: root.c.surfaceAlt; Column { anchors.centerIn: parent; spacing: 6 * root.k; Rectangle { width: 24 * root.k; height: 19 * root.k; radius: 4 * root.k; color: root.c.fg } Rectangle { width: 24 * root.k; height: 19 * root.k; radius: 4 * root.k; color: root.c.peach } } }
            Rectangle { width: 128 * root.k; height: 98 * root.k; radius: 8 * root.k; color: root.c.surfaceAlt
                Grid { anchors.centerIn: parent; columns: 7; spacing: 7 * root.k; Repeater { model: 35; Rectangle { required property int index; width: 8 * root.k; height: 8 * root.k; radius: 3 * root.k; color: index === 16 ? root.c.peach : root.c.fg; opacity: index === 16 ? 1 : 0.35 } } } }
            Rectangle { width: 78 * root.k; height: 98 * root.k; radius: 8 * root.k; color: root.c.surfaceAlt; Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 10 * root.k; width: 46 * root.k; height: width; radius: width / 2; color: root.c.cream } Bar_ { anchors.horizontalCenter: parent.horizontalCenter; y: 68 * root.k; width: 44 * root.k; height: 5 * root.k } Bar_ { anchors.horizontalCenter: parent.horizontalCenter; y: 79 * root.k; width: 28 * root.k; height: 4 * root.k; opacity: 0.5 } }
        }
        Row { x: parent.width - 37 * root.k; y: 138 * root.k; spacing: 5 * root.k; Repeater { model: 2; Rectangle { required property int index; width: 13 * root.k; height: 114 * root.k; radius: 5 * root.k; color: root.c.surface; Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: (index ? 50 : 76) * root.k; radius: 5 * root.k; color: index ? root.c.cream : root.c.peach } } } }
    }

    // ── the strip of icons, and two windows beside it ──
    Loader {
        active: root.rice === "tsukue"
        sourceComponent: Item {
            id: desk
            width: 640; height: 360
            scale: root.k; transformOrigin: Item.TopLeft
            readonly property var c: root.c
            component Line: Rectangle { height: 4; radius: 2; color: desk.c.fg; opacity: 0.4 }
            Rectangle {
                x: 6; y: 6; width: 390; height: 348; radius: 6; color: Theme.Shizuku.alpha(Qt.color(desk.c.bg), 0.95); border.width: 1; border.color: desk.c.peach
                Repeater { model: 15; Line { required property int index; x: 16 + [0, 0, 14, 14, 28, 28, 14, 0, 0, 14, 28, 28, 14, 14, 0][index]; y: 18 + index * 21; width: [90, 120, 150, 84, 176, 110, 60, 0, 104, 190, 130, 156, 40, 96, 30][index]; opacity: 0.55; color: [desk.c.peach, desk.c.cream, desk.c.fg, desk.c.slateBlue][index * 7 % 4] } }
            }
            Rectangle {
                x: 402; y: 6; width: 208; height: 348; radius: 6; color: Theme.Shizuku.alpha(Qt.color(desk.c.bg), 0.95)
                Repeater { model: 6; Line { required property int index; x: 12; y: 18 + index * 21; width: [70, 110, 96, 120, 60, 24][index] } }
            }
            Rectangle {
                x: 616; width: 24; height: 360; color: Theme.Shizuku.alpha(Qt.color(desk.c.surfaceAlt), 0.93)
                Line { x: 7; y: 12; width: 10; opacity: 0.9 }
                Line { x: 7; y: 19; width: 10 }
                Rectangle { x: 3; y: 78; width: 18; height: 18; radius: 5; color: desk.c.surface }
                Repeater { model: 5; Rectangle { required property int index; x: 7.5; y: 44.5 + index * 19; width: 9; height: 9; radius: 3; color: [desk.c.cream, desk.c.slateBlue, desk.c.peach, desk.c.cream, desk.c.fg][index] } }
                Rectangle { x: 4; y: 262; width: 16; height: 16; radius: 8; color: desk.c.cream; Rectangle { anchors.centerIn: parent; width: 5; height: 5; radius: 2.5; color: desk.c.bg } }
                Repeater { model: 4; Rectangle { required property int index; x: 7.5; y: 290 + index * 17; width: 9; height: 9; radius: 3; color: desk.c.fg; opacity: 0.6 } }
            }
        }
    }
}
