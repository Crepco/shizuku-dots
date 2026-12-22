import QtQuick
import Quickshell
import Quickshell.Widgets
import "../" as Theme
import "../sora"
import "../launcher"

// What the search box found, in place of the window list. Nothing typed: your apps,
// the most used first. Words look through apps, windows, files, today's list and the
// web at once; "+ milk" puts milk on the list. The thinking is launcher/Palette.qml.
Palette {
    id: root
    required property var desk
    mixFiles: true
    Component.onCompleted: desk.engine = root
    Component.onDestruction: if (desk.engine === root) desk.engine = null

    readonly property bool apps: tab === 0 && browsing
    readonly property string face: mode === "list" ? (apps ? "apps" : "rows") : mode      // apps, rows, grid, walls, tones
    readonly property int across: ({ apps: 4, grid: tab === 3 ? 7 : 2, walls: 2, tones: 2 })[face] ?? 1
    readonly property var shown: face === "walls" ? wallsFound : face === "tones" ? tonesFound : items

    function extras(raw) {
        const q = raw.replace(/^\+\s*/, ""), p = Theme.Todo.parse(q), out = []
        for (const t of Theme.Todo.list) if (!t.done && t.text.toLowerCase().includes(q.toLowerCase()))
            out.push({ kind: "own", name: t.text, sub: "On your list for today, Enter ticks it off", glyph: "\u{F0131}", run: () => Theme.Todo.toggle(t.id) })
        if (p.text && isNaN(Number(q)))
            out.push({ kind: "own", name: "Add “" + p.text + "” to today", sub: p.due ? "Rings " + Theme.Todo.when(p) : "", glyph: "\u{F0415}", run: () => Theme.Todo.addText(q) })
        return raw.startsWith("+") ? out.reverse() : out
    }
    onItemsChanged: if (query.startsWith("+")) { const i = items.findIndex(x => x.kind === "own"); if (i > 0) activeIndex = i }

    function step(d) {
        const n = shown.length
        if (!n) return
        const to = activeIndex + d
        activeIndex = across === 1 ? (to + n) % n : Math.max(0, Math.min(n - 1, to))
    }
    function launchAt(i) {
        if (face === "walls") { const w = shown[i]; if (w) Theme.Shizuku.setWallpaper(w.path); return }
        if (face === "tones") { const t = shown[i]; if (t) { toneNow = t.id; Theme.Shizuku.setFlavour(t.id) } return }
        const it = items[i]
        if (!it) return
        if (!it.keep) hide()
        it.run()
    }
    onFaceChanged: activeIndex = Math.max(0, face === "walls" ? wallsFound.findIndex(w => w.path === Theme.Shizuku.wallpaper) : face === "tones" ? tonesFound.findIndex(t => t.id === toneNow) : 0)
    onWallsFoundChanged: if (face === "walls") activeIndex = Math.max(0, wallsFound.findIndex(w => w.path === Theme.Shizuku.wallpaper))
    onTonesFoundChanged: if (face === "tones") activeIndex = Math.max(0, tonesFound.findIndex(t => t.id === toneNow))

    // the list opens under a resting pointer; that is not a choice
    property point _rest: Qt.point(-1, -1)
    function stirred(area, e) {
        const p = area.mapToGlobal(e.x, e.y)
        if (_rest.x < 0) { _rest = p; return false }
        return Math.abs(p.x - _rest.x) + Math.abs(p.y - _rest.y) > 4
    }
    component Hit: MouseArea {
        required property int at
        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        onPositionChanged: e => { if (root.stirred(this, e)) root.activeIndex = at }
        onClicked: root.launchAt(at)
    }

    GridView {
        id: view
        x: 16; width: 292
        height: parent.height - 34
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: root.shown.length
        cellWidth: Math.floor(width / root.across)
        cellHeight: ({ apps: 82, rows: 48, walls: 89, tones: 92 })[root.face] ?? (root.tab === 3 ? 42 : 46)
        currentIndex: root.activeIndex
        onCurrentIndexChanged: positionViewAtIndex(currentIndex, GridView.Contain)
        highlightMoveDuration: 110
        highlight: Item { z: 0; Rectangle { visible: root.face !== "walls" && root.face !== "tones"; anchors { fill: parent; bottomMargin: 2; rightMargin: root.across > 1 ? 2 : 0 } radius: 10; color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.095) } }
        delegate: Item {
            id: cell
            required property int index
            readonly property var it: root.shown[index] ?? null
            readonly property bool on: index === root.activeIndex
            width: view.cellWidth; height: view.cellHeight
            Loader { anchors.fill: parent; sourceComponent: ({ apps: appC, rows: rowC, walls: wallC, tones: toneC })[root.face] ?? symC; property var it: cell.it; property bool on: cell.on }
            Hit { at: cell.index }
        }
    }
    Say { visible: root.shown.length === 0 && root.face !== "walls" && root.face !== "tones"; x: 28; y: 12; color: Theme.Shizuku.muted; text: root.tab === 2 && root.query.trim().length < 1 ? "Looking…" : "Nothing by that name" }

    Component {
        id: appC
        Item {
            id: app
            readonly property var it: parent.it
            IconImage { anchors.horizontalCenter: parent.horizontalCenter; y: 11; implicitSize: 36; source: app.it?.icon ?? "" }
            Say { x: 4; width: parent.width - 10; y: 54; horizontalAlignment: Text.AlignHCenter; size: 12; color: Theme.Shizuku.fgDim; textFormat: Text.PlainText; text: (app.it?.name ?? "").replace(/\s*\(.*\)$/, "") }
        }
    }
    Component {
        id: rowC
        Item {
            id: row
            readonly property var it: parent.it
            readonly property bool on: parent.on
            Item {
                x: 11; width: 24; height: 46
                IconImage { anchors.centerIn: parent; implicitSize: 24; visible: (row.it?.icon ?? "") !== ""; source: row.it?.icon ?? "" }
                Rectangle { anchors.centerIn: parent; visible: row.it?.kind === "colour"; width: 24; height: 24; radius: 7; color: row.it?.swatch || "transparent" }
                Sym { anchors.centerIn: parent; visible: !row.it?.icon && row.it?.kind !== "colour"; size: 20; text: row.it?.glyph ?? ""; color: row.on ? Theme.Shizuku.peach : Theme.Shizuku.fgDim }
            }
            Column {
                x: 46; width: 292 - x - (row.on ? 58 : 12)
                anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: -1 }
                Say { width: parent.width; size: 14; text: row.it?.name ?? ""; textFormat: Text.PlainText }
                Say { width: parent.width; size: 12; font.weight: Font.Normal; color: Theme.Shizuku.muted; text: row.it?.sub ?? ""; textFormat: Text.PlainText; visible: text !== "" }
            }
            Rectangle {
                visible: row.on
                anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter; verticalCenterOffset: -1 }
                width: 42; height: 21; radius: 5; color: "transparent"; border.width: 1; border.color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.12)
                Say { anchors.centerIn: parent; size: 12; color: Theme.Shizuku.muted; text: "Enter" }
            }
        }
    }
    Component {
        id: symC
        Item { id: sym; readonly property var it: parent.it; Text { anchors.centerIn: parent; width: parent.width - 8; horizontalAlignment: Text.AlignHCenter; text: sym.it?.symbol ?? ""; textFormat: Text.PlainText; color: Theme.Shizuku.fg; font.family: root.tab === 3 ? "Noto Color Emoji" : Theme.Fonts.family; font.pixelSize: root.tab === 3 ? 24 : 15; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 9 } }
    }
    Component {
        id: wallC
        Item {
            id: wall
            readonly property var it: parent.it
            ClippingRectangle {
                anchors { fill: parent; margins: 3 }
                radius: 10; color: Theme.Shizuku.surface
                Image { anchors.fill: parent; source: wall.it ? "file://" + wall.it.thumb : ""; sourceSize.width: 284; fillMode: Image.PreserveAspectCrop; asynchronous: true }
                Sym { anchors { right: parent.right; bottom: parent.bottom; margins: 6 } visible: wall.it?.kind === "video"; size: 14; text: "\u{F040A}"; color: "white"; style: Text.Raised; styleColor: "#80000000" }
            }
            Rectangle { anchors { fill: parent; margins: 1 } radius: 12; color: "transparent"; border.width: 2; border.color: Theme.Shizuku.peach; visible: wall.parent.on }
        }
    }
    Component {
        id: toneC
        Item {
            id: tone
            readonly property var it: parent.it
            Rectangle {
                anchors { fill: parent; margins: 3 }
                radius: 10; color: tone.it?.colors.bg ?? "transparent"
                border.width: tone.parent.on ? 2 : 1; border.color: tone.parent.on ? Theme.Shizuku.peach : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.12)
                Row { x: 14; y: 16; spacing: 5; Repeater { model: ["peach", "cream", "slateBlue"]; Rectangle { required property string modelData; width: 22; height: 22; radius: 6; color: tone.it?.colors[modelData] ?? "transparent" } } }
                Say { x: 14; y: 50; size: 13; color: tone.it?.colors.fg ?? "white"; text: root.toneNames[tone.it?.id] ?? "" }
            }
        }
    }

    // the other things it can look through, one key each
    Row {
        x: 24; anchors { bottom: parent.bottom }
        height: 26; spacing: 16
        Repeater {
            model: [["/", "files", () => root.setTab(2)], [":", "emoji", () => root.setTab(3)], ["+", "today", () => root.type("+ ")], [">", "commands", () => root.type("> ")]]
            Row {
                id: hint
                required property var modelData
                spacing: 6
                anchors.verticalCenter: parent.verticalCenter
                Say { size: 13; color: Theme.Shizuku.peach; text: hint.modelData[0] }
                Say { size: 13; font.weight: Font.Normal; color: hma.containsMouse ? Theme.Shizuku.fg : Theme.Shizuku.muted; text: hint.modelData[1]; MouseArea { id: hma; anchors { fill: parent; margins: -6 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: hint.modelData[2]() } }
            }
        }
    }
}
