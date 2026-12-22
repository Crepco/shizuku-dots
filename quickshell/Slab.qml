import QtQuick
import "." as Theme
import QtQuick.Shapes
import "cut.js" as Cut

// A small leaning tile with softened corners: tabs, chips, meters.
Shape {
    id: root
    property color color: "transparent"
    property color line: "transparent"
    property real lineWidth: 0
    property real radius: 5
    property real lean: Theme.Shizuku.lean
    preferredRendererType: Shape.CurveRenderer
    Behavior on color { ColorAnimation { duration: 150 } }
    ShapePath {
        fillColor: root.color
        strokeColor: root.line
        strokeWidth: root.lineWidth > 0 ? root.lineWidth : -1
        PathSvg { path: Cut.slab(root.width, root.height, root.radius, root.lean) }
    }
}
