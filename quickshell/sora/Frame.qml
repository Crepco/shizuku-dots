import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../" as Theme
import "outline.js" as Outline

// One window per screen: the frame, its bar, and the panels that push its inner
// edge inwards. What is open comes from Theme.Controls, the same names the other
// rice answers to, so every shortcut works in both.
//   top     dashboard            (or rest the pointer on the top edge)
//   bottom  launcher
//   right   power, volume and brightness; the side sheet widens the whole edge
//   corner  notifications
//   left    whatever the pointer rests on in the bar
Scope {
    id: root
    required property var modelData

    readonly property int barW: 48
    readonly property int rim: 8
    readonly property int curve: 24

    // room for the frame, one strip per side
    component Reserve: PanelWindow {
        property int room: root.rim
        screen: root.modelData
        visible: !Theme.Controls.focus
        color: "transparent"
        implicitWidth: 1; implicitHeight: 1
        exclusiveZone: room
        WlrLayershell.namespace: "quickshell-sora"
        WlrLayershell.layer: WlrLayer.Bottom
        mask: Region {}
    }
    Reserve { anchors { left: true; top: true; bottom: true } room: root.barW }
    Reserve { anchors { right: true; top: true; bottom: true } }
    Reserve { anchors { top: true; left: true; right: true } }
    Reserve { anchors { bottom: true; left: true; right: true } }

    PanelWindow {
        id: win
        screen: root.modelData
        visible: !Theme.Controls.focus
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "quickshell-sora"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: launching || powering ? WlrKeyboardFocus.Exclusive
            : anyOpen || pop !== "" ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        // ── what is open ──
        readonly property bool here: Theme.Controls.screen === "" || Theme.Controls.screen === root.modelData.name
        readonly property string which: here ? Theme.Controls.open : ""
        readonly property bool sheetTab: which === "clock" && Theme.Controls.dashTab === 4
        readonly property bool dashing: (which === "clock" && !sheetTab) || peek
        readonly property bool siding: which === "inbox" || (sheetTab && Theme.Controls.page === "main")
        readonly property bool launching: which === "launcher"
        readonly property bool powering: which === "power"
        readonly property string pinned: sheetTab && Theme.Controls.page !== "main" ? Theme.Controls.page : ""
        readonly property bool anyOpen: which !== ""
        readonly property bool focused: Hyprland.focusedMonitor?.name === root.modelData.name

        // rest the pointer on an icon: its panel follows; leave both and it goes
        property string pop: ""
        property real popAt: 0
        property string _next: ""
        property real _nextAt: 0
        function hover(name, at, over) {
            // the next icon can report in before the last one reports out
            if (!over) { if (name === _next) { _next = ""; popOut.restart(); popIn.stop() } return }
            _next = name; _nextAt = at
            popOut.stop()
            if (anyOpen) return
            if (pop !== "") { pop = name; popAt = at } else popIn.restart()
        }
        Timer { id: popIn; interval: 160; onTriggered: { win.pop = win._next; win.popAt = win._nextAt } }
        Timer { id: popOut; interval: 280; onTriggered: if (!popHover.hovered) win.pop = "" }
        onAnyOpenChanged: {
            if (anyOpen) { pop = ""; peek = false; popIn.stop(); peekIn.stop() }
            if (anyOpen && !launching && !powering) Qt.callLater(() => catcher.forceActiveFocus())
        }

        // the same for the dashboard, from the top edge
        property bool peek: false
        Timer { id: peekIn; interval: 200; onTriggered: if (!win.anyOpen && ledge.containsMouse) { if (Theme.Controls.dashTab === 4) Theme.Controls.dashTab = 0; win.peek = true } }
        Timer { id: peekOut; interval: 320; onTriggered: if (!dashHover.hovered && !ledge.containsMouse) win.peek = false }

        // ── geometry ──
        // login entrance (modes/Entrance.qml): the frame closes in from outside the screen
        readonly property real enter: Theme.Shizuku.outCubic(Theme.Shizuku.stage(0.30, 0.45))
        readonly property var box: ({
            x0: root.barW * enter - 4 * (1 - enter), y0: root.rim * enter - 4 * (1 - enter),
            x1: width - (root.rim + sheet) * enter + 4 * (1 - enter), y1: height - root.rim * enter + 4 * (1 - enter)
        })
        property real sheet: siding ? 384 : 0
        Behavior on sheet { Glide { duration: win.siding ? 380 : 230; easing.bezierCurve: win.siding ? [0.30, 1.08, 0.30, 1, 1, 1] : [0.4, 0, 0.6, 1, 1, 1] } }
        readonly property string inner: width > 0 ? Outline.hole(box, {
            top: [dash.bay, toasts.bay].filter(b => b.d > 0),
            right: [power.bay, levels.bay], bottom: [launch.bay], left: [side.bay] }, root.curve) : ""

        mask: Region {
            item: win.anyOpen ? catcher : null
            Region { item: bar }
            Region { item: ledge }
            Region { item: grip }
            Region { item: dash.out ? dash : null }
            Region { item: toasts.out ? toasts : null }
            Region { item: side.out ? side : null }
            Region { item: levels.out ? levels : null }
        }

        // the power column takes the room's light down with it
        Rectangle {
            anchors.fill: parent
            color: "black"
            opacity: win.powering ? 0.42 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 240 } }
        }
        Item {
            id: catcher
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: Theme.Controls.close()
            MouseArea { anchors.fill: parent; enabled: win.anyOpen; onClicked: Theme.Controls.close() }
        }

        // ── music on an empty desktop: the bottom edge dances ──
        Item {
            id: dance
            readonly property var ws: Hyprland.monitorFor(root.modelData)?.activeWorkspace ?? null
            readonly property bool on: Theme.Beat.wanted && Theme.Media.playing && !win.anyOpen && (ws?.toplevels?.values.length ?? 0) === 0
                                       && Theme.Prefs.get("shell", "desk", true)
            x: win.box.x0 + 40; width: win.box.x1 - win.box.x0 - 80
            y: win.box.y1 - height; height: 120
            opacity: on ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 400 } }
            readonly property int n: 30
            readonly property real step: width / (n * 2)
            Repeater {
                model: dance.visible ? dance.n * 2 : 0
                Rectangle {
                    required property int index
                    readonly property int band: index < dance.n ? dance.n - 1 - index : index - dance.n
                    x: index * dance.step + dance.step * 0.24
                    width: dance.step * 0.52; height: Theme.Beat.at(band) * 96 + 8
                    anchors.bottom: parent.bottom; anchors.bottomMargin: -8
                    radius: width / 2
                    color: Theme.Shizuku.bg
                }
            }
        }

        // ── the frame ──
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            component Edge: ShapePath { fillColor: "transparent"; PathSvg { path: win.inner } }
            Edge { strokeWidth: 15; strokeColor: Qt.rgba(0, 0, 0, 0.05) }
            Edge { strokeWidth: 9; strokeColor: Qt.rgba(0, 0, 0, 0.07) }
            Edge { strokeWidth: 4; strokeColor: Qt.rgba(0, 0, 0, 0.10) }
            ShapePath {
                fillColor: Theme.Shizuku.bg
                fillRule: ShapePath.OddEvenFill
                strokeWidth: 1
                strokeColor: Theme.Shizuku.alpha(Theme.Shizuku.border, 0.9)
                PathSvg { path: "M-2 -2H" + (win.width + 2) + "V" + (win.height + 2) + "H-2Z" + win.inner }
            }
        }

        SideBar {
            id: bar
            x: -root.barW * (1 - win.enter)
            width: root.barW; height: parent.height
            screen: root.modelData
            onHover: (name, at, over) => win.hover(name, at, over)
        }

        // the top edge is a ledge: rest on it and the dashboard looks in
        MouseArea {
            id: ledge
            x: win.width * 0.3; width: win.width * 0.4; height: root.rim
            hoverEnabled: true
            onContainsMouseChanged: containsMouse ? peekIn.restart() : peekOut.restart()
            onClicked: Theme.Controls.toggle("dashboard")
        }
        // the right edge: scroll the upper half for volume, the lower for brightness; click for the side sheet
        MouseArea {
            id: grip
            x: win.width - root.rim; width: root.rim; height: win.height
            Theme.WheelSteps { id: fine; unit: 24 }
            onWheel: e => {
                const n = fine.take(e)
                if (!n) return
                if (e.y < height / 2) {
                    const a = Theme.OsdState.sink?.audio
                    if (a) a.volume = Math.max(0, Math.min(1, a.volume + n * 0.01))
                    Theme.OsdState.show("volume")
                } else { Theme.Brightness.setPercent(Theme.Brightness.percent + n); Theme.OsdState.show("brightness") }
            }
            onClicked: Theme.Controls.toggle("inbox")
        }

        // ── the side sheet: the right edge, widened ──
        Item {
            x: win.box.x1; width: win.sheet; height: parent.height
            clip: true
            visible: win.sheet > 0.5
            MouseArea { anchors.fill: parent }
            Loader {
                active: win.siding || win.sheet > 0.5
                width: 384 + root.rim; height: parent.height
                sourceComponent: Component { Sheet {} }
                opacity: Math.max(0, Math.min(1, win.sheet / 384 * 1.7 - 0.6))
            }
        }

        Drawer {
            id: dash
            edge: "top"; box: win.box
            mid: (win.box.x0 + win.box.x1) / 2
            open: win.dashing
            content: Component { Dash {} }
            HoverHandler { id: dashHover; onHoveredChanged: if (!hovered) peekOut.restart() }
        }
        Drawer {
            id: launch
            edge: "bottom"; box: win.box
            mid: (win.box.x0 + win.box.x1) / 2
            open: win.launching
            content: Component { Launch {} }
        }
        Drawer {
            id: power
            edge: "right"; box: win.box
            mid: win.height / 2
            open: win.powering
            content: Component { Session {} }
        }
        Drawer {
            id: levels
            edge: "right"; box: win.box
            mid: win.height / 2
            open: Theme.OsdState.active && win.focused && !win.powering
            content: Component { Levels {} }
        }
        Drawer {
            id: toasts
            edge: "top"; box: win.box
            mid: win.width                       // pushed into the corner
            open: count > 0 && !Theme.Controls.dnd && !win.siding
            readonly property int count: Theme.Notifs.live.values.length
            content: Component { Toasts {} }
            dress: false
        }
        Drawer {
            id: side
            edge: "left"; box: win.box
            readonly property string name: win.pinned || (win.anyOpen ? "" : win.pop)
            property string last: ""
            onNameChanged: if (name) last = name
            mid: win.pinned ? bar.placeOf(win.pinned) : win.popAt
            Behavior on mid { enabled: side.deep > 12 && side.open; Glide {} }
            open: name !== ""
            content: Component { Popouts { name: side.last } }
            HoverHandler { id: popHover; onHoveredChanged: hovered ? popOut.stop() : popOut.restart() }
        }
    }
}
