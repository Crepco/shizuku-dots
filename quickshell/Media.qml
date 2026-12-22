pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import "." as Theme

// Active MPRIS player shared by the dashboard. Prefers the one you picked,
// then whatever is playing, then one with a song loaded, then any controllable player.
Singleton {
    id: root
    property string chosenId: ""
    readonly property var players: Mpris.players.values
    readonly property var player: players.find(p => p.identity === chosenId)
        ?? players.find(p => p.isPlaying)
        ?? players.find(p => p.canControl && p.trackTitle)   // a paused song beats an idle browser tab
        ?? players.find(p => p.canControl)
        ?? players[0] ?? null

    readonly property bool playing: player?.isPlaying ?? false
    readonly property string title: player?.trackTitle || "No media"
    readonly property string artist: player?.trackArtist || ""
    readonly property string album: player?.trackAlbum || ""
    readonly property string art: player?.trackArtUrl || ""
    readonly property real length: player?.length ?? 0
    readonly property real position: player?.position ?? 0
    readonly property real progress: length > 0 ? Math.min(1, position / length) : 0

    // ── the song's own colour, taken from its album art ──
    // Softened to the theme's range: never neon, always readable on the background.
    // Black-and-white covers, missing art or the setting turned off fall back to the accent.
    readonly property bool tinted: Theme.Prefs.get("shell", "songColour", true)
    property color accent: {
        if (!tinted || art === "" || artFile === "") return Theme.Shizuku.peach
        let best = null, score = 0
        for (const c of quant.colors) {
            const s = c.hslSaturation * (1 - Math.abs(2 * c.hslLightness - 1))    // how colourful it looks
            if (s > score) { score = s; best = c }
        }
        if (!best || score < 0.12) return Theme.Shizuku.peach
        return Qt.hsla(best.hslHue, Math.min(0.58, Math.max(0.34, best.hslSaturation)), Theme.Shizuku.light ? 0.42 : 0.74, 1)
    }
    Behavior on accent { ColorAnimation { duration: 500; easing.type: Easing.InOutQuad } }

    // the quantizer reads files, so web covers get a local copy (only the newest is kept)
    property string artFile: ""
    onArtChanged: fetchArt()
    Component.onCompleted: fetchArt()
    function fetchArt() {
        if (!tinted) return
        if (art.startsWith("file://")) { artFile = art; return }
        if (!/^https?:/.test(art)) { artFile = ""; return }
        if (artProc.running) return
        artProc.want = art
        artProc.command = ["sh", "-c", 'd="${XDG_CACHE_HOME:-$HOME/.cache}/shizuku/art"; f="$d/$1"; mkdir -p "$d"; '
            + '[ -s "$f" ] || { curl -sfL --max-time 10 -o "$d/.part" -- "$2" && mv "$d/.part" "$f"; } || exit 1; '
            + 'find "$d" -type f ! -name "$1" -delete; echo "$f"', "sh", Qt.md5(art), art]
        artProc.running = true
    }
    onTintedChanged: fetchArt()
    Process {
        id: artProc
        property string want: ""
        stdout: StdioCollector { onStreamFinished: root.artFile = text.trim() ? "file://" + text.trim() : "" }
        onExited: if (want !== root.art) root.fetchArt()      // the song changed meanwhile
    }
    ColorQuantizer { id: quant; source: root.artFile; depth: 3; rescaleSize: 64 }

    // MPRIS doesn't push position updates — poke it while playing
    Timer {
        interval: 1000; repeat: true
        running: root.playing
        onTriggered: if (root.player) root.player.positionChanged()
    }

    function fmt(s) {
        if (!isFinite(s) || s < 0) s = 0
        const m = Math.floor(s / 60), x = Math.floor(s % 60)
        return m + ":" + String(x).padStart(2, "0")
    }
}
