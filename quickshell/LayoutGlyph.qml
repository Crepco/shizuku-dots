import QtQuick

// A layout drawn small: where its windows would go.
Item {
    id: root
    property string layout: "dwindle"
    property color color: "white"
    property real gap: Math.max(1, Math.round(width / 12))
    implicitWidth: 18; implicitHeight: 13
    readonly property var parts: ({
        dwindle: [[0, 0, .5, 1, 1], [.5, 0, .5, .5, .7], [.5, .5, .25, .5, .5], [.75, .5, .25, .5, .35]],
        master: [[0, 0, .62, 1, 1], [.62, 0, .38, .34, .55], [.62, .33, .38, .34, .55], [.62, .66, .38, .34, .55]],
        scrolling: [[-.08, .12, .24, .76, .4], [.16, 0, .68, 1, 1], [.84, .12, .24, .76, .4]],
        monocle: [[.12, 0, .76, .5, .4], [0, .2, 1, .8, 1]]
    })[layout] ?? []
    Repeater {
        model: root.parts
        Rectangle {
            required property var modelData
            x: Math.round(modelData[0] * root.width); y: Math.round(modelData[1] * root.height)
            width: Math.round(modelData[2] * root.width) - (modelData[0] + modelData[2] < 0.99 ? root.gap : 0)
            height: Math.round(modelData[3] * root.height) - (modelData[1] + modelData[3] < 0.99 ? root.gap : 0)
            radius: Math.max(1, root.width / 14)
            color: root.color
            opacity: modelData[4]
        }
    }
}
