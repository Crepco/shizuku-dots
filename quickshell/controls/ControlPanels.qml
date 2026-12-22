// The controls / theme IPC, and the window the full-screen power menu lives in.
// Every other panel drops out of its bar island (bar/Island.qml).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../" as Theme

Scope {
    id: root

    // Scriptable: qs ipc call controls toggle <cc|wifi|bluetooth|monitors|dashboard|media|performance|launcher|power>
    IpcHandler {
        target: "controls"
        function toggle(name: string): void { Theme.Controls.toggle(name) }
        function open(name: string): void { Theme.Controls.show(name) }
        function close(): void { Theme.Controls.close() }
        function silent(on: bool): void { Theme.Controls.dnd = on }
    }

    // qs ipc call theme <toggle|dark|light>
    IpcHandler {
        target: "theme"
        function toggle(): void { Theme.Shizuku.setMode("toggle") }
        function dark(): void { Theme.Shizuku.setMode("dark") }
        function light(): void { Theme.Shizuku.setMode("light") }
    }

    LazyLoader {
        active: Theme.Controls.open === "power" && Theme.Rice.shizuku
        PanelWindow {
            screen: Quickshell.screens.find(s => s.name === Theme.Controls.screen) ?? Quickshell.screens[0]
            anchors { top: true; left: true; right: true; bottom: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "quickshell"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            PowerMenu {
                anchors.fill: parent
                Component.onCompleted: Qt.callLater(forceActiveFocus)
            }
        }
    }
}
