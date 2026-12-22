import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../" as Theme
import "../sora"

// The desk of one screen. `o` runs from 0 (folded, a strip of icons) to 1 (open);
// the icons, the record and the search box all travel between their two places on
// it, so folding is one movement and not two pictures.
//
// From the top: time, search, open windows. From the bottom: status, music, and
// above those either today's list or the page that was asked for. Messages land on
// top of that, in the space the window list leaves.
Scope {
    id: root
    required property var modelData
    required property var hub            // Tsukue.qml, for the shortcuts
    readonly property int wide: 324
    readonly property int slim: 48

    // the room windows leave for it: its own surface, so a fullscreen app never moves them
    PanelWindow {
        screen: root.modelData
        anchors { right: true; top: true; bottom: true }
        implicitWidth: 1
        exclusiveZone: win.thin ? root.slim : root.wide
        color: "transparent"
        WlrLayershell.namespace: "quickshell-desk"
        WlrLayershell.layer: WlrLayer.Bottom
        mask: Region {}
    }

    // while the column has the keyboard, a click anywhere else gives it back
    PanelWindow {
        screen: root.modelData
        visible: win.keys
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.namespace: "quickshell-desk"
        WlrLayershell.layer: win.WlrLayershell.layer
        mask: Region { width: root.modelData.width - root.wide; height: root.modelData.height }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: { win.typing = false; if (win.finding || win.page === "power") Theme.Controls.close() } }
    }

    PanelWindow {
        id: win
        screen: root.modelData
        anchors { right: true; top: true; bottom: true }
        implicitWidth: root.wide + 60            // the shadow it throws when it lies over windows, and messages beside the strip
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        // the compositor hides what was already there when an app goes fullscreen; what
        // is mapped afresh comes up on top, so it goes away and comes back when called
        visible: !covered || up || calling
        WlrLayershell.namespace: "quickshell-desk"
        WlrLayershell.layer: covered ? WlrLayer.Overlay : WlrLayer.Top
        readonly property bool keys: finding || page === "power" || typing
        WlrLayershell.keyboardFocus: keys ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        readonly property int wide_: root.wide
        property var engine: null               // the search, while it is up (Finder.qml)

        // ── what is open ──
        readonly property bool here: Theme.Controls.screen === "" || Theme.Controls.screen === root.modelData.name
        readonly property bool focused: Hyprland.focusedMonitor?.name === root.modelData.name
        readonly property string which: here ? Theme.Controls.open : ""
        readonly property bool finding: which === "launcher"
        readonly property string page: {
            if (which === "" || finding) return ""
            if (which !== "clock") return which
            const t = Theme.Controls.dashTab
            return t === 0 ? "month" : t === 1 ? "media" : t === 2 ? "sky" : t === 3 ? "machine" : Theme.Controls.page === "main" ? "adjust" : Theme.Controls.page
        }
        readonly property bool up: finding || page !== ""
        // displays need more room than a column has
        onPageChanged: if (page === "monitors") Qt.callLater(() => { Theme.Controls.close(); Quickshell.execDetached(["qs", "ipc", "call", "settings", "open", "displays"]) })

        readonly property var ws: Hyprland.monitorFor(root.modelData)?.activeWorkspace ?? null
        readonly property bool covered: ws?.hasFullscreen ?? false
        readonly property bool calling: focused && (Theme.Timers.ringing !== null || cards.urgent)

        // a line being typed: today's list or a reply. It gives the keyboard back when
        // done, when something else opens, or when you click into a window
        property bool typing: false
        onUpChanged: if (up) typing = false
        Connections { target: root.hub; function onAdding() { if (win.focused) { Theme.Controls.close(); win.typing = true; today.write() } } }
        // ── folded or open ──
        readonly property bool folded: Theme.Prefs.get("desk", "folded", true)
        readonly property bool thin: folded || Theme.Controls.focus
        property bool peek: false
        readonly property bool alone: covered && !up          // something urgent over a film: only its card
        readonly property bool out: !alone && (!thin || up || peek || typing)
        property real o: out ? 1 : 0
        Behavior on o { NumberAnimation { duration: win.out ? 300 : 240; easing.type: Easing.BezierSpline; easing.bezierCurve: win.out ? [0.22, 1, 0.36, 1, 1, 1] : [0.3, 0, 0.15, 1, 1, 1] } }
        function mix(a, b) { return a + (b - a) * o }
        // rest on the strip and it opens over the windows; leave and it folds again.
        // On a status icon it opens with the page of that icon, which has moved by then
        Timer { id: peekIn; interval: 110; onTriggered: if (over.hovered) { win.peek = true; win.held = foot.under; if (foot.under && !win.up) foot.go(foot.under) } }
        // the column opens under a resting pointer. Until that moves off the strip, a click
        // is still for the icon it was aimed at, not for what has come to lie there
        property bool still: false
        property string held: ""
        onStillChanged: if (!still) held = ""
        Timer { id: peekOut; interval: 340; onTriggered: if (!over.hovered && !win.typing) { win.peek = false; if (win.thin && win.page !== "" && win.page !== "power") Theme.Controls.close() } }
        onThinChanged: { peek = false; typing = false }

        mask: Region { item: win.alone ? null : col; Region { item: cards.count > 0 ? cards : null } }

        // ── where things are ──
        readonly property real h: height
        readonly property bool song: Theme.Media.player !== null && Theme.Media.title !== "No media"
        property real songH: song ? 122 : 0
        Behavior on songH { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        readonly property real footY: h - 58
        readonly property real songY: footY - songH
        readonly property real lowY: songY - 14 - lowH
        readonly property real room: songY - 14 - top_                      // from under the search box to the music
        readonly property real top_: 138
        property real lowH: page !== "" ? Math.min(pages.want, room - Math.min(tabs.want, 4 * 42) - 14) : today.implicitHeight
        Behavior on lowH { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        readonly property real cardsY: lowY - (cards.count > 0 ? cards.height + 14 : 0)
        readonly property real enter: Theme.Shizuku.outCubic(Theme.Shizuku.stage(0.30, 0.45))      // login: it slides in

        // the shadow, only while it lies over something
        Rectangle {
            anchors { right: col.left; top: parent.top; bottom: parent.bottom }
            width: 46
            visible: (win.thin || win.covered) && !win.alone && win.o > 0.02
            opacity: win.o
            gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "transparent" } GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.26) } }
        }

        Item {
            id: col
            anchors { right: parent.right; rightMargin: -(1 - win.enter) * root.wide }
            width: win.mix(root.slim, root.wide)
            height: parent.height
            visible: !win.alone
            clip: true

            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop { position: 0; color: Theme.Shizuku.alpha(Theme.Shizuku.surfaceAlt, Theme.Shizuku.light ? 0.80 : 0.78) }
                    GradientStop { position: 1; color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.88) }
                }
            }
            Rectangle { width: 1; height: parent.height; color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.08) }

            HoverHandler { id: over; onHoveredChanged: hovered ? (peekOut.stop(), win.thin && !win.out ? (win.still = true, peekIn.restart()) : null) : (win.still = false, peekIn.stop(), peekOut.restart()) }
            MouseArea { anchors.fill: parent; onClicked: { win.typing = false; if (win.finding) Theme.Controls.close() } }

            Head { id: head; desk: win; y: 14; width: parent.width }
            Find { id: find; desk: win; y: 82 }

            Tabs {
                id: tabs
                desk: win
                y: win.top_; width: parent.width
                height: Math.max(0, (win.o > 0.5 ? win.cardsY - 14 : win.h - 300) - y)
                opacity: win.finding ? 0 : 1
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: 120 } }
            }
            Loader {
                id: finder
                active: win.finding || opacity > 0.01
                y: win.top_; width: root.wide
                height: Math.max(0, win.cardsY - 14 - y)
                opacity: win.finding ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 120 } }
                sourceComponent: Component { Finder { field: find.box; desk: win } }
            }

            // ── today, or the page that was asked for ──
            Item {
                id: low
                x: 0; y: win.lowY
                width: root.wide; height: win.lowH
                clip: true
                opacity: Math.max(0, win.o * 2 - 1)
                visible: opacity > 0
                TodayList { id: today; desk: win; width: parent.width; opacity: win.page === "" ? 1 : 0; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: 140 } } }
                Pages { id: pages; desk: win; name: win.page; width: parent.width; height: parent.height }
            }

            Song { id: music; desk: win; width: root.wide; height: 122; y: win.songY; visible: win.songH > 1 }
            Foot { id: foot; desk: win; width: root.wide; height: parent.height }

            Item { width: parent.width - root.slim; height: parent.height; HoverHandler { onHoveredChanged: if (hovered) win.still = false } }
            MouseArea {
                anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
                width: root.slim
                visible: win.still && win.out
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                cursorShape: Qt.PointingHandCursor
                onClicked: e => {
                    if (win.held) return                                    // its page is up already
                    if (e.y < 76) Theme.Controls.toggle("dashboard")
                    else if (e.y < 128) Theme.Controls.show("launcher")
                    else if (Math.abs(e.y - (win.h - 236)) < 24 && win.song) Theme.Media.player.togglePlaying()
                    else tabs.press(e.y - tabs.y, e.button === Qt.MiddleButton)
                }
                onWheel: e => { if (win.held === "adjust") foot.turn(e); else e.accepted = false }
            }
        }

        // ── messages: in the column, or beside the strip when it is folded ──
        Cards {
            id: cards
            desk: win
            x: win.mix(win.width - (win.alone ? 6 : root.slim) - 10 - width, win.width - root.wide + 16) + (1 - win.enter) * root.wide
            y: win.mix(win.h - 16 - height, win.cardsY)
            width: 292
        }
    }
}
