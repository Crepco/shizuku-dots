pragma Singleton
import QtQuick
import Quickshell.Hyprland

// Shared open-state for the bar islands / popups.
//   open: "" | "cc" | "monitors" | "clock" | "launcher" | "inbox" | "power"
//   page: control-center sub page — "main" | "wifi" | "bluetooth" | "monitors"
//   screen: monitor the island opened on (focused monitor at open time)
QtObject {
    property string open: ""
    property string page: "main"
    property string screen: ""
    property int dashTab: 0           // clock dashboard: 0 dashboard, 1 media, 2 weather, 3 performance, 4 controls

    property string launchText: ""    // what the launcher should open with (sora/Launch.qml)

    signal stageRequested()           // stage/Stage.qml: the full-screen player

    property bool dnd: false
    property bool nightLight: false

    // focus mode: bar hidden, popups silenced, wallpaper dimmed, a countdown on top
    // (modes/Focus.qml draws the timer and ends the session)
    property bool focus: false
    property real focusEnd: 0          // ms since epoch
    property int focusMins: 25
    property bool _dndBefore: false
    function startFocus(mins) {
        if (!focus) _dndBefore = dnd
        focusMins = mins > 0 ? mins : 25
        focusEnd = Date.now() + focusMins * 60000
        dnd = true
        focus = true
    }
    function stopFocus() {
        if (!focus) return
        focus = false
        dnd = _dndBefore
    }
    function toggleFocus() { focus ? stopFocus() : startFocus(focusMins) }

    function _resolve(name) {
        switch (name) {
            // the control center lives in the middle island's "Controls" tab
            case "wifi":       return { open: "clock", page: "wifi", tab: 4 }
            case "bluetooth":  return { open: "clock", page: "bluetooth", tab: 4 }
            case "monitors":   return { open: "clock", page: "monitors", tab: 4 }
            case "system": case "cc": case "volume": case "brightness": case "controls":
                               return { open: "clock", page: "main", tab: 4 }
            case "dashboard":   return { open: "clock", page: "main", tab: 0 }
            case "media":       return { open: "clock", page: "main", tab: 1 }
            case "weather":     return { open: "clock", page: "main", tab: 2 }
            case "performance": return { open: "clock", page: "main", tab: 3 }
            default:           return { open: name, page: "main" }
        }
    }

    function _set(r) {
        if (open === "") screen = Hyprland.focusedMonitor?.name ?? ""
        if (r.tab !== undefined) dashTab = r.tab
        page = r.page; open = r.open
    }
    function toggle(name) {
        const r = _resolve(name)
        if (open === r.open && page === r.page
            && (r.tab === undefined || r.tab === dashTab)) close()
        else _set(r)
    }
    function show(name) { _set(_resolve(name)) }
    function go(p)      { page = p }
    function close()    { open = ""; page = "main" }
}
