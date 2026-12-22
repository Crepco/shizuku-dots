// Capture screen: Super+Shift+S (photo), Super+Shift+R (video), Super+Shift+C
// (colour) or `qs ipc call capture photo`. The screen freezes; click a window,
// drag an area or press Enter for everything. Holding the button shows a loupe,
// so an edge can be hit to the pixel. Tab changes mode, Esc leaves.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../" as Theme

LazyLoader {
    active: Theme.Shots.mode !== ""
    PanelWindow {
        id: win
        screen: Quickshell.screens.find(s => s.name === Theme.Shots.monitor) ?? Quickshell.screens[0]
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell-capture"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        color: "transparent"

        readonly property string mode: Theme.Shots.mode
        readonly property bool colour: mode === "colour"
        readonly property color accent: mode === "video" ? Theme.Shizuku.rose : Theme.Shizuku.peach
        // image pixels per layout pixel
        readonly property real k: frame.implicitWidth > 0 ? frame.implicitWidth / width : 1

        // ── what is under the pointer ──
        property real px: width / 2
        property real py: height / 2
        property bool seen: false             // the pointer has moved
        readonly property var hmon: Hyprland.monitorFor(screen)
        readonly property var windows: {
            const ids = [hmon?.activeWorkspace?.id, hmon?.lastIpcObject?.specialWorkspace?.id].filter(i => i)
            return Hyprland.toplevels.values
                .filter(t => ids.includes(t.workspace?.id) && t.lastIpcObject?.size)
                .map(t => ({ t: t, o: t.lastIpcObject }))
                // topmost first: scratchpad, floating, then the last one used
                .sort((a, b) => ((a.t.workspace.id < 0 ? 0 : 1) - (b.t.workspace.id < 0 ? 0 : 1))
                    || ((b.o.floating ? 1 : 0) - (a.o.floating ? 1 : 0)) || (a.o.focusHistoryID - b.o.focusHistoryID))
                .map(w => clamp(w.o.at[0] - (hmon?.x ?? 0), w.o.at[1] - (hmon?.y ?? 0), w.o.size[0], w.o.size[1], w.o.class))
        }
        readonly property var under: windows.find(w => px >= w.x && px < w.x + w.w && py >= w.y && py < w.y + w.h)
            ?? ({ x: 0, y: 0, w: width, h: height, name: "Whole screen" })
        function clamp(x, y, w, h, name) {
            const l = Math.max(0, x), t = Math.max(0, y)
            return { x: l, y: t, w: Math.min(width, x + w) - l, h: Math.min(height, y + h) - t, name: name ?? "" }
        }

        property bool dragging: false
        property real sx: 0
        property real sy: 0
        readonly property var area: dragging ? clamp(Math.min(sx, px), Math.min(sy, py), Math.abs(px - sx) + 1, Math.abs(py - sy) + 1) : under
        readonly property bool whole: !dragging && area.w >= width && area.h >= height

        function fire(all) {
            if (colour) { Theme.Shots.pick(lens.hex); return }
            const a = area, full = all || whole
            if (mode === "video") { Theme.Shots.record(full ? null : a); return }
            const x = Math.round(a.x * k), y = Math.round(a.y * k)
            Theme.Shots.take(full ? null : { x: x, y: y, w: Math.max(1, Math.round((a.x + a.w) * k) - x), h: Math.max(1, Math.round((a.y + a.h) * k) - y) })
        }

        Image {
            id: frame
            anchors.fill: parent
            source: "file://" + Theme.Shots.frame
            cache: false
        }

        // ── everything outside the area steps back ──
        Item {
            anchors.fill: parent
            opacity: win.colour ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 140 } }
            component Shade: Rectangle { color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.58) }
            Shade { width: parent.width; height: hole.y }
            Shade { y: hole.y; width: hole.x; height: hole.height }
            Shade { x: hole.x + hole.width; y: hole.y; width: Math.max(0, parent.width - x); height: hole.height }
            Shade { y: hole.y + hole.height; width: parent.width; height: Math.max(0, parent.height - y) }
        }
        Item {
            id: hole
            x: win.area.x; y: win.area.y; width: win.area.w; height: win.area.h
            visible: !win.colour
            component Glide: Behavior { enabled: !win.dragging; NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            Glide on x {}
            Glide on y {}
            Glide on width {}
            Glide on height {}
            Rectangle {
                anchors.fill: parent
                anchors.margins: win.whole ? 0 : -1
                color: "transparent"
                border.width: 1
                border.color: Theme.Shizuku.alpha(win.accent, 0.75)
            }
            // viewfinder corners
            Repeater {
                model: 4
                Item {
                    id: tick
                    required property int index
                    readonly property bool r: index % 2 === 1
                    readonly property bool b: index > 1
                    readonly property real len: Math.min(22, hole.width / 3, hole.height / 3)
                    x: r ? hole.width - width + 2 : -2
                    y: b ? hole.height - height + 2 : -2
                    width: len; height: len
                    Rectangle { width: parent.width; height: 3; y: tick.b ? parent.height - 3 : 0; color: win.accent }
                    Rectangle { width: 3; height: parent.height; x: tick.r ? parent.width - 3 : 0; color: win.accent }
                }
            }
        }
        // its size, under the area or in its top corner when there is no room
        Rectangle {
            readonly property bool below: hole.y + hole.height + 36 < win.height
            x: Math.max(8, Math.min(win.width - width - 8, hole.x + (below ? 0 : 12)))
            y: below ? hole.y + hole.height + 8 : hole.y + 12
            visible: !win.colour
            width: size.implicitWidth + 20; height: 26; radius: 8
            color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.92)
            Text {
                id: size
                anchors.centerIn: parent
                textFormat: Text.PlainText
                text: Math.round(win.area.w * win.k) + " × " + Math.round(win.area.h * win.k)
                color: Theme.Shizuku.fg
                font.family: Theme.Fonts.mono
                font.pixelSize: Theme.Fonts.sizeSm
                font.weight: Font.Bold
            }
        }

        // ── aiming ──
        Item {
            anchors.fill: parent
            focus: true
            Keys.onPressed: e => {
                const order = ["photo", "video", "colour"]
                switch (e.key) {
                case Qt.Key_Escape: Theme.Shots.cancel(); break
                case Qt.Key_Return: case Qt.Key_Enter: if (!e.isAutoRepeat) win.fire(!win.colour); break
                case Qt.Key_Tab: Theme.Shots.mode = order[(order.indexOf(win.mode) + 1) % 3]; break
                case Qt.Key_Backtab: Theme.Shots.mode = order[(order.indexOf(win.mode) + 2) % 3]; break
                case Qt.Key_S: Theme.Shots.sound = !Theme.Shots.sound; break
                default: return
                }
                e.accepted = true
            }
        }
        MouseArea {
            id: aim
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.CrossCursor
            property bool held: false
            onPositionChanged: m => {
                win.seen = true
                win.px = Math.max(0, Math.min(win.width - 1, m.x)); win.py = Math.max(0, Math.min(win.height - 1, m.y))
                if (held && !win.colour && Math.hypot(m.x - win.sx, m.y - win.sy) > 5) win.dragging = true
            }
            onPressed: m => {
                win.px = m.x; win.py = m.y
                if (m.button === Qt.RightButton) { Theme.Shots.cancel(); return }
                win.sx = m.x; win.sy = m.y; held = true
            }
            onReleased: { if (held) win.fire(false); held = false }
        }

        // ── loupe ──
        Rectangle {
            id: lens
            readonly property int cells: 13
            readonly property int cell: win.colour ? 11 : 9
            readonly property int span: cells * cell
            readonly property int ix: Math.max(0, Math.min(frame.implicitWidth - 1, Math.floor(win.px * win.k)))
            readonly property int iy: Math.max(0, Math.min(frame.implicitHeight - 1, Math.floor(win.py * win.k)))
            property string hex: "#000000"
            visible: win.seen && !bar.over && (win.colour || win.dragging)
            // beside the pointer, on whichever side has room
            x: win.px + 24 + width > win.width ? win.px - width - 24 : win.px + 24
            y: win.py + 24 + height > win.height ? win.py - height - 24 : win.py + 24
            width: span + 8; height: span + 8 + 30
            radius: 12
            color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.95)
            border.width: 1
            border.color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.14)
            Item {
                x: 4; y: 4; width: lens.span; height: lens.span
                clip: true
                Image {
                    x: -(lens.ix - (lens.cells - 1) / 2) * lens.cell
                    y: -(lens.iy - (lens.cells - 1) / 2) * lens.cell
                    width: frame.implicitWidth * lens.cell; height: frame.implicitHeight * lens.cell
                    source: frame.source
                    cache: false
                    smooth: false
                }
                Rectangle {
                    anchors.centerIn: parent
                    width: lens.cell + 2; height: width
                    color: "transparent"
                    border.width: 1
                    border.color: "white"
                    Rectangle { anchors.fill: parent; anchors.margins: -1; color: "transparent"; border.width: 1; border.color: Qt.rgba(0, 0, 0, 0.6) }
                }
            }
            Row {
                anchors { bottom: parent.bottom; bottomMargin: 8; horizontalCenter: parent.horizontalCenter }
                spacing: 8
                Rectangle { width: 16; height: 16; radius: 8; color: lens.hex; border.width: 1; border.color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.3) }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: win.colour ? lens.hex : lens.ix + ", " + lens.iy
                    color: Theme.Shizuku.fg
                    font.family: Theme.Fonts.mono; font.pixelSize: Theme.Fonts.sizeSm; font.weight: Font.Bold
                }
            }
            // reads the one pixel in the middle
            Canvas {
                id: eye
                width: 1; height: 1
                opacity: 0.01
                renderStrategy: Canvas.Immediate
                Component.onCompleted: loadImage(frame.source)
                onImageLoaded: requestPaint()
                onPaint: {
                    if (!isImageLoaded(frame.source)) return
                    const c = getContext("2d")
                    c.drawImage(frame.source, lens.ix, lens.iy, 1, 1, 0, 0, 1, 1)
                    const d = c.getImageData(0, 0, 1, 1).data
                    lens.hex = "#" + [d[0], d[1], d[2]].map(v => v.toString(16).padStart(2, "0")).join("").toUpperCase()
                }
            }
            onIxChanged: eye.requestPaint()
            onIyChanged: eye.requestPaint()
        }

        CaptureBar {
            id: bar
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 34 }
            opacity: win.dragging ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }
    }
}
