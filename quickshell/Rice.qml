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
//   tsukue   a desk: a strip of icons on the right that opens into a column with everything in it
// modes/RiceTransition.qml plays the change; modes/RicePicker.qml is the chooser (Super+D).
Singleton {
    id: root
    readonly property var all: [
        { id: "shizuku", name: "Shizuku", line: "Three islands and slanted cuts" },
        { id: "sora",    name: "Sora",    line: "A frame that opens into panels" },
        { id: "tsukue",  name: "Tsukue",  line: "A strip of icons that opens into a desk" }
    ]
    readonly property string current: { const r = Theme.Prefs.get("shell", "rice", "shizuku"); return all.some(x => x.id === r) ? r : "shizuku" }
    readonly property bool shizuku: current === "shizuku"
    readonly property bool sora: current === "sora"
    readonly property bool tsukue: current === "tsukue"
    readonly property int at: all.findIndex(r => r.id === current)
    readonly property string name: all[at].name
    readonly property string next: all[(at + 1) % all.length].id

    readonly property string wallDir: Quickshell.env("HOME") + "/Pictures/wallpapers/"
    readonly property var firstLook: ({
        shizuku: { wallpaper: Theme.Shizuku.wallpaper, still: Theme.Shizuku.wallStill, mode: "dark", flavour: "soft",
                   colors: { bg: "#20202f", surfaceAlt: "#2a2a3c", surface: "#363849", fg: "#e9cdb0", peach: "#e2aaa1", cream: "#e9cdb0", slateBlue: "#7a8ca8" } },
        sora:    { wallpaper: wallDir + "coral-cloud-stairs.png", still: wallDir + "coral-cloud-stairs.png", mode: "dark", flavour: "tonal",
                   colors: { bg: "#0d1a22", surfaceAlt: "#142530", surface: "#1e333f", fg: "#dbe9f0", peach: "#8fc6dc", cream: "#e8a893", slateBlue: "#9db2d8" } },
        tsukue:  { wallpaper: wallDir + "snowfall-in-forest.mp4", still: Quickshell.shellDir + "/assets/tsukue.jpg", mode: "dark", flavour: "earthy",
                   colors: { bg: "#111919", surfaceAlt: "#172322", surface: "#223130", fg: "#dce8e7", peach: "#a1c9a8", cream: "#d9be89", slateBlue: "#8eb4bf" } }
    })
    // what a rice looks like: live for the one in use, remembered for the others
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

    // qs ipc call rice picker | toggle (the next one round) | set sora | current
    IpcHandler {
        target: "rice"
        function picker(): void { root.picking = !root.picking }
        function toggle(): void { root.set(root.next) }
        function set(name: string): string {
            if (!root.all.some(r => r.id === name)) return "one of: " + root.all.map(r => r.id).join(", ")
            root.set(name); return name
        }
        function current(): string { return root.current }
    }
}
