// Window switcher: hold Alt and press Tab. Every window is a slanted slice with
// its live picture, last used first (the same cut as the power menu); the chosen
// one opens up. Let go of Alt to go there. A quick Alt+Tab swaps straight back to
// the previous window without drawing anything.
// Also `qs ipc call switcher next|prev|go|cancel`.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import "../" as Theme

Scope {
    id: root
    property bool open: false             // choosing
    property bool shown: false            // and drawn
    property var list: []
    property int sel: 0

    // last used first; kept here so opening needs no round trip
    property var order: []
    function note(t) { if (t) order = [t].concat(order.filter(x => x !== t)).slice(0, 60) }
    Connections {
        target: Hyprland
        function onActiveToplevelChanged() { if (!root.open) root.note(Hyprland.activeToplevel) }
    }
    function gather() {
        const rank = t => {
            const i = order.indexOf(t)
            return i >= 0 ? i : 100 + (t.lastIpcObject?.focusHistoryID ?? 99)
        }
        return Hyprland.toplevels.values.filter(t => t.wayland).sort((a, b) => rank(a) - rank(b))
    }

    function step(d) {
        if (!open) {
            list = gather()
            // from an empty workspace the last window is the one to go to
            const here = Hyprland.activeToplevel && list[0] === Hyprland.activeToplevel
                && list[0].workspace?.id === Hyprland.focusedWorkspace?.id
            sel = d < 0 ? Math.max(0, list.length - 1) : here && list.length > 1 ? 1 : 0
            open = true
            draw.restart()
            return
        }
        if (list.length) sel = (sel + d + list.length) % list.length
        shown = true
    }
    function go() {
        if (!open) return
        const t = list[sel]
        finish()
        if (t && Hyprland.toplevels.values.includes(t))
            Hyprland.dispatch("hl.dsp.focus({ window = \"address:0x" + String(t.address).replace(/^0x/, "") + "\" })")
    }
    function finish() { draw.stop(); open = false; shown = false }
    Timer { id: draw; interval: 110; onTriggered: root.shown = root.open }

    GlobalShortcut { name: "switchNext"; description: "Next window"; onPressed: root.step(1) }
    GlobalShortcut { name: "switchPrev"; description: "Previous window"; onPressed: root.step(-1) }
    GlobalShortcut { name: "switchGo"; description: "Go to the chosen window"; onPressed: root.go(); onReleased: root.go() }
    IpcHandler {
        target: "switcher"
        function next(): void { root.step(1) }
        function prev(): void { root.step(-1) }
        function go(): void { root.go() }
        function cancel(): void { root.finish() }
    }

    LazyLoader {
        active: root.shown
        PanelWindow {
            id: win
            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "quickshell-switcher"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            color: "transparent"

            // ── geometry: the open slice keeps its shape, the rest share what is left ──
            readonly property real slant: Theme.Shizuku.lean
            readonly property int n: root.list.length
            readonly property real sliceH: Math.min(340, height * 0.34)
            readonly property real wide: sliceH * 1.62
            readonly property real gap: 10
            readonly property real narrow: Math.max(44, Math.min(150, (width * 0.9 - wide - slant * sliceH) / Math.max(1, n - 1) - gap))
            readonly property real rowW: wide + Math.max(0, n - 1) * (narrow + gap)

            property real intro: 0
            NumberAnimation on intro { from: 0; to: 1; duration: 220; easing.type: Easing.OutCubic }

            Rectangle { anchors.fill: parent; color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.6 * win.intro) }
            MouseArea {
                anchors.fill: parent
                onClicked: root.finish()
                property real acc: 0
                onWheel: w => { acc += w.angleDelta.y; if (Math.abs(acc) >= 120) { root.step(acc > 0 ? -1 : 1); acc = 0 } }
            }
            Item {
                anchors.fill: parent
                focus: true
                Keys.onPressed: e => {
                    switch (e.key) {
                    case Qt.Key_Left: root.step(-1); break
                    case Qt.Key_Right: root.step(1); break
                    case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space: root.go(); break
                    case Qt.Key_Escape: root.finish(); break
                    default: return
                    }
                    e.accepted = true
                }
                // in case the compositor's own release shortcut is missing
                Keys.onReleased: e => { if (e.key === Qt.Key_Alt && !e.isAutoRepeat) root.go() }
            }

            Item {
                id: row
                width: win.rowW; height: win.sliceH
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -20
                Repeater {
                    model: root.list
                    Item {
                        id: slice
                        required property var modelData
                        required property int index
                        readonly property bool current: index === root.sel
                        readonly property string cls: modelData?.lastIpcObject?.class ?? modelData?.wayland?.appId ?? ""
                        readonly property real t: Math.max(0, Math.min(1, win.intro * 1.5 - Math.min(index, 6) * 0.08))
                        height: row.height
                        width: current ? win.wide : win.narrow
                        x: index * (win.narrow + win.gap) + (index > root.sel ? win.wide - win.narrow : 0)
                        y: (1 - t) * 34
                        opacity: t
                        Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                        Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

                        ClippingRectangle {
                            anchors.fill: parent
                            color: "transparent"
                            radius: !Theme.Rice.shizuku ? 16 : 0
                            transform: Matrix4x4 {
                                matrix: Qt.matrix4x4(1, -win.slant, 0, win.slant * slice.height / 2,
                                                     0, 1, 0, 0,  0, 0, 1, 0,  0, 0, 0, 1)
                            }
                            Rectangle { anchors.fill: parent; color: Theme.Shizuku.surface }
                            // the window covers the open slice; a narrow one shows its middle
                            Item {
                                x: (slice.width - width) / 2
                                width: win.wide + win.slant * slice.height
                                height: slice.height
                                clip: true
                                transform: Matrix4x4 {
                                    matrix: Qt.matrix4x4(1, win.slant, 0, -win.slant * slice.height / 2,
                                                         0, 1, 0, 0,  0, 0, 1, 0,  0, 0, 0, 1)
                                }
                                ScreencopyView {
                                    readonly property real r: sourceSize.width > 0 ? sourceSize.height / sourceSize.width : 0.56
                                    readonly property real cover: Math.max(parent.width, parent.height / r)
                                    width: cover; height: cover * r
                                    x: (parent.width - width) / 2
                                    captureSource: slice.modelData?.wayland ?? null
                                    live: slice.current
                                    paintCursor: false
                                }
                            }
                            Rectangle {
                                anchors.fill: parent
                                color: Theme.Shizuku.bg
                                opacity: slice.current ? 0 : 0.62
                                Behavior on opacity { NumberAnimation { duration: 180 } }
                            }
                            Rectangle {
                                anchors.fill: parent
                                antialiasing: true
                                radius: !Theme.Rice.shizuku ? 16 : 0
                                color: "transparent"
                                border.width: slice.current ? 2 : 1
                                border.color: slice.current ? Theme.Shizuku.peach : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.16)
                            }
                        }
                        IconImage {
                            anchors.centerIn: parent
                            implicitSize: Math.min(48, win.narrow * 0.62)
                            opacity: slice.current ? 0 : 1
                            visible: opacity > 0
                            Behavior on opacity { NumberAnimation { duration: 140 } }
                            source: Quickshell.iconPath(DesktopEntries.heuristicLookup(slice.cls)?.icon ?? "", "application-x-executable")
                        }
                        MouseArea {
                            anchors.fill: parent
                            containmentMask: QtObject {
                                function contains(p: point): bool {
                                    const x = p.x + win.slant * (p.y - slice.height / 2)
                                    return x >= 0 && x <= slice.width && p.y >= 0 && p.y <= slice.height
                                }
                            }
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            // only a moving mouse chooses, not one the slices opened under
                            property point last: Qt.point(-1, -1)
                            onPositionChanged: m => {
                                const p = mapToItem(null, m.x, m.y)
                                if (last.x >= 0 && Math.hypot(p.x - last.x, p.y - last.y) > 3) root.sel = slice.index
                                if (last.x < 0 || root.sel === slice.index) last = p
                            }
                            onExited: last = Qt.point(-1, -1)
                            onClicked: { root.sel = slice.index; root.go() }
                        }
                    }
                }
            }

            // ── what it is and where it lives ──
            Row {
                id: about
                readonly property var t: root.list[root.sel] ?? null
                readonly property string cls: t?.lastIpcObject?.class ?? t?.wayland?.appId ?? ""
                anchors { top: row.bottom; topMargin: 30; horizontalCenter: parent.horizontalCenter }
                visible: t !== null
                opacity: win.intro
                spacing: 14
                IconImage {
                    anchors.verticalCenter: parent.verticalCenter
                    implicitSize: 40
                    source: Quickshell.iconPath(DesktopEntries.heuristicLookup(about.cls)?.icon ?? "", "application-x-executable")
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1
                    Text {
                        text: DesktopEntries.heuristicLookup(about.cls)?.name || about.cls
                        color: Theme.Shizuku.fg
                        font.family: Theme.Fonts.family; font.pixelSize: 22; font.weight: Font.Black
                    }
                    Text {
                        width: Math.min(implicitWidth, 520)
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        text: about.t?.title ?? ""
                        color: Theme.Shizuku.fgDim
                        font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd
                    }
                }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    readonly property int ws: about.t?.workspace?.id ?? 0
                    width: Math.max(30, wsT.implicitWidth + 18); height: 30; radius: 9
                    color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.10)
                    Text {
                        id: wsT
                        anchors.centerIn: parent
                        text: parent.ws < 0 ? "scratchpad" : parent.ws
                        color: Theme.Shizuku.peach
                        font.family: Theme.Fonts.mono; font.pixelSize: Theme.Fonts.sizeMd; font.weight: Font.Bold
                    }
                }
            }
            // nobody home
            Column {
                anchors.centerIn: parent
                visible: win.n === 0
                spacing: 10
                Theme.Dancer { anchors.horizontalCenter: parent.horizontalCenter; who: Theme.Crew.walker(2); size: 110 }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "No windows open"
                    color: Theme.Shizuku.fg
                    font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeXl; font.weight: Font.Bold
                }
            }
        }
    }
}
