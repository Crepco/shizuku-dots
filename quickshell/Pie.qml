import QtQuick
import QtQuick.Shapes

// An open or closed ring with rounded ends.
//   value 0 … 1 of `sweep` degrees, starting at `from` (0 = twelve o'clock)
Item {
    id: root
    property real value: 0
    property real thickness: 6
    property real from: 0
    property real sweep: 360
    property color color: "white"
    property color track: "transparent"
    readonly property real r: Math.min(width, height) / 2 - thickness / 2
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        component Arc: ShapePath {
            id: arc
            property real span: 0
            property color tint
            fillColor: "transparent"
            strokeColor: tint
            strokeWidth: root.thickness
            capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: root.width / 2; centerY: root.height / 2; radiusX: root.r; radiusY: root.r; startAngle: root.from - 90; sweepAngle: arc.span }
        }
        Arc { span: root.sweep; tint: root.track }
        Arc { span: Math.max(0.01, root.sweep * Math.max(0, Math.min(1, root.value))); tint: root.value > 0.001 ? root.color : "transparent" }
    }
}
