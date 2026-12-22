pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "." as Theme

// Screenshots, recordings and picked colours. The capture screen
// (capture/Capture.qml) decides what to take, this takes it, and the print that
// slides in afterwards (capture/Print.qml) shows the result.
Singleton {
    id: root
    readonly property string shots: Quickshell.env("HOME") + "/Pictures/Screenshots"
    readonly property string videos: Quickshell.env("HOME") + "/Videos/Recordings"
    readonly property string tmp: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"

    // ── the frozen screen everything is cut from ──
    property string mode: ""              // "" | "photo" | "video" | "colour"
    property string frame: ""             // the grab, as a lossless .ppm
    property string monitor: ""
    property bool sound: false            // record what the speakers play
    property var card: null              // { kind, path, thumb, w, h, x, y, secs } or { kind: "colour", hex }

    function stamp() { return Qt.formatDateTime(new Date(), "yyyyMMdd_HHmmss") }

    // wait: how long to give a closing panel before the screen freezes
    function begin(what, wait) {
        if (recording && what === "video") { stop(); return }
        if (mode !== "") { mode = what; return }
        if (hush) return
        card = null
        monitor = Hyprland.focusedMonitor?.name ?? ""
        Hyprland.refreshToplevels()
        grab.next = what
        grab.command = ["sh", "-c", 'rm -f "$1"/shizuku-frame-*.ppm; exec grim -o "$2" -t ppm "$1/shizuku-frame-$3.ppm"',
                        "sh", tmp, monitor, stamp()]
        grab.file = tmp + "/shizuku-frame-" + grab.command[6] + ".ppm"
        hush = true
        settle.interval = wait ?? 70
        settle.restart()
    }
    // The compositor draws the pointer into the grab. A clear layer that asks for
    // no pointer (capture/Hush.qml) goes up for the moment it takes.
    property bool hush: false
    Timer { id: settle; interval: 70; onTriggered: grab.running = true }
    function cancel() { mode = "" }
    Process {
        id: grab
        property string next: ""
        property string file: ""
        onExited: code => {
            root.hush = false
            if (code !== 0) { root.fail("Couldn't read the screen"); return }
            root.frame = file
            if (next === "all") root.take(null); else root.mode = next
        }
    }

    // ── photo: r is in image pixels, null for the whole screen ──
    function take(r) {
        const path = shots + "/" + stamp() + ".png"
        cut.shot = { kind: "photo", path: path, thumb: path, w: r?.w ?? 0, h: r?.h ?? 0, x: r?.x ?? 0, y: r?.y ?? 0 }
        cut.command = ["sh", "-c", 'mkdir -p "$(dirname "$2")" && magick "$1" ' + (r ? '-crop "$3" +repage ' : "")
                       + '-define png:compression-level=4 "$2" && { wl-copy -t image/png < "$2" >/dev/null 2>&1; magick identify -format "%w %h" "$2"; }',
                       "sh", frame, path, r ? r.w + "x" + r.h + "+" + r.x + "+" + r.y : ""]
        cut.running = true
        mode = ""
    }
    Process {
        id: cut
        property var shot: null
        stdout: StdioCollector { id: cutOut }
        onExited: code => {
            if (code !== 0) { root.fail("The screenshot wasn't saved"); return }
            const s = cutOut.text.trim().split(" ")
            root.card = Object.assign({}, shot, { w: +s[0], h: +s[1] })
        }
    }

    function pick(hex) {
        Quickshell.execDetached(["wl-copy", hex])
        card = { kind: "colour", hex: hex }
        mode = ""
    }

    // ── recording: r is in layout coordinates, null for the whole screen ──
    property bool recording: false
    property var region: null
    property int seconds: 0
    readonly property string clock: Math.floor(seconds / 60) + ":" + String(seconds % 60).padStart(2, "0")
    property string _video: ""

    function record(r) {
        if (recording) return
        const mon = Hyprland.monitors.values.find(m => m.name === monitor) ?? Hyprland.focusedMonitor
        // yuv420p needs even sizes
        region = r ? { x: Math.round(r.x), y: Math.round(r.y), w: Math.max(16, Math.floor(r.w / 2) * 2), h: Math.max(16, Math.floor(r.h / 2) * 2), mon: monitor } : null
        const a = ["wf-recorder", "-y", "-o", monitor]
        if (region) a.push("-g", (region.x + (mon?.x ?? 0)) + "," + (region.y + (mon?.y ?? 0)) + " " + region.w + "x" + region.h)
        // 60 frames are plenty, and dropping the rest first saves most of the work.
        // On an upside-down mounted screen wf-recorder turns the video the wrong way
        // unless the filter names a flip; "@hflip" is only a label, so nothing is flipped.
        a.push("-F", (mon?.lastIpcObject?.transform ?? 0) === 2 ? "fps@hflip=60" : "fps=60")
        // the graphics card encodes when it can (it refuses tiny areas)
        const card = !region || (region.w >= 160 && region.h >= 64)
        _video = videos + "/" + stamp() + ".mp4"
        a.push("-f", _video)
        // the capture screen has to be gone before the first frame
        rec.command = ["sh", "-c", 'mkdir -p "$1"; shift; sleep .15; snd=$1; shift; '
                       + '[ "$snd" = 1 ] && set -- "$@" --audio="$(pactl get-default-sink).monitor"; '
                       + (card ? 'if [ -e /dev/nvidia0 ]; then exec "$@" -c h264_nvenc -x bgr0 -p preset=p4 -p cq=24; fi; ' : "")
                       + 'exec "$@" -x yuv420p -p preset=ultrafast -p crf=22', "sh", videos, sound ? "1" : "0"].concat(a)
        seconds = 0
        mode = ""
        rec.running = true
        recording = true
    }
    function stop() { if (rec.running) rec.signal(2) }
    Timer { running: root.recording; repeat: true; interval: 1000; onTriggered: root.seconds++ }
    Process {
        id: rec
        onExited: {
            root.recording = false
            const region = root.region
            root.region = null
            still.shot = { kind: "video", path: root._video, thumb: root.tmp + "/shizuku-video-" + root.stamp() + ".png", secs: root.seconds, x: region?.x ?? 0, y: region?.y ?? 0 }
            still.command = ["sh", "-c", 'rm -f "$3"/shizuku-video-*.png; ffmpeg -v error -y -i "$1" -frames:v 1 "$2" && { printf "file://%s\\r\\n" "$1" | wl-copy -t text/uri-list >/dev/null 2>&1; magick identify -format "%w %h" "$2"; }',
                             "sh", root._video, still.shot.thumb, root.tmp]
            still.running = true
        }
    }
    Process {
        id: still
        property var shot: null
        stdout: StdioCollector { id: stillOut }
        onExited: code => {
            if (code !== 0) { root.fail("The recording wasn't saved"); return }
            const s = stillOut.text.trim().split(" ")
            root.card = Object.assign({}, shot, { w: +s[0], h: +s[1] })
        }
    }

    function fail(why) { mode = ""; Quickshell.execDetached(["notify-send", "-a", "Capture", "Capture", why]) }

    // ── what the print can do ──
    function open(p) { Quickshell.execDetached(["xdg-open", p.path]) }
    function reveal(p) { Quickshell.execDetached(["xdg-open", p.path.slice(0, p.path.lastIndexOf("/"))]) }
    function bin(p) { Quickshell.execDetached(["gio", "trash", p.path]); card = null }

    // ── pictures pinned on top of the windows ──
    property var pins: []
    function pin(p) { pins = pins.concat([Object.assign({ id: Date.now(), mon: monitor }, p)]); card = null }
    function unpin(id) { pins = pins.filter(p => p.id !== id) }

    IpcHandler {
        target: "capture"
        function photo(): void { root.begin("photo") }
        function video(): void { root.begin("video") }
        function colour(): void { root.begin("colour") }
        function screen(): void { root.begin("all") }
        function stop(): void { root.stop() }
        function cancel(): void { root.cancel() }
    }
}
