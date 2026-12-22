import QtQuick
import Quickshell
import Quickshell.Wayland
import "../" as Theme

// Takes the pointer off the screen while it is being photographed.
LazyLoader {
    active: Theme.Shots.hush
    PanelWindow {
        screen: Quickshell.screens.find(s => s.name === Theme.Shots.monitor) ?? Quickshell.screens[0]
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell-rec"
        color: "transparent"
        MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.BlankCursor }
    }
}
