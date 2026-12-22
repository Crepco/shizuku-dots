pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "." as Theme

// Countdowns and reminders: "10m tea", "1h30", "at 5:30pm call mom". The centre
// island counts the next one down and rings when it is over; the inbox and the
// launcher set them. Kept in ~/.cache/quickshell/timers.json, so a reload or a
// restart doesn't lose any (one that ran out meanwhile rings at once).
//   qs ipc call timers add "10m tea"
Singleton {
    id: root
    property var list: []                       // soonest first: { id, label, end, total }
    readonly property bool any: list.length > 0
    readonly property var next: list[0] ?? null
    property real now: Date.now()
    property var ringing: null                  // the one that just ended

    function left(t) { return Math.max(0, t.end - now) }
    function part(t) { return t.total > 0 ? Math.min(1, left(t) / t.total) : 0 }
    function clock(ms) {
        const s = Math.ceil(ms / 1000), h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60)
        return (h ? h + ":" + String(m).padStart(2, "0") : m) + ":" + String(s % 60).padStart(2, "0")
    }
    function at(t) { return Qt.formatTime(new Date(t.end), "h:mm ap") }

    // "10", "10m tea", "1h 30m", "90s", "5:30pm call mom", "at 17:30" → { ms, label } or null
    function parse(text) {
        let t = text.trim().replace(/^(set\s+)?(a\s+)?(timer|remind(er)?(\s+me)?)\b/i, "").trim().replace(/^(for|in|at)\s+/i, "")
        let m = t.match(/^(\d{1,2}):(\d{2})\s*(am|pm)?\b|^(\d{1,2})\s*(am|pm)\b/i)
        if (m) {
            let h = Number(m[1] ?? m[4]); const min = Number(m[2] ?? 0), half = (m[3] ?? m[5] ?? "").toLowerCase()
            if (h > 23 || min > 59 || (half && (h < 1 || h > 12))) return null
            if (half) h = h % 12 + (half === "pm" ? 12 : 0)
            const d = new Date(); d.setHours(h, min, 0, 0)
            // no am or pm: the next time the clock shows it
            while (d.getTime() <= Date.now()) d.setTime(d.getTime() + (half || h > 12 || h === 0 ? 24 : 12) * 3600000)
            return { ms: d.getTime() - Date.now(), label: _name(t.slice(m[0].length)) }
        }
        m = t.match(/^(?:(\d+(?:\.\d+)?)\s*h(?:ours?|rs?)?)?\s*(?:(\d+(?:\.\d+)?)\s*(?:m(?:in(?:ute)?s?)?|(?=\s|$)))?\s*(?:(\d+)\s*s(?:ec(?:ond)?s?)?)?(?=\s|$)/i)
        if (!m || !(m[1] || m[2] || m[3])) return null
        const ms = Math.round((Number(m[1] ?? 0) * 3600 + Number(m[2] ?? 0) * 60 + Number(m[3] ?? 0)) * 1000)
        return ms >= 1000 && ms <= 7 * 86400000 ? { ms: ms, label: _name(t.slice(m[0].length)) } : null
    }
    function _name(s) { s = s.trim().replace(/^(to|for)\s+/i, ""); return s ? s[0].toUpperCase() + s.slice(1) : "" }
    function describe(ms) {
        const s = Math.round(ms / 1000), h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60)
        return [h ? h + " h" : "", m ? m + " min" : "", !h && s % 60 ? s % 60 + " s" : ""].filter(x => x).join(" ")
    }

    function add(ms, label) {
        now = Date.now()
        _set(list.concat([{ id: now + Math.random(), label: label || "", end: now + ms, total: ms }]))
    }
    function addText(text) { const p = parse(text); if (p) add(p.ms, p.label); return p !== null }
    function remove(id) { _set(list.filter(t => t.id !== id)) }
    function snooze(mins) { const r = ringing; hush(); if (r) add(mins * 60000, r.label) }
    function call(t) { ringing = t; ring.count = 0; ring.restart(); quiet.restart() }      // Todo.qml rings here too
    function hush() { ringing = null; ring.stop(); quiet.stop() }

    function _set(l) { list = l.sort((a, b) => a.end - b.end); store.setText(JSON.stringify(list)) }

    Timer {
        interval: 1000; repeat: true; triggeredOnStart: true
        running: root.any
        onTriggered: {
            root.now = Date.now()
            const done = root.list.filter(t => t.end <= root.now)
            if (!done.length) return
            root._set(root.list.filter(t => t.end > root.now))
            const t = done[done.length - 1]
            Theme.Notifs.note("Timer", t.label || "Time's up", root.describe(t.total) + " are over", "\u{F0020}")
            root.call(t)
        }
    }
    // three soft rings, then only the island keeps asking; it gives up after two minutes
    Timer {
        id: ring
        property int count: 0
        interval: 2600; repeat: true; triggeredOnStart: true
        onTriggered: {
            if (count++ >= 3) { stop(); return }
            Quickshell.execDetached(["sh", "-c", 'f=/usr/share/sounds/freedesktop/stereo/complete.oga; [ -f "$f" ] && pw-play --volume 0.7 "$f"'])
        }
    }
    Timer { id: quiet; interval: 120000; onTriggered: root.ringing = null }

    FileView {
        id: store
        path: Quickshell.env("HOME") + "/.cache/quickshell/timers.json"
        printErrors: false
        blockLoading: true
        onLoaded: { try { root.list = JSON.parse(text()) } catch (e) {} }
    }
    IpcHandler {
        target: "timers"
        function add(text: string): string { return root.addText(text) ? "set" : "could not read a time in that" }
        function clear(): void { root._set([]); root.hush() }
        function dismiss(): void { root.hush() }
    }
}
