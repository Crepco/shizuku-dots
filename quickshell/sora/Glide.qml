import QtQuick

// The one movement of this rice: quick off the mark, a hair past the end, settled.
NumberAnimation {
    duration: 360
    easing.type: Easing.BezierSpline
    easing.bezierCurve: [0.30, 1.14, 0.30, 1, 1, 1]
}
