import QtQuick
import Quickshell
import Quickshell.Io
import "../" as Theme

// The engine plus the shell's own commands, for the launchers that take `>`:
// >wallpaper and >colours change the look without leaving the launcher. Sora and
// Tsukue draw this in their own way (sora/Launch.qml, tsukue/Finder.qml).
Engine {
    id: root
    palette: true
    // "list", "grid" (emoji and faces), "walls" or "tones"
    readonly property string mode: /^>\s*wallpaper/i.test(query) ? "walls" : /^>\s*colou?rs/i.test(query) ? "tones" : tab >= 3 ? "grid" : "list"
    readonly property string rest: query.replace(/^>\s*\w+\s?/, "").trim().toLowerCase()

    function type(t) { field.text = t; field.forceActiveFocus() }
    Component.onCompleted: { if (Theme.Controls.launchText) { type(Theme.Controls.launchText); Theme.Controls.launchText = "" } }

    // ── commands ──
    readonly property var own: [
        { name: "Wallpaper",  sub: "Change the picture, and every colour with it", words: "background image", glyph: "\u{F0E09}", keep: true, run: () => root.type(">wallpaper ") },
        { name: "Colours",    sub: "The same picture, worn differently", words: "colors scheme palette flavour", glyph: "\u{F03D8}", keep: true, run: () => root.type(">colours ") },
        { name: "Rice",       sub: "Trade this whole desktop for another", words: "theme shizuku sora tsukue look switch", glyph: "\u{F0328}", run: () => Theme.Rice.picking = true },
        { name: Theme.Shizuku.light ? "Dark" : "Light", sub: Theme.Shizuku.light ? "Turn the lights down" : "Turn the lights up", words: "light dark mode theme", glyph: Theme.Shizuku.light ? "\u{F0594}" : "\u{F0599}", run: () => Theme.Shizuku.setMode("toggle") }
    ]
    function commands(q) {
        const skip = ["Wallpapers", "Switch to dark mode", "Switch to light mode"]
        const all = own.map(a => Object.assign({ kind: "action" }, a))
            .concat(actions.filter(a => !skip.includes(a.name)).map(a => ({ kind: "action", name: a.name, sub: "", words: a.words, glyph: a.glyph, run: a.run })))
        if (!q) return all
        return all.map(a => ({ a: a, s: score(a.name, a.words, q) })).filter(x => x.s >= 0 && x.s < 4).sort((x, y) => x.s - y.s).map(x => x.a)
    }

    // ── >wallpaper ──
    property var walls: []
    readonly property var wallsFound: mode === "walls" ? walls.filter(w => !rest || w.name.toLowerCase().includes(rest)) : []
    Process {
        running: root.mode === "walls" && root.walls.length === 0
        command: [Quickshell.shellDir + "/scripts/wallpaper.py", "list"]
        stdout: StdioCollector { onStreamFinished: { try { root.walls = JSON.parse(text) } catch (e) {} } }
    }

    // ── >colours ──
    property var tones_: []
    property string toneNow: ""
    readonly property var toneNames: ({ soft: "Soft", deep: "Deep", rich: "Rich", mono: "Mono", duo: "Duo", second: "Swapped", tonal: "Tonal", earthy: "Earthy" })
    readonly property var tonesFound: mode === "tones" ? tones_.filter(f => !rest || toneNames[f.id].toLowerCase().includes(rest)) : []
    onModeChanged: if (mode === "tones") ask.running = true
    Process {
        id: ask
        command: [Quickshell.shellDir + "/scripts/wallpaper.py", "flavours"]
        stdout: StdioCollector { onStreamFinished: { try { const d = JSON.parse(text); root.toneNow = d.current; root.tones_ = d.flavours } catch (e) {} } }
    }
}
