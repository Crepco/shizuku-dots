import QtQuick
import Quickshell.Wayland
import Quickshell.Widgets
import "../" as Theme

// What a launcher row is about: a still of the window, or the picture in the file.
ClippingRectangle {
    id: root
    property var item: null
    radius: 6
    color: Theme.Shizuku.surface
    ScreencopyView {
        anchors.centerIn: parent
        visible: root.item?.kind === "window"
        captureSource: root.item?.win ?? null
        live: false
        constraintSize: Qt.size(root.width * 1.4, root.height * 1.4)
    }
    Image {
        anchors.fill: parent
        source: root.item?.pic ? "file://" + root.item.path.split("/").map(encodeURIComponent).join("/") : ""
        sourceSize.width: 140
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    IconImage {      // whose window it is
        visible: root.item?.kind === "window"
        anchors { right: parent.right; bottom: parent.bottom; margins: 2 }
        implicitSize: 16
        source: visible ? root.item.icon : ""
    }
}
