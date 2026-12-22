import QtQuick
import "../" as Theme

// A panel that lives in the frame. Closed, it is nothing; open, the frame's edge
// moves in by `deep` over a stretch `broad` wide (outline.js draws that) and the
// content rides in on the moving edge. It is exactly as big as what it holds, so a
// panel that changes size reshapes the frame with it.
Item {
    id: root
    property string edge: "top"            // which side of the frame it grows from
    property bool open: false
    property real mid: 0                   // where along that side, in window pixels
    property var box: ({ x0: 0, y0: 0, x1: 0, y1: 0 })      // the frame's opening
    property Component content: null
    property bool dress: true              // fade the content with the movement
    readonly property alias item: hold.item

    readonly property bool flat: edge === "top" || edge === "bottom"
    property real wantW: 0
    property real wantH: 0
    readonly property real full: flat ? wantH : wantW
    property real deep: open ? full : 0
    property real broad: flat ? wantW : wantH
    readonly property bool out: deep > 0.6
    Behavior on deep { Glide { duration: root.open ? 380 : 230; easing.bezierCurve: root.open ? [0.30, 1.12, 0.30, 1, 1, 1] : [0.4, 0, 0.6, 1, 1, 1] } }
    Behavior on broad { enabled: root.deep > 12 && root.open; Glide {} }

    // along the edge: centred on `mid`, kept inside, and joined to a corner it nearly touches
    readonly property real lo: flat ? box.x0 : box.y0
    readonly property real hi: flat ? box.x1 : box.y1
    readonly property real a: {
        let s = Math.max(lo, Math.min(hi - broad, mid - broad / 2))
        if (s - lo < 46) s = lo
        else if (hi - s - broad < 46) s = hi - broad
        return s
    }
    readonly property var bay: ({ a: a, b: a + broad, d: deep })

    x: edge === "left" ? box.x0 : edge === "right" ? box.x1 - deep : a
    y: edge === "top" ? box.y0 : edge === "bottom" ? box.y1 - deep : a
    width: flat ? broad : deep
    height: flat ? deep : broad
    clip: true
    visible: out

    // swallow clicks, so the click-away catcher underneath doesn't close the panel
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: e => e.accepted = true }

    function measure() {
        if (!hold.item) return
        if (hold.item.implicitWidth > 0) wantW = hold.item.implicitWidth
        if (hold.item.implicitHeight > 0) wantH = hold.item.implicitHeight
    }
    Loader {
        id: hold
        active: root.open || root.deep > 0.6
        sourceComponent: root.content
        onLoaded: root.measure()
        x: root.edge === "left" ? root.deep - width : root.edge === "right" ? 0 : (root.width - width) / 2
        y: root.edge === "top" ? root.deep - height : root.edge === "bottom" ? 0 : (root.height - height) / 2
        opacity: !root.dress ? 1 : root.full > 0 ? Math.max(0, Math.min(1, root.deep / root.full * 1.7 - 0.6)) : 0
    }
    Connections {
        target: hold.item
        ignoreUnknownSignals: true
        function onImplicitWidthChanged() { root.measure() }
        function onImplicitHeightChanged() { root.measure() }
    }
}
