import QtQuick
import Quickshell
import "../" as Theme
import "../sora"

// The search box. What it finds is drawn by Finder.qml, where the window list was.
// Folded, it is a magnifier; in a focus session it counts that down.
Rectangle {
    id: root
    required property var desk
    property alias box: box
    readonly property bool on: desk.finding
    x: desk.mix(4, 16); width: desk.mix(40, 292); height: 40
    radius: 10
    color: Theme.Shizuku.alpha(Theme.Shizuku.fg, (on ? 0.09 : ma.containsMouse ? 0.10 : 0.06) * desk.mix(ma.containsMouse ? 1 : 0, 1))
    border.width: on ? 1.5 : 0
    border.color: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.8)
    Behavior on color { ColorAnimation { duration: 140 } }
    clip: true

    readonly property bool timing: Theme.Controls.focus && desk.o < 0.5
    Sym {
        x: 20 - width / 2 + root.desk.o; anchors.verticalCenter: parent.verticalCenter
        size: 18; color: root.on ? Theme.Shizuku.peach : Theme.Shizuku.fgDim
        opacity: root.timing ? 0 : 1
        text: root.desk.engine?.query.startsWith(">") ? "\u{F018D}" : root.desk.engine?.tab ? root.desk.engine.tabs[root.desk.engine.tab].glyph : "\u{F0349}"
    }
    // focus: what is left of it, as a ring and a number
    Item {
        anchors.centerIn: parent
        width: 38; height: 38
        opacity: root.timing ? 1 : 0
        visible: opacity > 0
        property real now: Date.now()
        readonly property real rest: Math.max(0, Theme.Controls.focusEnd - now)
        Timer { running: Theme.Controls.focus; repeat: true; interval: 1000; triggeredOnStart: true; onTriggered: parent.now = Date.now() }
        Theme.Pie { anchors.fill: parent; thickness: 2.5; value: parent.rest / (Theme.Controls.focusMins * 60000); color: Theme.Shizuku.peach; track: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.10) }
        Say { anchors.centerIn: parent; size: 13; font.weight: Font.DemiBold; font.features: ({ tnum: 1 }); text: Math.ceil(parent.rest / 60000) }
    }

    TextInput {
        id: box
        x: 42; width: 292 - x - 76
        anchors.verticalCenter: parent.verticalCenter
        opacity: root.desk.o
        clip: true
        enabled: root.on
        color: Theme.Shizuku.fg
        selectionColor: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.4)
        font.family: Theme.Fonts.family; font.pixelSize: 15; font.weight: Font.Medium
        cursorDelegate: Rectangle { width: 2; radius: 1; color: Theme.Shizuku.peach; visible: box.activeFocus }
        readonly property var engine: root.desk.engine
        onEngineChanged: { if (!engine) { text = ""; return } forceActiveFocus(); if (text) { engine.query = text; engine.refresh() } }      // it may open with words already in it
        onTextChanged: {
            const g = engine
            if (!g) return
            if (g.tab === 0 && (text === "/" || text === ":")) { g.setTab(text === "/" ? 2 : 3); return }
            g.query = text; g.refresh()
        }
        Keys.onPressed: e => {
            const g = engine
            if (!g) return
            const it = g.items[g.activeIndex]
            if (e.modifiers & Qt.ControlModifier) {
                if (e.key === Qt.Key_Tab) g.setTab(g.tab + 1)
                else if (e.key === Qt.Key_Backtab) g.setTab(g.tab - 1)
                else if (it?.path && (e.key === Qt.Key_Return || e.key === Qt.Key_Enter)) { g.hide(); Quickshell.execDetached(["xdg-open", it.dir]) }
                else if (it?.path && e.key === Qt.Key_C && selectedText === "") { g.hide(); Quickshell.execDetached(["wl-copy", "--", it.path]) }
                else return
                e.accepted = true
                return
            }
            if (e.key === Qt.Key_Backspace && text === "" && g.tab > 0) { g.setTab(0); e.accepted = true; return }
            switch (e.key) {
            case Qt.Key_Escape: text !== "" ? text = "" : g.hide(); break
            case Qt.Key_Tab: g.step(1); break
            case Qt.Key_Backtab: g.step(-1); break
            case Qt.Key_Down: g.step(g.across); break
            case Qt.Key_Up: g.step(-g.across); break
            case Qt.Key_Right: if (g.across === 1) return; g.step(1); break
            case Qt.Key_Left: if (g.across === 1) return; g.step(-1); break
            case Qt.Key_Return: case Qt.Key_Enter: g.launchAt(g.activeIndex); break
            default: return
            }
            e.accepted = true
        }
        Say { anchors.verticalCenter: parent.verticalCenter; visible: parent.text === ""; size: 15; color: Theme.Shizuku.muted; text: root.on && box.engine?.tab ? box.engine.tabs[box.engine.tab].ask : "Find or run anything" }
    }
    Rectangle {      // the shortcut, until it is used
        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
        width: key.implicitWidth + 12; height: 21; radius: 5
        opacity: root.on ? 0 : root.desk.o * root.desk.o
        color: "transparent"
        border.width: 1; border.color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.10)
        Say { id: key; anchors.centerIn: parent; size: 12; color: Theme.Shizuku.muted; text: "Super R" }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        enabled: !root.on
        cursorShape: root.on ? Qt.IBeamCursor : Qt.PointingHandCursor
        onClicked: Theme.Controls.focus && root.desk.o < 0.5 ? Theme.Controls.stopFocus() : Theme.Controls.show("launcher")
    }
    Tap {
        anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
        visible: root.on && (box.text !== "" || (box.engine?.tab ?? 0) > 0)
        width: 28; height: 28; radius: 7
        onTapped: { box.engine.setTab(0); box.text = "" }
        Sym { anchors.centerIn: parent; size: 16; text: "\u{F0156}"; color: Theme.Shizuku.fgDim }
    }
}
