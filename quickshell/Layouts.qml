pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "." as Theme

// How windows share a workspace. Each workspace keeps its own; anything but the
// usual one is remembered in the preferences, which hyprland.lua reads at login.
Singleton {
    id: root
    readonly property var all: [
        { id: "dwindle", name: "Spiral", hint: "Each new window halves the last one" },
        { id: "master", name: "Main and side", hint: "One big window, the rest stacked beside it" },
        { id: "scrolling", name: "Scrolling", hint: "A strip of columns wider than the screen" },
        { id: "monocle", name: "One at a time", hint: "Every window fills the screen" }
    ]
    readonly property string usual: "dwindle"
    property string shown: usual      // what the island is announcing

    function of(ws) { return ws?.lastIpcObject?.tiledLayout || Theme.Prefs.get("layouts", String(ws?.id ?? ""), usual) }
    function nameOf(id) { return all.find(l => l.id === id)?.name ?? id }
    function next(id) { return all[(all.findIndex(l => l.id === id) + 1) % all.length].id }

    function set(wsId, id) {
        if (!(wsId > 0) || !all.some(l => l.id === id)) return
        run.command = ["hyprctl", "eval", 'hl.workspace_rule({ workspace = "' + wsId + '", layout = "' + id + '" })']
        run.running = true
        Theme.Prefs.set("layouts", String(wsId), id === usual ? undefined : id, false)
    }
    function cycle() {
        const ws = Hyprland.focusedWorkspace
        if (!ws || !(ws.id > 0) || run.running) return
        shown = next(of(ws))
        set(ws.id, shown)
        Theme.OsdState.show("layout")
    }

    Process { id: run; onExited: { Hyprland.refreshWorkspaces(); Hyprland.refreshToplevels(); settle.restart() } }
    Timer { id: settle; interval: 120; onTriggered: { Hyprland.refreshWorkspaces(); Hyprland.refreshToplevels() } }

    IpcHandler {
        target: "layout"
        function cycle(): void { root.cycle() }
        function set(name: string): string {
            const l = root.all.find(l => l.id === name)
            if (!l) return "one of: " + root.all.map(l => l.id).join(", ")
            root.shown = name; root.set(Hyprland.focusedWorkspace?.id ?? 0, name); Theme.OsdState.show("layout"); return l.name
        }
    }
    Connections { target: Hyprland; function onFocusedWorkspaceChanged() { Hyprland.refreshWorkspaces() } }
}
