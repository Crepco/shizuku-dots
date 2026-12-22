import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import "../" as Theme
import "../launcher"

// The launcher, rising from the bottom of the frame: the box at the foot, what it
// found above. The thinking is launcher/Engine.qml, shared with the other rice.
//   words        apps, windows, sums, timers, the web
//   >            the shell's own commands; >wallpaper and >colours open right here
//   / name, :    files, emoji
Engine {
    id: root
    field: box
    palette: true
    readonly property string mode: /^>\s*wallpaper/i.test(query) ? "walls" : /^>\s*colou?rs/i.test(query) ? "tones" : tab >= 3 ? "grid" : "list"
    readonly property string rest: query.replace(/^>\s*\w+\s?/, "").trim().toLowerCase()
    readonly property int rows: Math.min(8, items.length)
    implicitWidth: mode === "walls" ? 1080 : 560
    implicitHeight: 76 + (mode === "walls" ? 176 : mode === "grid" ? 330 : mode === "tones" ? 226 : Math.max(1, rows) * 56 + 10)

    function type(t) { box.text = t; box.forceActiveFocus() }
    Component.onCompleted: { if (Theme.Controls.launchText) { type(Theme.Controls.launchText); Theme.Controls.launchText = "" } }

    // the list grows up under a resting pointer; that is not a choice
    property point _rest: Qt.point(-1, -1)
    function stirred(area, e) {
        const p = area.mapToGlobal(e.x, e.y)
        if (_rest.x < 0) { _rest = p; return false }
        return Math.abs(p.x - _rest.x) + Math.abs(p.y - _rest.y) > 4
    }

    // ── commands ──
    readonly property var own: [
        { name: "Wallpaper",  sub: "Change the picture, and every colour with it", words: "background image", glyph: "\u{F0E09}", keep: true, run: () => root.type(">wallpaper ") },
        { name: "Colours",    sub: "The same picture, worn differently", words: "colors scheme palette flavour", glyph: "\u{F03D8}", keep: true, run: () => root.type(">colours ") },
        { name: "Rice",       sub: "Trade this whole desktop for the other one", words: "theme shizuku sora look switch", glyph: "\u{F0328}", run: () => Theme.Rice.picking = true },
        { name: Theme.Shizuku.light ? "Dark" : "Light", sub: Theme.Shizuku.light ? "Turn the lights down" : "Turn the lights up", words: "light dark mode theme", glyph: Theme.Shizuku.light ? "\u{F0594}" : "\u{F0599}", run: () => Theme.Shizuku.setMode("toggle") }
    ]
    function commands(q) {
        const skip = ["Wallpapers", "Switch to dark mode", "Switch to light mode"]
        const all = own.map(a => Object.assign({ kind: "action" }, a))
            .concat(actions.filter(a => !skip.includes(a.name)).map(a => ({ kind: "action", name: a.name, sub: "", words: a.words, glyph: a.glyph, run: a.run })))
        if (!q) return all
        return all.map(a => ({ a: a, s: score(a.name, a.words, q) })).filter(x => x.s >= 0 && x.s < 4).sort((x, y) => x.s - y.s).map(x => x.a)
    }
    function launchAt(i) {
        if (mode === "walls") { const w = strip.model[strip.currentIndex]; if (w) { hide(); Theme.Shizuku.setWallpaper(w.path) } return }
        if (mode === "tones") { const t = tones.shown[tones.at]; if (t) Theme.Shizuku.setFlavour(t.id); return }
        const it = items[i]
        if (!it) return
        if (!it.keep) hide()
        it.run()
    }
    function step(d) {
        if (mode === "walls") strip.currentIndex = Math.max(0, Math.min(strip.count - 1, strip.currentIndex + d))
        else if (mode === "tones") tones.at = (tones.at + d + tones.shown.length) % Math.max(1, tones.shown.length)
        else cycle(d)
    }

    // ── what it found ──
    ListView {
        id: list
        visible: root.mode === "list"
        x: 12; y: 12
        width: 536; height: root.rows * 56
        clip: true
        model: visible ? root.items.length : 0
        currentIndex: root.activeIndex
        onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)
        boundsBehavior: Flickable.StopAtBounds
        highlightMoveDuration: 140
        highlightResizeDuration: 0
        highlight: Rectangle { radius: 14; color: Theme.Shizuku.surface }
        delegate: Item {
            id: row
            required property int index
            readonly property var it: root.items[index]
            readonly property bool on: index === root.activeIndex
            width: 536; height: 56
            Item {
                x: 14; width: 32; height: parent.height
                IconImage { anchors.centerIn: parent; implicitSize: 32; visible: source != ""; source: row.it?.icon ?? "" }
                Rectangle { anchors.centerIn: parent; visible: row.it?.kind === "colour"; width: 30; height: 30; radius: 10; color: row.it?.swatch || "transparent" }
                Sym { anchors.centerIn: parent; visible: !row.it?.icon && row.it?.kind !== "colour"; size: 23; text: row.it?.glyph ?? ""; color: row.on ? Theme.Shizuku.peach : Theme.Shizuku.fgDim }
            }
            Column {
                anchors { left: parent.left; leftMargin: 60; right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                spacing: 1
                Say { width: parent.width; size: 15; text: row.it?.name ?? ""; textFormat: Text.PlainText; font.weight: row.on ? Font.DemiBold : Font.Medium }
                Say { width: parent.width; size: 12; color: Theme.Shizuku.muted; text: row.it?.sub ?? ""; textFormat: Text.PlainText; visible: text !== "" }
            }
            MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onPositionChanged: e => { if (root.stirred(this, e)) root.activeIndex = row.index }; onClicked: root.launchAt(row.index) }
        }
    }
    Say { visible: root.mode === "list" && root.items.length === 0; x: 28; y: 28; color: Theme.Shizuku.muted; text: "Nothing by that name" }

    // ── emoji and faces ──
    GridView {
        id: grid
        visible: root.mode === "grid"
        x: 12; y: 12
        width: 536; height: 320
        clip: true
        model: visible ? root.items.length : 0
        cellWidth: Math.floor(width / root.cols); cellHeight: root.tab === 3 ? 53 : 56
        currentIndex: root.activeIndex
        onCurrentIndexChanged: positionViewAtIndex(currentIndex, GridView.Contain)
        highlightMoveDuration: 120
        highlight: Item { Rectangle { anchors { fill: parent; margins: 2 } radius: 12; color: Theme.Shizuku.surface } }
        delegate: Item {
            id: cell
            required property int index
            readonly property var it: root.items[index]
            width: grid.cellWidth; height: grid.cellHeight
            Text { anchors.centerIn: parent; width: parent.width - 14; horizontalAlignment: Text.AlignHCenter; text: cell.it?.symbol ?? ""; textFormat: Text.PlainText; color: Theme.Shizuku.fg; font.family: root.tab === 3 ? "Noto Color Emoji" : Theme.Fonts.family; font.pixelSize: root.tab === 3 ? 27 : 16; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 9 }
            MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onPositionChanged: e => { if (root.stirred(this, e)) root.activeIndex = cell.index }; onClicked: root.launchAt(cell.index) }
        }
    }

    // ── >wallpaper: a strip, the one in the middle a size larger ──
    property var walls: []
    Process {
        running: root.mode === "walls" && root.walls.length === 0
        command: [Quickshell.shellDir + "/scripts/wallpaper.py", "list"]
        stdout: StdioCollector { onStreamFinished: { try { root.walls = JSON.parse(text) } catch (e) {} } }
    }
    ListView {
        id: strip
        visible: root.mode === "walls"
        x: 12; y: 12
        width: 1056; height: 164
        clip: true
        orientation: ListView.Horizontal
        model: visible ? root.walls.filter(w => !root.rest || w.name.toLowerCase().includes(root.rest)) : []
        onModelChanged: Qt.callLater(() => { currentIndex = Math.max(0, model.findIndex(w => w.path === Theme.Shizuku.wallpaper)) })
        preferredHighlightBegin: width / 2 - 104; preferredHighlightEnd: width / 2 + 104
        highlightRangeMode: ListView.StrictlyEnforceRange
        highlightMoveDuration: 240
        delegate: Item {
            id: pic
            required property var modelData
            required property int index
            readonly property bool on: ListView.isCurrentItem
            width: 208; height: 164
            scale: on ? 1 : 0.86
            Behavior on scale { Glide { duration: 260 } }
            ClippingRectangle {
                anchors { fill: parent; leftMargin: 6; rightMargin: 6; topMargin: 23; bottomMargin: 23 }
                radius: 16
                color: Theme.Shizuku.surface
                Image { anchors.fill: parent; source: "file://" + pic.modelData.thumb; sourceSize.width: 420; fillMode: Image.PreserveAspectCrop; asynchronous: true }
                Sym { anchors { right: parent.right; bottom: parent.bottom; margins: 8 } visible: pic.modelData.kind === "video"; size: 16; text: "\u{F040A}"; color: "white"; style: Text.Raised; styleColor: "#80000000" }
            }
            Rectangle { anchors { fill: parent; leftMargin: 3; rightMargin: 3; topMargin: 20; bottomMargin: 20 } radius: 19; color: "transparent"; border.width: 2; border.color: Theme.Shizuku.peach; opacity: pic.on ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 160 } } }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: pic.on ? root.launchAt(0) : strip.currentIndex = pic.index }
        }
        Theme.WheelSteps { id: notch }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.NoButton; onWheel: e => { const n = notch.take(e); if (n) root.step(-n) } }
    }

    // ── >colours ──
    Item {
        id: tones
        visible: root.mode === "tones"
        x: 12; y: 12; width: 536; height: 216
        property var flavours: []
        property int at: 0
        readonly property var names: ({ soft: "Soft", deep: "Deep", rich: "Rich", mono: "Mono", duo: "Duo", second: "Swapped", tonal: "Tonal" })
        readonly property var shown: flavours.filter(f => !root.rest || names[f.id].toLowerCase().includes(root.rest))
        onVisibleChanged: if (visible) ask.running = true
        Process {
            id: ask
            command: [Quickshell.shellDir + "/scripts/wallpaper.py", "flavours"]
            stdout: StdioCollector { onStreamFinished: { try { const d = JSON.parse(text); tones.flavours = d.flavours; tones.at = Math.max(0, d.flavours.findIndex(f => f.id === d.current)) } catch (e) {} } }
        }
        Grid {
            anchors.fill: parent
            columns: 4; spacing: 8
            Repeater {
                model: tones.shown
                Rectangle {
                    id: tone
                    required property var modelData
                    required property int index
                    width: 128; height: 104; radius: 16
                    color: modelData.colors.bg
                    border.width: index === tones.at ? 2 : 1
                    border.color: index === tones.at ? Theme.Shizuku.peach : Theme.Shizuku.border
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter; y: 20; spacing: 6
                        Repeater { model: ["peach", "cream", "slateBlue"]; Rectangle { required property string modelData; width: 26; height: 34; radius: 9; color: tone.modelData.colors[modelData] } }
                    }
                    Say { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 14 } size: 13; color: tone.modelData.colors.fg; text: tones.names[tone.modelData.id] ?? tone.modelData.id }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { tones.at = tone.index; root.launchAt(0) } }
                }
            }
        }
    }

    // ── the box ──
    Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 12; bottomMargin: 4 }
        height: 48; radius: 15
        color: Theme.Shizuku.surfaceAlt
        RowLayout {
            anchors { fill: parent; leftMargin: 16; rightMargin: 10 }
            spacing: 12
            Sym { size: 20; text: root.query.startsWith(">") ? "\u{F018D}" : root.tab ? root.tabs[root.tab].glyph : "\u{F0349}"; color: Theme.Shizuku.peach }
            TextInput {
                id: box
                Layout.fillWidth: true
                clip: true
                focus: true
                color: Theme.Shizuku.fg
                selectionColor: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.4)
                font.family: Theme.Fonts.family; font.pixelSize: 15; font.weight: Font.Medium
                Component.onCompleted: Qt.callLater(forceActiveFocus)
                onTextChanged: {
                    if (root.tab === 0 && (text === "/" || text === ":")) { root.setTab(text === "/" ? 2 : 3); return }
                    root.query = text; root.refresh()
                }
                Keys.onPressed: e => {
                    const it = root.items[root.activeIndex], grid = root.mode === "grid", flat = root.mode === "walls" || root.mode === "tones"
                    if (e.modifiers & Qt.ControlModifier) {
                        if (e.key === Qt.Key_Tab) root.setTab(root.tab + 1)
                        else if (e.key === Qt.Key_Backtab) root.setTab(root.tab - 1)
                        else if (it?.path && (e.key === Qt.Key_Return || e.key === Qt.Key_Enter)) { root.hide(); Quickshell.execDetached(["xdg-open", it.dir]) }
                        else if (it?.path && e.key === Qt.Key_C && selectedText === "") { root.hide(); Quickshell.execDetached(["wl-copy", "--", it.path]) }
                        else return
                        e.accepted = true
                        return
                    }
                    if (e.key === Qt.Key_Backspace && text === "" && root.tab > 0) { root.setTab(0); e.accepted = true; return }
                    switch (e.key) {
                    case Qt.Key_Escape: root.hide(); break
                    case Qt.Key_Tab: root.step(1); break
                    case Qt.Key_Backtab: root.step(-1); break
                    case Qt.Key_Down: grid ? root.move(root.cols) : root.mode === "tones" ? root.step(4) : root.step(1); break
                    case Qt.Key_Up: grid ? root.move(-root.cols) : root.mode === "tones" ? root.step(-4) : root.step(-1); break
                    case Qt.Key_Right: if (!grid && !flat) return; grid ? root.move(1) : root.step(1); break
                    case Qt.Key_Left: if (!grid && !flat) return; grid ? root.move(-1) : root.step(-1); break
                    case Qt.Key_Return: case Qt.Key_Enter: root.launchAt(root.activeIndex); break
                    default: return
                    }
                    e.accepted = true
                }
                Say { anchors.verticalCenter: parent.verticalCenter; visible: parent.text === ""; size: 15; color: Theme.Shizuku.muted; text: root.tab ? root.tabs[root.tab].ask : "Search, or type > for commands" }
            }
            Tap { visible: box.text !== "" || root.tab > 0; implicitWidth: 30; implicitHeight: 30; radius: 10; onTapped: { root.setTab(0); root.type("") } Sym { anchors.centerIn: parent; size: 17; text: "\u{F0156}"; color: Theme.Shizuku.fgDim } }
        }
    }
}
