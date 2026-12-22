pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "." as Theme

// Synced lyrics for the current song, shared by the Media tab and the wallpaper.
// They come from bin/lyrics --json: a .lrc beside local music, else lrclib.net.
// Nothing is fetched until a view that shows them is up (`tab` / `desks`).
Singleton {
    id: root
    property bool tab: false        // the Media tab is open
    property bool stage: false      // the full-screen view is up
    property int desks: 0           // screens showing the empty desktop
    readonly property bool wanted: tab || stage || (desks > 0 && Theme.Media.playing)

    readonly property var player: Theme.Media.player
    property var lines: []          // [[seconds, text], ...]
    property string key: ""         // which song `lines` belong to
    property bool loading: false
    property int idx: -1
    readonly property string songKey: player && player.trackTitle
        ? [player.trackArtist, player.trackTitle, Math.round(Theme.Media.length)].join("\n") : ""
    onSongKeyChanged: { lines = []; idx = -1; settle.restart() }
    onWantedChanged: if (wanted) settle.restart()

    readonly property bool have: lines.length > 0 && key === songKey
    readonly property string current: !have ? "" : idx < 0 ? "♪" : (lines[idx]?.[1] || "♪")
    readonly property string next: {
        if (!have) return ""
        for (let j = idx + 1; j < lines.length; j++) if (lines[j][1] !== "") return lines[j][1]
        return ""
    }

    // title, artist and length arrive one after the other: ask once they agree
    Timer { id: settle; interval: 150; onTriggered: root.fetch() }
    function fetch() {
        if (!wanted || songKey === "" || songKey === key || fetcher.running) return
        fetcher.want = songKey
        fetcher.command = [Quickshell.shellDir + "/../bin/lyrics", "--json",
            player.trackArtist || "", player.trackTitle || "", player.trackAlbum || "",
            String(Math.round(Theme.Media.length)), String(player.metadata?.["xesam:url"] ?? "")]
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
                root.idx = -1
            }
        }
        onExited: {
            root.loading = false
            if (fetcher.want !== root.songKey) settle.restart()   // the song changed meanwhile
        }
    }
    // follow the song (MPRIS position is estimated on read)
    Timer {
        interval: 120; repeat: true; triggeredOnStart: true
        running: root.have && root.wanted
        onTriggered: {
            const pos = (root.player?.position ?? 0) + 0.15
            const L = root.lines
            let i = -1
            for (let k = 0; k < L.length && L[k][0] <= pos; k++) i = k
            root.idx = i
        }
    }
}
