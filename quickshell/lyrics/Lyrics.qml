// Shizuku lyrics: synced lyrics for whatever is playing, floating at the bottom
// of the screen. The current line fills with the accent as it is sung, the next
// one waits underneath. Clicks go straight through to your windows.
// Super+Y or `qs ipc call lyrics toggle`; it remembers whether it was on.
// Lyrics come from scripts/lyrics.py (a .lrc beside local files, else lrclib.net).
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../" as Theme

Scope {
    id: root
    readonly property string flagPath: Quickshell.env("HOME") + "/.cache/shizuku/lyrics-on"
    property bool enabled: false
    property var lines: []          // [[seconds, text], ...]
    property string key: ""         // which song `lines` belongs to
    property bool loading: false
    property real pos: 0            // playback position, smoothed between MPRIS updates
    property int idx: -1            // current line

    readonly property var player: Theme.Media.player
    readonly property bool playing: Theme.Media.playing
    readonly property string songKey: player ? [player.trackArtist, player.trackTitle, Math.round(Theme.Media.length)].join("\n") : ""
    readonly property bool shown: enabled && lines.length > 0 && songKey === key && !!player

    // on/off survives restarts
    FileView {
        path: root.flagPath; blockLoading: true; printErrors: false
        onLoaded: root.enabled = text().trim() === "1"
    }
    function setEnabled(on) {
        enabled = on
        Quickshell.execDetached(["sh", "-c", "mkdir -p \"$(dirname \"$1\")\" && echo $2 > \"$1\"", "_", flagPath, on ? "1" : "0"])
        if (on) fetchIfNeeded()
    }
    IpcHandler {
        target: "lyrics"
        function toggle(): void { root.setEnabled(!root.enabled) }
        function on(): void { root.setEnabled(true) }
        function off(): void { root.setEnabled(false) }
        function status(): string {
            return JSON.stringify({ enabled: root.enabled, shown: root.shown, lines: root.lines.length, loading: root.loading,
                                    song: root.songKey, key: root.key, player: root.player?.identity ?? "", idx: root.idx, pos: root.pos })
        }
    }

    // ── fetching ──
    onSongKeyChanged: { lines = []; idx = -1; fetchIfNeeded() }
    onEnabledChanged: fetchIfNeeded()
    function fetchIfNeeded() {
        if (!enabled || !player || !player.trackTitle || songKey === key || fetcher.running) return
        const p = player
        fetcher.want = songKey
        fetcher.command = ["python3", Quickshell.shellDir + "/scripts/lyrics.py",
            p.trackArtist || "", p.trackTitle || "", p.trackAlbum || "",
            String(Math.round(Theme.Media.length)), String(p.metadata?.["xesam:url"] ?? "")]
        loading = true
        fetcher.running = true
    }
    Process {
        id: fetcher
        property string want: ""
        stdout: StdioCollector {
            onStreamFinished: {
                let d = { lines: [] }
                try { d = JSON.parse(text) } catch (e) {}
                root.lines = d.lines || []
                root.key = fetcher.want
                root.loading = false
                root.idx = -1
            }
        }
        onExited: {
            root.loading = false
            if (fetcher.want !== root.songKey) Qt.callLater(root.fetchIfNeeded)   // song changed meanwhile
        }
    }

    // ── timing ──
    // MPRIS position is an estimate Quickshell recomputes on read; poll it smoothly
    Timer {
        interval: 33; repeat: true
        running: root.shown
        onTriggered: {
            root.pos = root.player.position
            // last line whose time has passed
            let i = root.idx
            const L = root.lines
            if (i < 0 || i >= L.length || L[i][0] > root.pos) i = -1
            while (i + 1 < L.length && L[i + 1][0] <= root.pos + 0.15) i++
            root.idx = i
        }
    }
    readonly property string cur: idx >= 0 ? lines[idx][1] : ""
    readonly property string next: {
        for (let j = idx + 1; j < lines.length; j++) if (lines[j][1] !== "") return lines[j][1]
        return ""
    }
    // how far through the current line we are (it ends when the next one starts)
    readonly property real fill: {
        if (idx < 0) return 0
        const start = lines[idx][0]
        const end = idx + 1 < lines.length ? lines[idx + 1][0] : start + 4
        // sing across ~85% of the gap: lines usually end before the next begins
        return Math.max(0, Math.min(1, (pos - start) / Math.max(0.4, (end - start) * 0.85)))
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            visible: root.shown
            anchors { bottom: true; left: true; right: true }
            implicitHeight: 220
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "quickshell-lyrics"
            mask: Region {}                 // never in the way of clicks
            color: "transparent"

            // frosted pill that hugs the lines, so they read on any wallpaper or window
            Rectangle {
                id: pill
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 40
                width: Math.min(parent.width - 80, Math.max(lineBox.width, nextLine.implicitWidth) + 64)
                height: col.height + 30
                radius: 22
                color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.62)
                border.width: 1
                border.color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.07)
                opacity: root.playing ? 1 : 0.55
                Behavior on opacity { NumberAnimation { duration: 300 } }
                Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                clip: true

                Column {
                    id: col
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4
                    transform: Translate { id: lift; y: 0 }

                    // the line being sung: dim base, accent sweep on top
                    Item {
                        id: lineBox
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Math.min(win.width - 200, base.implicitWidth)
                        height: base.implicitHeight

                        Text {
                            id: base
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: root.cur !== "" ? root.cur : (root.idx >= 0 ? "♪" : "")
                            color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.42)
                            font.family: Theme.Fonts.family
                            font.pixelSize: 28
                            font.weight: Font.Black
                            wrapMode: Text.WordWrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }
                        // the sung part, revealed left to right (row by row when it wraps)
                        Item {
                            id: sweep
                            anchors.fill: base
                            visible: false
                            Text {
                                width: base.width
                                horizontalAlignment: Text.AlignHCenter
                                text: base.text
                                color: Theme.Shizuku.peach
                                font: base.font
                                wrapMode: Text.WordWrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                            }
                        }
                        Item {
                            id: sweepMask
                            anchors.fill: base
                            visible: false
                            layer.enabled: true
                            readonly property int rows: Math.max(1, base.lineCount)
                            readonly property real rowH: base.height / rows
                            Repeater {
                                model: sweepMask.rows
                                Rectangle {
                                    required property int index
                                    readonly property real f: Math.max(0, Math.min(1, root.fill * sweepMask.rows - index))
                                    y: index * sweepMask.rowH; height: sweepMask.rowH
                                    width: base.width * f
                                    color: "black"
                                }
                            }
                        }
                        MultiEffect {
                            anchors.fill: base
                            source: sweep
                            maskEnabled: true
                            maskSource: sweepMask
                            maskThresholdMin: 0.5
                            maskSpreadAtMin: 1.0
                        }
                    }

                    Text {
                        id: nextLine
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: text !== ""
                        width: Math.min(win.width - 220, implicitWidth)
                        horizontalAlignment: Text.AlignHCenter
                        text: root.next
                        color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.5)
                        font.family: Theme.Fonts.family
                        font.pixelSize: 16
                        font.weight: Font.Bold
                        elide: Text.ElideRight
                    }
                }
            }

            // a new line rises in
            Connections {
                target: root
                function onIdxChanged() { rise.restart() }
            }
            NumberAnimation { id: rise; target: lift; property: "y"; from: 12; to: 0; duration: 280; easing.type: Easing.OutCubic }
        }
    }
}
