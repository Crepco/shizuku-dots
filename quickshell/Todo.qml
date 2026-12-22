pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "." as Theme

// Things to do today: "lab record", "call the bank 11:30", "tomorrow 9am gym".
// A time anywhere in the line is taken out of it and rings when it comes. What is
// left undone stays for tomorrow, what is done is gone by the morning. Kept in
// ~/.local/state/quickshell/today.json.
//   qs ipc call today add "call the bank 11:30"
Singleton {
    id: root
    property var list: []            // { id, text, due, done, rang }: ms since epoch, or 0
    readonly property int left: list.filter(t => !t.done).length
    readonly property var next: shown.find(t => !t.done && t.due > 0) ?? null
    // what has a time first, then the rest as it came, then what is done
    readonly property var shown: list.slice().sort((a, b) => (a.done ? 1 : 0) - (b.done ? 1 : 0)
        || (a.done ? b.done - a.done : (a.due ? 0 : 1) - (b.due ? 0 : 1) || a.due - b.due || a.id - b.id))
    function wake() {}

    // → { text, due }
    function parse(line) {
        let t = line.trim(), day = 0
        t = t.replace(/\btomorrow\b/i, () => { day = 1; return "" })
        const m = t.match(/\b(?:(?:at|by)\s+)?(\d{1,2}(?::\d{2})?\s*(?:am|pm))\b|\b(?:(?:at|by)\s+)?(\d{1,2}:\d{2})\b|\b(?:at|by)\s+(\d{1,2})\b/i)
        let due = 0
        if (m) {
            const p = Theme.Timers.parse(m[1] ?? m[2] ?? m[3] + ":00")
            if (p) { due = Math.round((Date.now() + p.ms) / 60000) * 60000; t = t.replace(m[0], "") }
        }
        if (day) {
            const d = due ? new Date(due) : new Date(new Date().setHours(9, 0, 0, 0)), now = new Date()
            due = new Date(now.getFullYear(), now.getMonth(), now.getDate() + 1, d.getHours(), d.getMinutes()).getTime()
        }
        t = t.replace(/\s+/g, " ").replace(/^[\s,]+|[\s,]+$/g, "")
        return { text: t ? t[0].toUpperCase() + t.slice(1) : "", due: due }
    }
    function addText(line) {
        const p = parse(line)
        if (!p.text) return false
        _set(list.concat([{ id: Date.now(), text: p.text, due: p.due, done: 0, rang: false }]))
        return true
    }
    function toggle(id) { _set(list.map(t => t.id === id ? Object.assign({}, t, { done: t.done ? 0 : Date.now() }) : t)) }
    function remove(id) { _set(list.filter(t => t.id !== id)) }
    function when(t) {
        const d = new Date(t.due), n = new Date()
        return (d.toDateString() === n.toDateString() ? "" : d < n ? "since " + Qt.formatDate(d, "ddd") + " " : Qt.formatDate(d, "ddd") + " ") + Qt.formatTime(d, "h:mm ap")
    }

    function _set(l) { list = l; store.setText(JSON.stringify(l)) }
    // yesterday's ticks go in the morning
    function sweep() {
        const day = new Date(); day.setHours(0, 0, 0, 0)
        if (list.some(t => t.done && t.done < day.getTime())) _set(list.filter(t => !t.done || t.done >= day.getTime()))
    }

    readonly property var waiting: list.filter(t => t.due && !t.done && !t.rang)
    Timer {
        running: root.list.length > 0
        interval: 5000; repeat: true; triggeredOnStart: true
        onTriggered: {
            root.sweep()
            const now = Date.now(), due = root.waiting.filter(t => t.due <= now)
            if (!due.length) return
            root._set(root.list.map(t => due.includes(t) ? Object.assign({}, t, { rang: true }) : t))
            const t = due[due.length - 1]
            if (now - t.due > 3600000) return            // long past: it is on the list, no need to ring
            Theme.Notifs.note("Today", t.text, "It is " + Qt.formatTime(new Date(t.due), "h:mm ap"), "\u{F0020}")
            Theme.Timers.call({ id: t.id, label: t.text, end: t.due, total: 0, todo: t.id })
        }
    }

    FileView {
        id: store
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/quickshell/today.json"
        printErrors: false
        blockLoading: true
        onLoaded: { try { root.list = JSON.parse(text()) } catch (e) {} }
    }
    IpcHandler {
        target: "today"
        function add(text: string): string { return root.addText(text) ? "added" : "nothing to add in that" }
        function list(): string { return root.shown.map(t => (t.done ? "[x] " : "[ ] ") + t.text + (t.due ? "  " + root.when(t) : "")).join("\n") }
        function clear(): void { root._set([]) }
    }
}
