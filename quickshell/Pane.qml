import QtQuick
import "." as Theme

// A slice of a band, cut on both sides with the shell's lean. Whatever is put in
// it stays upright. `x`/`width` are measured halfway down; the content area is
// wider by the lean on each side, so pictures reach into the corners.
// The edges of a clip are not smoothed: put a Slit on each seam.
Item {
    id: root
    property real lean: Theme.Shizuku.lean
    readonly property real over: lean * height / 2
    default property alias content: inner.data
    Item {
        anchors.fill: parent
        clip: true
        transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -root.lean, 0, root.over,  0, 1, 0, 0,  0, 0, 1, 0,  0, 0, 0, 1) }
        Item {
            id: inner
            x: -root.over
            width: root.width + 2 * root.over
            height: root.height
            // the parent is sheared about its own corner, so undo it from there
            transform: Matrix4x4 { matrix: Qt.matrix4x4(1, root.lean, 0, -root.over,  0, 1, 0, 0,  0, 0, 1, 0,  0, 0, 0, 1) }
        }
    }
}
