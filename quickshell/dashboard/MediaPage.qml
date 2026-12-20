import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Mpris
import "../" as Theme

// Media tab: round album art spinning inside the cava ring on the left; in the middle the player, two lines of
// synced lyrics, title · artist, a seek bar and the controls; on the right the
// little dancer (she dances while music plays). Lyrics come from the `lyrics`
// command (bin/lyrics --json: a .lrc beside local music, else lrclib.net).
Item {
    id: root
    implicitHeight: 284

    // ── cava (only runs while this tab exists) ──
    readonly property var bars: cava.bars
    Cava { id: cava }

    readonly property var player: Theme.Media.player
    readonly property bool playing: Theme.Media.playing

    // ── lyrics ──
    property bool showLyrics: true
    property var lines: []          // [[seconds, text], ...]
    property string lyricsKey: ""   // which song `lines` belong to
    property bool lyricsLoading: false
    property int idx: -1
    readonly property string songKey: player && player.trackTitle
        ? [player.trackArtist, player.trackTitle, Math.round(Theme.Media.length)].join("\n") : ""
    onSongKeyChanged: { lines = []; idx = -1; fetchLyrics() }
    Component.onCompleted: fetchLyrics()

    function fetchLyrics() {
        if (!player || !player.trackTitle || songKey === lyricsKey || fetcher.running) return
        fetcher.want = songKey
        fetcher.command = [Quickshell.shellDir + "/../bin/lyrics", "--json",
            player.trackArtist || "", player.trackTitle || "", player.trackAlbum || "",
            String(Math.round(Theme.Media.length)), String(player.metadata?.["xesam:url"] ?? "")]
        lyricsLoading = true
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
                root.lyricsKey = fetcher.want
                root.idx = -1
            }
        }
        onExited: {
            root.lyricsLoading = false
            if (fetcher.want !== root.songKey) Qt.callLater(root.fetchLyrics)   // the song changed meanwhile
        }
    }
    // follow the song (MPRIS position is estimated on read)
    Timer {
        interval: 120; repeat: true
        running: root.lines.length > 0 && root.lyricsKey === root.songKey && root.visible
        onTriggered: {
            const pos = root.player.position
            const L = root.lines
            let i = -1
            for (let k = 0; k < L.length && L[k][0] <= pos + 0.15; k++) i = k
            root.idx = i
        }
    }
    readonly property bool haveLyrics: lines.length > 0 && lyricsKey === songKey
    readonly property string curLine: !haveLyrics ? "" : idx < 0 ? "♪" : (lines[idx][1] || "♪")
    readonly property string nextLine: {
        if (!haveLyrics) return ""
        for (let j = idx + 1; j < lines.length; j++) if (lines[j][1] !== "") return lines[j][1]
        return ""
    }

    // the player's app icon (Spotify, Brave…)
    function appIcon(p) {
        // reading the app list makes this re-run once it has loaded (it's empty at startup)
        if (!p || DesktopEntries.applications.values.length === 0) return ""
        const e = DesktopEntries.heuristicLookup(p.desktopEntry || p.identity || "")
        return e ? Quickshell.iconPath(e.icon, true) : ""
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 0
        spacing: 20

        // ── round album art, spinning like a record inside the visualizer ──
        Item {
            id: viz
            Layout.preferredWidth: 280
            Layout.preferredHeight: 280
            Layout.alignment: Qt.AlignVCenter
            readonly property int n: root.bars.length
            readonly property real artR: 84

            // cava bars mirrored left/right so lows sit at the top and highs meet at the bottom
            Repeater {
                model: viz.n * 2
                Item {
                    required property int index
                    readonly property int bi: index < viz.n ? index : (viz.n * 2 - 1 - index)
                    readonly property real v: (root.bars[bi] ?? 0) / 100
                    x: viz.width / 2; y: viz.height / 2
                    rotation: (index + 0.5) * 360 / (viz.n * 2)
                    Rectangle {
                        x: -width / 2
                        y: -(viz.artR + 10) - height
                        width: 4
                        height: 4 + parent.v * 40
                        radius: 2
                        color: Qt.tint(Theme.Shizuku.peach, Theme.Shizuku.alpha(Theme.Shizuku.cream, parent.bi / Math.max(1, viz.n)))
                        opacity: 0.45 + parent.v * 0.55
                    }
                }
            }

            // progress ring just outside the art
            Ring {
                anchors.centerIn: parent
                width: viz.artR * 2 + 12; height: width
                thickness: 3
                value: Theme.Media.progress
                track: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.08)
            }

            ClippingRectangle {
                anchors.centerIn: parent
                width: viz.artR * 2; height: width; radius: width / 2
                color: Theme.Shizuku.surface
                Image {
                    anchors.fill: parent
                    source: Theme.Media.art
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    visible: status === Image.Ready
                }
                Text {
                    anchors.centerIn: parent
                    visible: Theme.Media.art === ""
                    text: "󰎈"
                    color: Theme.Shizuku.muted
                    font.family: Theme.Fonts.mono
                    font.pixelSize: 48
                }
                // spindle
                Rectangle {
                    anchors.centerIn: parent
                    width: 18; height: 18; radius: 9
                    color: Theme.Shizuku.bg
                    border.width: 2
                    border.color: Theme.Shizuku.alpha(Theme.Shizuku.cream, 0.5)
                }
                RotationAnimator on rotation {
                    from: 0; to: 360; duration: 14000
                    loops: Animation.Infinite
                    running: root.playing
                }
            }
        }

        // ── middle ──
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: 8
            Layout.bottomMargin: 6
            spacing: 0

            // the player
            RowLayout {
                spacing: 8
                visible: !!root.player
                Image {
                    Layout.preferredWidth: 16; Layout.preferredHeight: 16
                    source: root.appIcon(root.player)
                    sourceSize: Qt.size(32, 32)
                    visible: source != ""
                }
                Text {
                    text: root.player?.identity ?? ""
                    color: Theme.Shizuku.fgDim
                    font.family: Theme.Fonts.mono
                    font.pixelSize: Theme.Fonts.sizeSm - 1
                    font.weight: Font.Bold
                }
            }

            // lyrics: the line being sung, the next one under it
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Column {
                    anchors.centerIn: parent
                    width: parent.width
                    spacing: 6
                    Text {
                        id: cur
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: !root.showLyrics ? (Theme.Media.album || "")
                            : root.haveLyrics ? root.curLine
                            : root.lyricsLoading ? "looking for lyrics…"
                            : root.player?.trackTitle ? "no synced lyrics" : "nothing playing"
                        color: root.haveLyrics && root.showLyrics ? Theme.Shizuku.fg : Theme.Shizuku.muted
                        font.family: Theme.Fonts.mono
                        font.pixelSize: Theme.Fonts.sizeMd
                        font.weight: Font.Bold
                        elide: Text.ElideRight
                        // a new line rises in
                        onTextChanged: rise.restart()
                        transform: Translate { id: lift }
                        NumberAnimation { id: rise; target: lift; property: "y"; from: 8; to: 0; duration: 260; easing.type: Easing.OutCubic }
                    }
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        visible: root.showLyrics && root.haveLyrics
                        text: root.nextLine
                        color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.45)
                        font.family: Theme.Fonts.mono
                        font.pixelSize: Theme.Fonts.sizeSm
                        elide: Text.ElideRight
                    }
                }
            }

            // title · artist
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Text {
                    Layout.maximumWidth: 360
                    text: Theme.Media.title
                    color: Theme.Shizuku.fg
                    font.family: Theme.Fonts.mono
                    font.pixelSize: Theme.Fonts.sizeLg
                    font.weight: Font.Black
                    elide: Text.ElideRight
                }
                Text { text: "·"; color: Theme.Shizuku.muted; font.pixelSize: Theme.Fonts.sizeLg; visible: Theme.Media.artist !== "" }
                Text {
                    Layout.fillWidth: true
                    text: Theme.Media.artist
                    color: Theme.Shizuku.fgDim
                    font.family: Theme.Fonts.mono
                    font.pixelSize: Theme.Fonts.sizeMd
                    elide: Text.ElideRight
                }
            }

            // seek: time ─── time
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 6
                spacing: 12
                Text { text: Theme.Media.fmt(seek.frac * Theme.Media.length); color: Theme.Shizuku.muted; font.family: Theme.Fonts.mono; font.pixelSize: Theme.Fonts.sizeSm - 1 }
                Item {
                    id: seek
                    Layout.fillWidth: true
                    implicitHeight: 18
                    readonly property bool canSeek: (root.player?.canSeek ?? false) && Theme.Media.length > 0
                    property real dragFrac: -1
                    readonly property real frac: dragFrac >= 0 ? dragFrac : Theme.Media.progress
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width; height: 3; radius: 2
                        color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.1)
                        Rectangle { width: parent.width * seek.frac; height: parent.height; radius: 2; color: Theme.Shizuku.peach }
                    }
                    Rectangle {      // the playhead: a short upright bar
                        x: seek.frac * (seek.width - width)
                        anchors.verticalCenter: parent.verticalCenter
                        width: 4; height: 16; radius: 2
                        color: Theme.Shizuku.fg
                        visible: seek.canSeek
                    }
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -6
                        enabled: seek.canSeek
                        cursorShape: Qt.PointingHandCursor
                        function f(x) { return Math.min(1, Math.max(0, (x - 6) / seek.width)) }
                        onPressed: m => seek.dragFrac = f(m.x)
                        onPositionChanged: m => { if (pressed) seek.dragFrac = f(m.x) }
                        onReleased: { root.player.position = seek.dragFrac * Theme.Media.length; seek.dragFrac = -1 }
                    }
                }
                Text { text: Theme.Media.fmt(Theme.Media.length); color: Theme.Shizuku.muted; font.family: Theme.Fonts.mono; font.pixelSize: Theme.Fonts.sizeSm - 1 }
            }

            // controls
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 8
                spacing: 8
                Item { Layout.fillWidth: true }
                Btn { glyph: "\u{F036C}"; on: root.showLyrics; hint: "lyrics"; onTapped: root.showLyrics = !root.showLyrics }
                Btn {
                    glyph: "󰒝"
                    visible: root.player?.shuffleSupported ?? false
                    on: root.player?.shuffle ?? false
                    onTapped: root.player.shuffle = !root.player.shuffle
                }
                Btn { glyph: "󰒮"; onTapped: root.player?.previous() }
                Btn { glyph: root.playing ? "󰏤" : "󰐊"; big: true; onTapped: root.player?.togglePlaying() }
                Btn { glyph: "󰒭"; onTapped: root.player?.next() }
                Btn {
                    readonly property var ls: root.player?.loopState ?? MprisLoopState.None
                    glyph: ls === MprisLoopState.Track ? "󰑘" : "󰑖"
                    visible: root.player?.loopSupported ?? false
                    on: ls !== MprisLoopState.None
                    onTapped: root.player.loopState =
                        ls === MprisLoopState.None ? MprisLoopState.Playlist
                      : ls === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None
                }
                // the player's own volume
                RowLayout {
                    Layout.leftMargin: 8
                    spacing: 8
                    visible: root.player?.volumeSupported ?? false
                    Text {
                        text: (root.player?.volume ?? 0) <= 0.001 ? "󰝟" : (root.player?.volume ?? 0) < 0.5 ? "󰖀" : "󰕾"
                        color: Theme.Shizuku.fgDim
                        font.family: Theme.Fonts.mono
                        font.pixelSize: 16
                    }
                    Item {
                        id: vol
                        Layout.preferredWidth: 96
                        implicitHeight: 16
                        readonly property real v: Math.max(0, Math.min(1, root.player?.volume ?? 0))
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width; height: 3; radius: 2
                            color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.1)
                            Rectangle { width: parent.width * vol.v; height: parent.height; radius: 2; color: Theme.Shizuku.fgDim }
                        }
                        Rectangle {
                            x: vol.v * (vol.width - width)
                            anchors.verticalCenter: parent.verticalCenter
                            width: 12; height: 12; radius: 6
                            color: Theme.Shizuku.fg
                        }
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            cursorShape: Qt.PointingHandCursor
                            function set(x) { root.player.volume = Math.min(1, Math.max(0, (x - 6) / vol.width)) }
                            onPressed: m => set(m.x)
                            onPositionChanged: m => { if (pressed) set(m.x) }
                            onWheel: w => root.player.volume = Math.min(1, Math.max(0, vol.v + (w.angleDelta.y > 0 ? 0.05 : -0.05)))
                        }
                    }
                    Text {
                        text: Math.round(vol.v * 100) + "%"
                        color: Theme.Shizuku.fgDim
                        font.family: Theme.Fonts.mono
                        font.pixelSize: Theme.Fonts.sizeSm - 1
                        Layout.preferredWidth: 38
                    }
                }
            }
        }

        // ── right: switch player, and the dancer ──
        Item {
            Layout.preferredWidth: 132
            Layout.fillHeight: true

            // cycles through the open players when there's more than one
            Rectangle {
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.topMargin: 4
                width: 36; height: 36; radius: 18
                visible: !!root.player
                color: swMa.containsMouse ? Theme.Shizuku.surface : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.06)
                Image {
                    anchors.centerIn: parent
                    width: 18; height: 18
                    source: root.appIcon(root.player)
                    sourceSize: Qt.size(36, 36)
                }
                MouseArea {
                    id: swMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Theme.Media.players.length > 1 ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        const ps = Theme.Media.players
                        if (ps.length < 2) return
                        const i = ps.indexOf(root.player)
                        Theme.Media.chosenId = ps[(i + 1) % ps.length].identity
                    }
                }
            }

            // the dancer: dances while music plays, holds her pose when paused
            // (frames in one PNG sheet: 16 across, 40 ms each; assets/dancer.png)
            AnimatedSprite {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: 6
                width: 123 * 1.1; height: 96 * 1.1
                source: "../assets/dancer.png"
                frameWidth: 123
                frameHeight: 96
                frameCount: 298
                frameDuration: 40
                interpolate: false
                running: root.playing
                smooth: true
                opacity: root.playing ? 1 : 0.6
                Behavior on opacity { NumberAnimation { duration: 400 } }
            }
        }
    }

    component Btn: Rectangle {
        property string glyph: ""
        property bool big: false
        property bool on: false
        property string hint: ""
        signal tapped()
        implicitWidth: big ? 46 : 34; implicitHeight: implicitWidth
        radius: width / 2
        color: big ? Theme.Shizuku.fg
             : on ? Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.22)
             : bma.containsMouse ? Theme.Shizuku.surface : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.07)
        scale: bma.pressed ? 0.92 : 1
        Behavior on scale { NumberAnimation { duration: 110 } }
        Text {
            anchors.centerIn: parent
            text: parent.glyph
            color: parent.big ? Theme.Shizuku.bg : parent.on ? Theme.Shizuku.peach : Theme.Shizuku.fg
            font.family: Theme.Fonts.mono
            font.pixelSize: parent.big ? 22 : 16
        }
        MouseArea { id: bma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.tapped() }
    }
}
