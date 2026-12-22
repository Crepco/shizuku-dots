pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "." as Theme

// Which rice is on. A rice is a whole look: its own bar, panels, window style,
// type and shapes, and it remembers its own wallpaper, light/dark and colour
// flavour. Everything behind them (network, media, notifications, timers…) is
// shared, and only the rice in use is loaded.
//   shizuku  three islands along the top, slanted cuts
//   sora     a frame around the screen, a bar down the side, panels that grow out of the frame
// modes/RiceTransition.qml plays the change; sora/RicePicker.qml is the chooser (Super+D).
Singleton {
    id: root
    readonly property var all: [
        { id: "shizuku", name: "Shizuku", line: "Three islands and slanted cuts" },
        { id: "sora",    name: "Sora",    line: "A frame that opens into panels" }
    ]
    readonly property string current: Theme.Prefs.get("shell", "rice", "shizuku") === "sora" ? "sora" : "shizuku"
    readonly property bool sora: current === "sora"
    readonly property string other: sora ? "shizuku" : "sora"

    readonly property string wallDir: Quickshell.env("HOME") + "/Pictures/wallpapers/"
    readonly property var firstLook: ({
        shizuku: { wallpaper: Theme.Shizuku.wallpaper, still: Theme.Shizuku.wallStill, mode: "dark", flavour: "soft" },
        sora:    { wallpaper: wallDir + "coral-cloud-stairs.png", still: wallDir + "coral-cloud-stairs.png", mode: "dark", flavour: "tonal" }
    })
    // what a rice looks like: live for the one in use, remembered for the other
    function look(id) {
        if (id === current) return snapshot()
        return Object.assign({}, firstLook[id], Theme.Prefs.get("rices", id, {}))
    }
    function snapshot() {
        const y = Theme.Shizuku, hex = c => String(c)
        return { wallpaper: y.wallpaper, still: y.wallStill, mode: y.light ? "light" : "dark", flavour: y.flavour,
                 colors: { bg: hex(y.bg), surfaceAlt: hex(y.surfaceAlt), surface: hex(y.surface), fg: hex(y.fg), peach: hex(y.peach), cream: hex(y.cream), slateBlue: hex(y.slateBlue) } }
    }

    property bool picking: false          // the chooser is up
    property bool busy: false             // a change is playing
    signal requested(string id)           // modes/RiceTransition.qml covers the screen, then calls wear()
    property bool hasTransition: false
    property bool tidyFirst: false        // something was open and needs a moment to go

    function set(id) {
        if (!all.some(r => r.id === id) || id === current || busy || Theme.Shizuku.switching) return
        tidyFirst = picking || Theme.Controls.open !== ""
        picking = false
        Theme.Controls.close()
        if (hasTransition) { busy = true; requested(id) }
        else wear(id)
    }
    function wear(id) {
        const next = look(id)
        Theme.Prefs.set("rices", current, snapshot(), false)
        Theme.Prefs.set("shell", "rice", id)      // this one reloads Hyprland, for the window style
        Theme.Shizuku.dress(next.wallpaper, next.mode, next.flavour)
    }

    // qs ipc call rice picker | toggle | set sora | current
    IpcHandler {
        target: "rice"
        function picker(): void { root.picking = !root.picking }
        function toggle(): void { root.set(root.other) }
        function set(name: string): string {
            if (!root.all.some(r => r.id === name)) return "one of: " + root.all.map(r => r.id).join(", ")
            root.set(name); return name
        }
        function current(): string { return root.current }
    }
}
