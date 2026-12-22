pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Shared backlight state. sysfs doesn't emit inotify events, so consumers
// can't watch the brightness file — instead every write path calls reload()
// (panel slider, OSD ipc) and all readers share this one source of truth.
Singleton {
    id: root

    property string device: "amdgpu_bl1"   // fallback; auto-detected below
    property int curr: 0
    property int max: 1
    readonly property int percent: max > 0 ? Math.round(100 * curr / max) : 0

    function reload() { currFile.reload() }

    function setPercent(pct) {
        _want = Math.min(100, Math.max(1, Math.round(pct)))
        curr = Math.round(_want / 100 * max)      // sliders follow the finger, not the process
        _next()
    }
    // one brightnessctl at a time; whatever was asked for meanwhile runs next
    property int _want: -1
    function _next() {
        if (setProc.running || _want < 0) return
        setProc.command = ["brightnessctl", "-d", root.device, "set", _want + "%", "-q"]
        _want = -1
        setProc.running = true
    }

    // First device under /sys/class/backlight wins (laptops have exactly one).
    Process {
        id: detectProc
        command: ["sh", "-c", "ls /sys/class/backlight/ | head -n1"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const d = text.trim()
                if (d) root.device = d
            }
        }
    }

    FileView {
        id: currFile
        path: "/sys/class/backlight/" + root.device + "/brightness"
        watchChanges: true
        onLoaded: root.curr = parseInt(text())
    }
    FileView {
        path: "/sys/class/backlight/" + root.device + "/max_brightness"
        watchChanges: false
        onLoaded: root.max = parseInt(text())
    }

    Process { id: setProc; onExited: root._want < 0 ? root.reload() : Qt.callLater(root._next) }
}
