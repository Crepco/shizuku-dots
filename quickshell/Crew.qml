pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "." as Theme

// The tiny dancers: who there is (assets/dancers/crew.json, see scripts/dancer.py)
// and the one tick they all move to. With music that is the shared 24 fps
// spectrum tick, so a frame with ten dancers is still one redraw; without it
// they sway at half speed. Nobody on screen, battery saver or a locked screen:
// no tick at all.
Singleton {
    id: root
    readonly property bool on: Theme.Prefs.get("shell", "dancers", true)
    property var all: []
    property int watching: 0          // dancers on screen
    property int tick: 0
    readonly property bool beat: Theme.Beat.wanted && Theme.Beat.bars.length > 0

    function find(name) { return all.find(c => c.name === name) ?? null }

    // a different line-up each time the shell starts
    readonly property var cast: {
        const a = all.slice()
        let s = seed
        for (let i = a.length - 1; i > 0; i--) {
            s = (s * 1103515245 + 12345) % 2147483648
            const j = Math.floor(s / 2147483648 * (i + 1)), t = a[i]
            a[i] = a[j]; a[j] = t
        }
        return a.map(c => c.name)
    }
    property int seed: Math.floor(Math.random() * 1000000)
    // whole dancers only (some pictures end at the waist)
    readonly property var walkers: cast.filter(n => !find(n)?.cut)
    function walker(i) { return walkers.length ? walkers[i % walkers.length] : "" }
    function after(name) { const i = all.findIndex(c => c.name === name); return all.length ? all[(i + 1) % all.length].name : "" }

    FileView {
        path: Quickshell.shellDir + "/assets/dancers/crew.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { root.all = JSON.parse(text()) } catch (e) { console.warn("crew.json:", e) } }
    }

    Connections {
        target: Theme.Beat
        enabled: root.watching > 0 && root.beat
        function onBarsChanged() { root.tick++ }
    }
    Timer {
        running: root.watching > 0 && !root.beat && !Theme.Prefs.saver && !Theme.Shizuku.locked
        repeat: true
        interval: Theme.Media.playing ? 41 : 83
        onTriggered: root.tick++
    }
}
