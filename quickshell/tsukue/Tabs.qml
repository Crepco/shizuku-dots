import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import "../" as Theme
import "../sora"

// Every open window by name, in the order of the workspaces. Press one to go there,
// the cross or the middle button closes it, and dragging one onto another moves it
// to that workspace. Rest on one and it shows itself in the space underneath.
Item {
    id: root
    required property var desk
    readonly property int step: 42
    readonly property real want: keys.length * step

    // ── the windows of this screen ──
    readonly property var active: Hyprland.activeToplevel
    readonly property int here: desk.ws?.id ?? 0
    property var last: null              // still lit while the column has the keyboard
    onActiveChanged: if (active) last = active
    readonly property var lit: last ?? windows.find(t => t.wayland?.activated) ?? null      // nothing is reported right after a start
    readonly property var windows: Hyprland.toplevels.values.filter(t => t.workspace && (t.title || t.wayland?.appId) && (!t.monitor || t.monitor.name === desk.screen?.name))
    readonly property var byId: { const m = {}; for (const t of windows) m[t.address] = t; return m }
    readonly property var born: ({})     // in the order they came, so a new window is the last of its workspace
    readonly property var keys: {
        for (const t of windows) if (!born[t.address]) born[t.address] = Object.keys(born).length + 1
        const l = windows.slice().sort((a, b) => (a.workspace.id > 0 ? a.workspace.id : 1000) - (b.workspace.id > 0 ? b.workspace.id : 1000) || born[a.address] - born[b.address]).map(t => t.address)
        // an empty workspace has a line too, so you always see where you are
        if (here > 0 && !windows.some(t => t.workspace.id === here)) {
            const at = l.findIndex(k => { const w = windows.find(t => t.address === k)?.workspace.id ?? 0; return w > here || w < 0 })
            l.splice(at < 0 ? l.length : at, 0, "bare")
        }
        return l
    }
    ScriptModel { id: rows; values: root.keys }

    // "Beat.qml - linux-rice - Visual Studio Code" → Beat.qml, linux-rice
    function words(t) {
        if (!t) return { name: "Nothing open here", sub: "", n: 0 }
        const cls = t.wayland?.appId ?? t.lastIpcObject?.class ?? "", e = DesktopEntries.heuristicLookup(cls), app = (e?.name || cls).replace(/\s*\(.*\)$/, "")
        const un = (t.title || "").match(/^\((\d+)\)\s*/)
        if (/spotify/i.test(cls) && Theme.Media.playing && /spotify/i.test(Theme.Media.player?.identity ?? "")) return { name: Theme.Media.title, sub: app, n: 0 }
        const same = s => { const a = s.toLowerCase(), b = app.toLowerCase(); return a === b || a.startsWith(b + " ") || b.startsWith(a + " ") || b.endsWith(" " + a) }
        const parts = (t.title || app).replace(/^\(\d+\)\s*/, "").split(/\s+[-–—|·]\s+/).map(s => s.trim()).filter(s => s)
        while (parts.length > 1 && same(parts[parts.length - 1])) parts.pop()
        const name = parts[0] || app
        return { name: name, sub: un ? un[1] + " unread" : parts[1] ?? (same(name) ? "" : app), n: un ? Number(un[1]) : 0 }
    }
    function go(t) { if (t) Hyprland.dispatch("hl.dsp.focus({ window = \"address:0x" + String(t.address).replace(/^0x/, "") + "\" })") }

    function press(y, shut) {       // a click meant for an icon of the strip
        const t = byId[keys[Math.floor((y + list.contentY) / step)]]
        if (y >= 0 && y < list.height && t) shut ? t.wayland?.close() : go(t)
    }

    // ── dragging ──
    property string held: ""             // the window being carried
    property int over: -1                // the row it is above; keys.length: a fresh workspace
    function drop() {
        const t = byId[held], k = keys[over], n = Math.max(0, ...windows.map(w => w.workspace.id)) + 1
        const to = over >= keys.length ? n : k === "bare" ? here : byId[k]?.workspace.id ?? 0
        if (t && to > 0 && to !== t.workspace.id)
            Hyprland.dispatch("hl.dsp.window.move({ window = \"address:0x" + String(t.address).replace(/^0x/, "") + "\", workspace = " + to + ", follow = false })")
        held = ""; over = -1
    }

    ListView {
        id: list
        width: parent.width; height: Math.min(parent.height, root.want)
        clip: root.want > parent.height
        boundsBehavior: Flickable.StopAtBounds
        interactive: root.want > parent.height && root.held === ""
        model: rows
        add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 200 } }
        remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: 120 } }
        displaced: Transition { NumberAnimation { property: "y"; duration: 220; easing.type: Easing.OutCubic } NumberAnimation { property: "opacity"; to: 1; duration: 120 } }
        move: Transition { NumberAnimation { property: "y"; duration: 220; easing.type: Easing.OutCubic } NumberAnimation { property: "opacity"; to: 1; duration: 120 } }
        currentIndex: root.keys.findIndex(k => k === "bare" || k === root.lit?.address)
        onCurrentIndexChanged: keep()
        onHeightChanged: keep()
        function keep() { if (currentIndex >= 0) positionViewAtIndex(currentIndex, ListView.Contain) }

        delegate: Item {
            id: row
            required property string modelData
            required property int index
            readonly property var t: root.byId[modelData] ?? null
            readonly property bool bare: modelData === "bare"
            readonly property var w: root.words(t)
            readonly property int ws: bare ? root.here : t?.workspace?.id ?? 0
            readonly property bool first: index === 0 || (root.byId[root.keys[index - 1]]?.workspace.id ?? root.here) !== ws
            readonly property bool on: bare || (t !== null && t === root.lit && ws === root.here)
            readonly property bool hot: ma.containsMouse && root.held === ""
            width: list.width; height: root.step
            z: root.held === modelData ? 5 : 0
            opacity: root.held === modelData ? 0.55 : 1

            Rectangle {
                x: root.desk.mix(4, 16); width: root.desk.mix(40, 292); height: 40
                radius: 10
                color: Theme.Shizuku.alpha(Theme.Shizuku.fg, row.on ? 0.095 : row.hot ? 0.05 : 0)
                Behavior on color { ColorAnimation { duration: 130 } }
            }
            // where a dragged window would land
            Rectangle { visible: root.held !== "" && root.over === row.index; x: 16; width: 292; height: 40; radius: 10; color: "transparent"; border.width: 1.5; border.color: Theme.Shizuku.peach }

            Say {
                x: 22; width: 18; height: 40
                horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                size: 13; font.features: ({ tnum: 1 })
                color: row.on ? Theme.Shizuku.peach : Theme.Shizuku.muted
                opacity: root.desk.o * root.desk.o
                visible: row.first
                text: row.ws > 0 ? row.ws : "\u2193"
            }
            Item {
                id: icon
                x: root.desk.mix(14, 47); y: 10
                width: 20; height: 20
                IconImage { anchors.fill: parent; visible: !row.bare; source: row.bare ? "" : Quickshell.iconPath(DesktopEntries.heuristicLookup(row.t?.wayland?.appId ?? row.t?.lastIpcObject?.class ?? "")?.icon ?? "", "application-x-executable") }
                Say { anchors.centerIn: parent; visible: row.bare; size: 14; color: Theme.Shizuku.peach; opacity: 1 - root.desk.o; text: row.ws }
                Rectangle {      // someone wants you
                    visible: row.w.n > 0 || (row.t?.urgent ?? false)
                    x: 14; y: -3; width: 9; height: 9; radius: 4.5
                    color: Theme.Shizuku.cream
                    opacity: 1 - root.desk.o * 0.999
                }
            }
            Row {
                x: row.bare ? 48 : 79; height: 40
                spacing: 7
                opacity: Math.max(0, root.desk.o * 2 - 1)
                readonly property real avail: 308 - x - (row.hot && !row.bare && !root.desk.still ? 38 : 12)
                Say {
                    id: name
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, parent.avail)
                    size: 14; textFormat: Text.PlainText
                    color: row.bare ? Theme.Shizuku.muted : row.on || row.hot ? Theme.Shizuku.fg : Theme.Shizuku.fgDim
                    text: row.w.name
                }
                Say {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(0, Math.min(implicitWidth, parent.avail - name.width - 7))
                    visible: width > 26
                    size: 14; font.weight: Font.Normal; textFormat: Text.PlainText
                    color: row.w.n ? Theme.Shizuku.cream : Theme.Shizuku.muted
                    text: row.w.sub
                }
            }
            MouseArea {
                id: ma
                anchors { fill: parent; bottomMargin: 2 }
                hoverEnabled: true
                enabled: !row.bare
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                property real from: 0
                onPressed: e => from = e.y
                onPositionChanged: e => {
                    if (!(pressedButtons & Qt.LeftButton)) return
                    if (root.held === "" && Math.abs(e.y - from) > 12 && root.desk.o > 0.9) root.held = row.modelData
                    if (root.held !== "") root.over = Math.max(0, Math.min(keys.length, Math.floor((mapToItem(list.contentItem, 0, e.y).y) / root.step)))
                }
                onReleased: e => { if (root.held !== "") root.drop(); else if (e.button === Qt.MiddleButton) row.t?.wayland?.close(); else if (containsMouse) root.go(row.t) }
                onContainsMouseChanged: root.look(containsMouse && row.ws !== root.here ? row.t : null)      // what is in front of you needs no picture
            }
            Tap {
                x: 276; y: 6; width: 28; height: 28; radius: 7
                visible: (row.hot || hot) && !row.bare && root.desk.o > 0.9 && !root.desk.still
                onTapped: row.t?.wayland?.close()
                Sym { anchors.centerIn: parent; size: 15; text: "\u{F0156}"; color: Theme.Shizuku.fgDim }
            }
        }
    }
    // the line for a workspace that is not there yet
    Rectangle {
        visible: root.held !== ""
        x: 16; y: list.height; width: 292; height: 40; radius: 10
        color: "transparent"; border.width: 1.5; border.color: root.over >= keys.length ? Theme.Shizuku.peach : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.12)
        Say { anchors.centerIn: parent; size: 14; color: root.over >= keys.length ? Theme.Shizuku.fg : Theme.Shizuku.muted; text: "New workspace" }
    }

    // ── a look at the window under the pointer ──
    property var seen: null
    property var _next: null
    function look(t) { _next = t; lookIn.interval = t ? (seen ? 90 : 420) : 160; lookIn.restart() }
    Timer { id: lookIn; onTriggered: root.seen = root._next }
    readonly property real spare: height - list.height
    ClippingRectangle {
        id: view
        readonly property real ar: shot.sourceSize.height > 0 ? shot.sourceSize.width / shot.sourceSize.height : 1.7
        readonly property real fit: Math.min(292, (root.spare - 16) * ar)
        readonly property bool on: root.seen !== null && root.held === "" && root.desk.o > 0.95 && root.spare > 130 && shot.hasContent
        x: 16; y: list.height + 10
        width: fit; height: fit / ar
        radius: 10
        color: Theme.Shizuku.bg
        opacity: on ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 140 } }
        ScreencopyView { id: shot; anchors.fill: parent; captureSource: root.seen?.wayland ?? null; live: true }
    }
}
