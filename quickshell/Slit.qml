import QtQuick
import "." as Theme

// The seam between two Panes: a smooth leaning line in the background colour.
// `at` is where the seam crosses halfway down.
Rectangle {
    id: root
    property real at: 0
    property real lean: Theme.Shizuku.lean
    x: at - width / 2
    width: 6
    height: parent.height
    color: Theme.Shizuku.bg
    antialiasing: true
    transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -root.lean, 0, root.lean * root.height / 2,  0, 1, 0, 0,  0, 0, 1, 0,  0, 0, 0, 1) }
}
