// The stage: what is playing, on the whole screen. The cover is cut along the
// left, the record leans out of it, and the words come up along the same slope.
//   Super+Y, the button in the Media tab, or `qs ipc call stage toggle`
//   space pause · ←→ seek · n / p next, previous · esc leave
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../" as Theme

Scope {
    id: root
    property bool open: false
    function show() { Theme.Controls.close(); open = true }
    IpcHandler {
        target: "stage"
        function toggle(): void { root.open ? root.open = false : root.show() }
        function close(): void { root.open = false }
    }
    Connections { target: Theme.Controls; function onStageRequested() { root.show() } }

    LazyLoader {
        active: root.open
        PanelWindow {
            id: win
            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "quickshell-stage"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            color: Theme.Shizuku.bg
            // the screen stays on while there is something to read
            IdleInhibitor { window: win; enabled: Theme.Media.playing }
            StageView { anchors.fill: parent; onLeave: root.open = false }
        }
    }
}
