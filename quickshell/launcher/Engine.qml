import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "../" as Theme
import "answers.js" as Answers

// What the launcher knows: apps, windows, files, emoji, sums, timers and actions
// for whatever was typed, without drawing any of it. LauncherView.qml (Shizuku)
// draws it as it is; Palette.qml adds the shell's own commands for the other rices.
Item {
    id: root

    readonly property var tabs: [
        { name: "Apps", glyph: "\u{F003B}", ask: "Search, calculate, set a timer" },
        { name: "Windows", glyph: "\u{F05B2}", ask: "Which window?" },
        { name: "Files", glyph: "\u{F024B}", ask: "Search your files" },
        { name: "Emoji", glyph: "\u{F01F5}", ask: "Search emoji" },
        { name: "Kaomoji", glyph: "\u{F011B}", ask: "Search faces" }
    ]
    property int tab: 0
    property Item field: null            // the text box, set by whoever draws it
    property bool palette: false         // `>` lists the shell's own commands first (commands() below)
    function commands(q) { return [] }
    property bool mixFiles: false        // a few files among everything else
    function extras(raw) { return [] }   // what a rice adds of its own, just above the web
    function setTab(t) { tab = (t + tabs.length) % tabs.length; if (field) field.text = ""; refresh(); field?.forceActiveFocus() }

    property string query: ""
    readonly property bool browsing: query.trim() === ""
    // icons, emoji and faces lie in a grid, everything else is a list
    readonly property bool gridding: tab === 0 ? browsing : tab >= 3
    readonly property int cols: tab === 3 ? 10 : tab === 4 ? 3 : 5
    property var items: []
    property int activeIndex: 0
    function refresh() {
        if (tab === 2) { findFiles(); return }
        items = tab === 1 ? windows(query.trim().toLowerCase()) : tab >= 3 ? symbols(query.trim().toLowerCase()) : build(query)
        activeIndex = 0
        if (mixFiles && tab === 0 && query.trim().length > 2 && !/^[>+=]/.test(query.trim())) fileWait.restart()
    }
    Component.onCompleted: refresh()

    // ── open windows ──
    function windows(q) {
        const here = Hyprland.focusedWorkspace?.id ?? 0
        return Hyprland.toplevels.values.filter(t => t.workspace && t.title).map(t => {
            const cls = t.wayland?.appId ?? t.lastIpcObject?.class ?? "", e = DesktopEntries.heuristicLookup(cls)
            return { t: t, app: e?.name || cls, icon: Quickshell.iconPath(e?.icon ?? "", "application-x-executable") }
        }).filter(w => !q || (w.app + " " + w.t.title).toLowerCase().includes(q))
          .sort((a, b) => (a.t.workspace.id === here ? 1 : 0) - (b.t.workspace.id === here ? 1 : 0) || a.t.workspace.id - b.t.workspace.id)
          .map(w => ({ kind: "window", name: w.t.title, sub: w.app + (w.t.workspace.id > 0 ? " on workspace " + w.t.workspace.id : " in the scratchpad"), icon: w.icon, win: w.t.wayland,
                       run: () => Hyprland.dispatch("hl.dsp.focus({ window = \"address:0x" + String(w.t.address).replace(/^0x/, "") + "\" })") }))
    }

    // ── files: newest first; nothing hidden, nothing generated ──
    function findFiles() {
        fileWait.restart()
    }
    Timer { id: fileWait; interval: 110; onTriggered: { finder.running = false; finder.want = root.query; finder.running = true } }
    Process {
        id: finder
        property string want: ""
        command: ["sh", "-c", 'find "$HOME" -maxdepth 7 \\( -name ".*" -o -name node_modules -o -name __pycache__ -o -name target -o -name build -o -name venv \\) ! -path "$HOME" -prune -o '
            + (want.trim() ? '\\( -type f -o -type d \\) -iname "*$1*"' : '-type f -mtime -30') + ' -printf "%T@\\t%y\\t%s\\t%p\\n" 2>/dev/null | sort -rn | head -60', "sh",
            want.trim().replace(/[\\*?\[\]]/g, "?").replace(/\s+/g, "*")]
        stdout: StdioCollector {
            onStreamFinished: {
                const mixed = root.mixFiles && root.tab === 0
                if ((root.tab !== 2 && !mixed) || finder.want !== root.query) return
                const home = Quickshell.env("HOME")
                const found = text.split("\n").filter(l => l).slice(0, mixed ? 4 : 60).map(l => {
                    const p = l.split("\t"), path = p.slice(3).join("\t"), i = path.lastIndexOf("/"), dir = path.slice(0, i), name = path.slice(i + 1)
                    const pic = p[1] === "f" && /\.(png|jpe?g|gif|bmp|svg)$/i.test(name)
                    return { kind: "file", name: name, path: path, dir: dir, pic: pic, glyph: Answers.fileGlyph(name, p[1] === "d"),
                             sub: (dir === home ? "Home" : dir.replace(home + "/", "")) + (p[1] === "d" ? "" : ", " + Answers.size(Number(p[2]))) + ", " + Answers.ago(Number(p[0]) * 1000),
                             run: () => Quickshell.execDetached(["xdg-open", path]) }
                })
                if (mixed) {      // after the apps and windows, before the shell's own offers
                    const rest = root.items.filter(i => i.kind !== "file"), cut = rest.findIndex(i => i.kind === "own" || i.kind === "web")
                    if (found.length) root.items = rest.slice(0, cut).concat(found, rest.slice(cut))
                    return
                }
                root.items = found
                root.activeIndex = 0
            }
        }
    }

    // ── emoji and faces, the ones you use first ──
    property var symbolData: ({ emoji: [], kaomoji: [] })
    FileView {
        path: root.tab >= 3 ? Quickshell.shellDir + "/assets/emoji.json" : ""
        printErrors: false
        onLoaded: { root.symbolData = JSON.parse(text()); root.refresh() }
    }
    function symbols(q) {
        const all = tab === 3 ? symbolData.emoji : symbolData.kaomoji, words = q.split(/\s+/)
        let out = all.map((e, i) => ({ e: e, i: i, c: countOf("sym:" + e[0]) }))
        if (q) out = out.filter(x => words.every(w => x.e[1].includes(w)))
        out.sort((a, b) => b.c - a.c || (q ? (b.e[1].split(" ").includes(q) ? 1 : 0) - (a.e[1].split(" ").includes(q) ? 1 : 0) : 0) || a.i - b.i)
        return out.slice(0, 400).map(x => ({ kind: "symbol", name: x.e[1], symbol: x.e[0], sub: "",
                                             run: () => { bump("sym:" + x.e[0]); Quickshell.execDetached(["wl-copy", "--", x.e[0]]) } }))
    }

    // ── launch history (~/.cache/quickshell/launcher.json) ──
    FileView {
        id: histFile
        path: Quickshell.env("HOME") + "/.cache/quickshell/launcher.json"
        printErrors: false
        onAdapterUpdated: writeAdapter()
        onLoaded: root.refresh()
        JsonAdapter {
            id: hist
            property var counts: ({})
        }
    }
    Connections { target: DesktopEntries.applications; function onValuesChanged() { root.refresh() } }
    function countOf(id) { return hist.counts[id] ?? 0 }
    function bump(id) {
        const c = Object.assign({}, hist.counts)
        c[id] = (c[id] ?? 0) + 1
        hist.counts = c
        histFile.writeAdapter()
    }

    // ── shell actions ──
    function ipc(...args) { return () => Quickshell.execDetached(["qs", "ipc", "call", ...args]) }
    readonly property var actions: [
        { name: Theme.Shizuku.light ? "Switch to dark mode" : "Switch to light mode", words: "theme dark light mode appearance", glyph: "\u{F0594}", run: () => Theme.Shizuku.setMode("toggle") },
        { name: "Wallpapers",      words: "wallpaper background picture change", glyph: "\u{F0E09}", run: ipc("wallpaper", "toggle") },
        { name: "Next wallpaper",  words: "wallpaper random shuffle",            glyph: "\u{F049E}", run: () => Theme.Prefs.nextWallpaper() },
        { name: "Settings",        words: "preferences options configure",       glyph: "\u{F0493}", run: ipc("settings", "open", "appearance") },
        { name: "Wi-Fi",           words: "wifi network internet",               glyph: "\u{F05A9}", run: () => Theme.Controls.show("wifi") },
        { name: "Bluetooth",       words: "headphones devices pair",             glyph: "\u{F00AF}", run: () => Theme.Controls.show("bluetooth") },
        { name: "Focus session",   words: "pomodoro timer concentrate 25",       glyph: "\u{F051B}", run: () => Theme.Controls.toggleFocus() },
        { name: "Performance",     words: "cpu memory ram system monitor tasks", glyph: "\u{F04C5}", run: () => Theme.Controls.show("performance") },
        { name: "Workspaces",      words: "overview windows",                    glyph: "\u{F0570}", run: ipc("overview", "open") },
        { name: "Now playing, full screen", words: "stage lyrics karaoke music song", glyph: "\u{F0293}", run: ipc("stage", "toggle") },
        { name: "Inbox",           words: "notifications messages timers bell",  glyph: "\u{F009A}", run: () => Theme.Controls.show("inbox") },
        { name: "Weather",         words: "forecast rain sky temperature",       glyph: "\u{F0595}", run: () => Theme.Controls.show("weather") },
        { name: "Screenshot",      words: "capture picture screen grab",         glyph: "\u{F0104}", run: ipc("capture", "photo") },
        { name: "Record the screen", words: "video capture recording",           glyph: "\u{F0567}", run: ipc("capture", "video") },
        { name: "Pick a colour",   words: "color picker eyedropper hex",         glyph: "\u{F020A}", run: ipc("capture", "colour") },
        { name: "Clipboard",       words: "copy paste history",                  glyph: "\u{F014C}", run: ipc("clipboard", "toggle") },
        { name: "Notes",           words: "paper write quick",                   glyph: "\u{F039A}", run: ipc("notes", "toggle") },
        { name: "Shortcuts",       words: "keys keybinds cheatsheet help",       glyph: "\u{F030C}", run: ipc("keys", "toggle") },
        { name: "Lock",            words: "screen away",                         glyph: "\u{F033E}", run: ipc("lock", "activate") },
        { name: "Power",           words: "shutdown shut down restart reboot sleep suspend log out", glyph: "\u{F0425}", run: () => Theme.Controls.show("power") }
    ]

    // 0 = prefix, 1 = word start, 2 = substring, 3 = other fields, 4 = letters in order, -1 = no match
    function score(name, extra, q) {
        name = (name || "").toLowerCase()
        if (name.startsWith(q)) return 0
        if (name.split(/[\s\-_.]+/).some(w => w.startsWith(q))) return 1
        if (name.includes(q)) return 2
        if (extra.toLowerCase().includes(q)) return 3
        let i = 0
        for (const ch of name) if (ch === q[i]) i++
        return i === q.length ? 4 : -1
    }

    // plain arithmetic only: nothing but numbers and operators ever reaches eval()
    function calc(text) {
        const t = text.replace(/^=/, "").replace(/×/g, "*").replace(/÷/g, "/").replace(/\^/g, "**").trim()
        if (!/^[\d\s.+\-*\/%()]+$/.test(t) || !/\d/.test(t) || !/[+\-*\/%]/.test(t.replace(/^[\s\-+]+/, ""))) return null
        try {
            const v = eval("(" + t + ")")
            return typeof v === "number" && isFinite(v) ? String(Number(v.toPrecision(12))) : null
        } catch (e) { return null }
    }

    function build(text) {
        const raw = text.trim(), q = raw.toLowerCase()
        const apps = DesktopEntries.applications.values.filter(e => e && !e.noDisplay)
        const asApp = e => ({ kind: "app", id: e.id, name: e.name, sub: e.comment || e.genericName || "App",
                              icon: Quickshell.iconPath(e.icon, "application-x-executable"), run: () => { bump(e.id); e.execute() } })
        const byName = (a, b) => (a || "").toLowerCase().localeCompare((b || "").toLowerCase())
        if (q === "")
            return apps.sort((a, b) => countOf(b.id) - countOf(a.id) || byName(a.name, b.name)).map(asApp)
        if (raw.startsWith(">")) {
            const cmd = raw.slice(1).trim()
            const own = palette ? commands(cmd.toLowerCase()) : []
            if (palette && !cmd) return own
            return own.concat([{ kind: "run", name: cmd || "Type a command", sub: "Run in a terminal", glyph: "\u{F018D}",
                      run: () => { if (cmd) Quickshell.execDetached([Theme.Prefs.get("apps", "terminal", "kitty"), "-e", "sh", "-c", cmd + "; exec ${SHELL:-sh}"]) } }])
        }
        const out = []
        const sum = calc(raw)
        if (sum !== null) out.push({ kind: "calc", name: sum, sub: raw + " · Enter copies the answer", glyph: "\u{F00EC}", run: () => Quickshell.execDetached(["wl-copy", "--", sum]) })
        const given = Answers.convert(raw) ?? Answers.colour(raw)
        if (given) out.push({ kind: given.swatch ? "colour" : "calc", swatch: given.swatch ?? "", name: given.name, sub: given.sub, glyph: "\u{F046D}", run: () => Quickshell.execDetached(["wl-copy", "--", given.name]) })
        const when = /^(set\b|a\b|timer|remind|in\b|at\b|for\b|\d+(\.\d+)?\s*[hms]|\d+(\.\d+)?\s*(am|pm)|\d{1,2}:\d{2})/i.test(raw) ? Theme.Timers.parse(raw) : null
        if (when) {
            const end = new Date(Date.now() + when.ms)
            out.push({ kind: "timer", name: when.label || "Timer, " + Theme.Timers.describe(when.ms), sub: "Rings in " + Theme.Timers.describe(when.ms) + ", at " + Qt.formatTime(end, "h:mm ap") + (end.getDate() !== new Date().getDate() ? " on " + Qt.formatDate(end, "dddd") : ""),
                       glyph: "\u{F051B}", run: () => Theme.Timers.add(when.ms, when.label) })
        }
        const found = []
        if (q.length > 1) for (const w of windows(q)) found.push({ s: w.name.toLowerCase().startsWith(q) || w.sub.toLowerCase().startsWith(q) ? 0.6 : 2.6, c: 0, n: w.name, item: w })
        for (const e of apps) {
            const s = score(e.name, [e.genericName, e.comment, (e.keywords || []).join(" "), e.execString].join(" "), q)
            if (s >= 0) found.push({ s: s, c: countOf(e.id), n: e.name, item: asApp(e) })
        }
        for (const a of actions) {
            const s = score(a.name, a.words, q)
            // just under an app that matches equally well; loose letter matches would only be noise
            if (s >= 0 && s < 4) found.push({ s: s + 0.5, c: 0, n: a.name, item: { kind: "action", name: a.name, sub: Theme.Rice.name, glyph: a.glyph, run: a.run } })
        }
        found.sort((a, b) => a.s - b.s || b.c - a.c || byName(a.n, b.n))
        for (const f of found) out.push(f.item)
        for (const e of extras(raw)) out.push(e)
        out.push({ kind: "web", name: "Search the web for “" + raw + "”", sub: "Opens in your browser", glyph: "\u{F059F}",
                   run: () => Quickshell.execDetached(["xdg-open", "https://www.google.com/search?q=" + encodeURIComponent(raw)]) })
        return out
    }

    function hide() { Theme.Controls.close() }
    function launchAt(i) {
        const it = items[i]
        hide()                 // first, so an action that opens a panel isn't closed again
        if (it) it.run()
    }
    function move(d) {
        const n = items.length
        if (n) activeIndex = Math.max(0, Math.min(n - 1, activeIndex + d))
    }
    function cycle(d) { const n = items.length; if (n) activeIndex = (activeIndex + d + n) % n }
}
