pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import "." as Theme

// What the volume / brightness / charger feedback is showing. The centre island
// draws it; osd/Osd.qml draws a floating card instead when the bar is out of sight.
Singleton {
    id: root
    property string type: ""        // "" | "volume" | "brightness" | "power" | "layout"
    readonly property bool active: type !== ""

    // the node must be tracked for its volume to populate
    readonly property var sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: root.sink ? [root.sink] : [] }

    readonly property bool muted: type === "volume" && (sink?.audio?.muted ?? false)
    readonly property bool plugged: !UPower.onBattery
    readonly property real value: type === "brightness" ? Theme.Brightness.percent
        : type === "power" ? (UPower.displayDevice?.percentage ?? 0) * 100
        : (sink?.audio?.volume ?? 0) * 100
    readonly property color tone: muted ? Theme.Shizuku.borderMid
        : type === "brightness" ? Theme.Shizuku.cream
        : type === "power" ? (plugged ? Theme.Shizuku.sage : Theme.Shizuku.slateBlue)
        : Theme.Shizuku.peach
    readonly property string icon: type === "brightness" ? "󰃠"
        : type === "power" ? (plugged ? "\u{F0084}" : "\u{F0079}")
        : muted || value === 0 ? "󰝟" : value < 34 ? "󰕿" : value < 67 ? "󰖀" : "󰕾"

    // focus mode hides the bar and a fullscreen window covers it
    readonly property bool inIsland: (!Theme.Rice.shizuku || Theme.Prefs.get("shell", "liveIsland", true))
        && !Theme.Controls.focus
        && !(Hyprland.focusedMonitor?.activeWorkspace?.hasFullscreen ?? false)

    function show(what) {
        if (what === "brightness") Theme.Brightness.reload()
        type = what
        hide.interval = what === "power" ? 2600 : what === "layout" ? 1700 : 1500
        hide.restart()
    }
    Timer { id: hide; onTriggered: root.type = "" }

    // plugged in / unplugged (not the first reading at startup)
    property bool _armed: false
    Timer { interval: 5000; running: true; onTriggered: root._armed = true }
    Connections {
        target: UPower
        function onOnBatteryChanged() { if (root._armed) root.show("power") }
    }
}
