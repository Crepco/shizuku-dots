import QtQuick
import QtQuick.Shapes
import Quickshell.Widgets
import "../" as Theme

// The album as a record: vinyl with the cover for a label, turning while it plays.
Item {
    id: root
    property bool turning: Theme.Media.playing
    property real label: 0.62           // cover size against the record
    implicitWidth: 200; implicitHeight: width

    Item {
        id: disc
        anchors.fill: parent
        Rectangle {
            anchors.fill: parent; radius: width / 2
            color: Theme.Shizuku.light ? "#2b262c" : "#121014"
            border.width: 1; border.color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.10)
        }
        Repeater {      // grooves
            model: 5
            Rectangle {
                required property int index
                anchors.centerIn: parent
                width: disc.width * (0.94 - index * 0.062); height: width; radius: width / 2
                color: "transparent"
                border.width: 1; border.color: Qt.rgba(1, 1, 1, index % 2 ? 0.035 : 0.075)
            }
        }
        ClippingRectangle {
            anchors.centerIn: parent
            width: disc.width * root.label; height: width; radius: width / 2
            color: Theme.Shizuku.alpha(Theme.Media.accent, 0.9)
            Image {
                anchors.fill: parent
                source: Theme.Media.art
                sourceSize.width: 320
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: status === Image.Ready
            }
            Text {
                anchors.centerIn: parent
                visible: Theme.Media.art === ""
                text: "󰎈"
                color: Theme.Shizuku.bg
                font.family: Theme.Fonts.mono; font.pixelSize: parent.width * 0.32
            }
        }
        Rectangle { anchors.centerIn: parent; width: disc.width * 0.075; height: width; radius: width / 2; color: Theme.Shizuku.bg; border.width: 2; border.color: Qt.rgba(1, 1, 1, 0.25) }
        RotationAnimator on rotation { from: 0; to: 360; duration: 14000; loops: Animation.Infinite; running: root.visible; paused: running && !root.turning }
    }
    // the light stays put while the record turns under it
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            id: sheen
            strokeWidth: -1
            readonly property real c: root.width / 2
            fillGradient: ConicalGradient {
                centerX: sheen.c; centerY: sheen.c; angle: 52
                GradientStop { position: 0.00; color: Qt.rgba(1, 1, 1, 0.15) }
                GradientStop { position: 0.09; color: Qt.rgba(1, 1, 1, 0) }
                GradientStop { position: 0.41; color: Qt.rgba(1, 1, 1, 0) }
                GradientStop { position: 0.50; color: Qt.rgba(1, 1, 1, 0.13) }
                GradientStop { position: 0.59; color: Qt.rgba(1, 1, 1, 0) }
                GradientStop { position: 0.91; color: Qt.rgba(1, 1, 1, 0) }
                GradientStop { position: 1.00; color: Qt.rgba(1, 1, 1, 0.15) }
            }
            fillRule: ShapePath.OddEvenFill
            PathAngleArc { centerX: sheen.c; centerY: sheen.c; radiusX: sheen.c - 1; radiusY: sheen.c - 1; startAngle: 0; sweepAngle: 360 }
            PathAngleArc { moveToStart: true; centerX: sheen.c; centerY: sheen.c; radiusX: sheen.c * root.label; radiusY: radiusX; startAngle: 0; sweepAngle: 360 }
        }
    }
    // a clean rim over the cover's edge, which is not smoothed while it turns
    Rectangle { anchors.centerIn: parent; width: root.width * root.label + 3; height: width; radius: width / 2; color: "transparent"; border.width: 3; border.color: "#1b181e"; antialiasing: true }
}
