pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "." as Theme

// One shared, low-rate spectrum (0..1 per bar) for the island and the wallpaper.
// cava only runs while music plays and something can show it: not under a
// fullscreen window, behind the lock screen or on battery saver.
Singleton {
    id: root
    property var bars: []
    readonly property bool wanted: Theme.Media.playing
        && !Theme.Shizuku.locked && !Theme.Prefs.saver
        && !(Hyprland.focusedMonitor?.activeWorkspace?.hasFullscreen ?? false)
        && (Theme.Prefs.get("shell", "liveIsland", true) || Theme.Prefs.get("shell", "desk", true))
    onWantedChanged: if (!wanted) bars = []

    // the small record in the island turns with the same tick, so the bar
    // redraws once per frame instead of running its own 60 fps animation
    property real spin: 0

    function at(i) { return bars[i] ?? 0 }

    Process {
        running: root.wanted
        command: ["cava", "-p", Quickshell.shellDir + "/dashboard/cava-lite.conf"]
        stdout: SplitParser {
            onRead: line => {
                if (!root.wanted) return
                const v = line.split(";")
                v.pop()
                root.bars = v.map(x => x / 100)
                root.spin = (root.spin + 1.1) % 360
            }
        }
    }
}
