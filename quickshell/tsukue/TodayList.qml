import QtQuick
import Quickshell
import "../" as Theme
import "../sora"

// Today: running timers, then what is still to do, then what is done. Press the
// box to tick one off; the last line adds another ("call the bank 11:30").
Item {
    id: root
    required property var desk
    implicitHeight: 30 + Math.min(6, rows.count) * 32 + 34
    function write() { add.forceActiveFocus() }

    Say { x: 22; y: 3; size: 14; color: Theme.Shizuku.muted; text: "Today" }
    Say { anchors { right: parent.right; rightMargin: 24 } y: 3; size: 14; color: Theme.Shizuku.muted; visible: Theme.Todo.list.length > 0; text: Theme.Todo.left ? Theme.Todo.left + " left" : "All done" }

    readonly property var byId: { const m = {}; for (const t of Theme.Timers.list) m["t" + t.id] = t; for (const t of Theme.Todo.list) m["d" + t.id] = t; return m }
    ScriptModel { id: ids; values: Theme.Timers.list.map(t => "t" + t.id).concat(Theme.Todo.shown.map(t => "d" + t.id)) }
    ListView {
        id: rows
        y: 28; width: parent.width; height: Math.min(6, count) * 32
        clip: count > 6
        interactive: count > 6
        boundsBehavior: Flickable.StopAtBounds
        model: ids
        // a line that has to move while it fades in still ends up solid
        add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 200 } }
        move: Transition { SequentialAnimation { PauseAnimation { duration: 260 } NumberAnimation { property: "y"; duration: 260; easing.type: Easing.InOutCubic } } NumberAnimation { property: "opacity"; to: 1; duration: 200 } }
        displaced: Transition { SequentialAnimation { PauseAnimation { duration: 260 } NumberAnimation { property: "y"; duration: 260; easing.type: Easing.InOutCubic } } NumberAnimation { property: "opacity"; to: 1; duration: 200 } }
        delegate: Item {
            id: row
            required property string modelData
            readonly property var t: root.byId[modelData] ?? null
            readonly property bool timer: modelData[0] === "t"
            readonly property bool done: !timer && (t?.done ?? 0) > 0
            readonly property bool late: !timer && !done && (t?.due ?? 0) > 0 && t.due < Theme.Notifs.now
            width: rows.width; height: 32
            HoverHandler { id: hov }
            Rectangle {      // the box, or a timer's glass
                visible: !row.timer
                x: 22; anchors.verticalCenter: parent.verticalCenter
                width: 16; height: 16; radius: 5
                color: row.done ? Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.62) : "transparent"
                border.width: row.done ? 0 : 1.4
                border.color: tick.containsMouse ? Theme.Shizuku.peach : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.32)
                Behavior on color { ColorAnimation { duration: 140 } }
                Sym { anchors.centerIn: parent; size: 13; text: "\u{F012C}"; color: Theme.Shizuku.bg; scale: row.done ? 1 : 0; Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } } }
            }
            Sym { visible: row.timer; x: 21; anchors.verticalCenter: parent.verticalCenter; size: 17; text: "\u{F051B}"; color: Theme.Shizuku.cream }
            Say {
                id: txt
                x: 49; width: Math.min(implicitWidth, 300 - x - (when.visible ? when.implicitWidth + 12 : 0) - (hov.hovered && !when.visible ? 24 : 0))
                anchors.verticalCenter: parent.verticalCenter
                size: 14; textFormat: Text.PlainText
                color: row.done ? Theme.Shizuku.muted : Theme.Shizuku.fg
                text: row.t ? (row.timer ? row.t.label || Theme.Timers.describe(row.t.total) : row.t.text) : ""
                Rectangle { y: parent.height / 2 + 1; height: 1; width: row.done ? parent.width : 0; color: Theme.Shizuku.muted; Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } } }
            }
            MouseArea { id: tick; anchors.fill: parent; enabled: !row.timer; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Theme.Todo.toggle(row.t.id) }
            Say {
                id: when
                anchors { right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter }
                visible: text !== "" && !hov.hovered
                size: 14; font.features: ({ tnum: 1 })
                color: row.late ? Theme.Shizuku.mauve : Theme.Shizuku.cream
                text: !row.t || row.done ? "" : row.timer ? Theme.Timers.clock(Theme.Timers.left(row.t)) : row.t.due ? Theme.Todo.when(row.t) : ""
            }
            Tap {
                anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
                visible: hov.hovered
                width: 26; height: 26; radius: 7
                onTapped: row.timer ? Theme.Timers.remove(row.t.id) : Theme.Todo.remove(row.t.id)
                Sym { anchors.centerIn: parent; size: 14; text: "\u{F0156}"; color: Theme.Shizuku.fgDim }
            }
        }
    }

    // ── another one ──
    Item {
        y: rows.y + rows.height; width: parent.width; height: 34
        readonly property var parsed: add.text ? Theme.Todo.parse(add.text) : null
        id: line
        MouseArea { id: lma; anchors.fill: parent; hoverEnabled: true; cursorShape: root.desk.typing ? Qt.IBeamCursor : Qt.PointingHandCursor; onClicked: { root.desk.typing = true; add.forceActiveFocus() } }
        Sym { x: 21; anchors.verticalCenter: parent.verticalCenter; size: 17; text: "\u{F0415}"; color: add.on ? Theme.Shizuku.peach : lma.containsMouse ? Theme.Shizuku.fgDim : Theme.Shizuku.muted }
        TextInput {
            id: add
            readonly property bool on: root.desk.typing && activeFocus
            x: 49; width: 300 - x - (due.text ? due.implicitWidth + 12 : 0)
            anchors.verticalCenter: parent.verticalCenter
            clip: true
            enabled: root.desk.typing
            color: Theme.Shizuku.fg
            selectionColor: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.4)
            font.family: Theme.Fonts.family; font.pixelSize: 14; font.weight: Font.Medium
            cursorDelegate: Rectangle { width: 2; radius: 1; color: Theme.Shizuku.peach; visible: add.on }
            onAccepted: { if (text.trim() === "") root.desk.typing = false; else if (Theme.Todo.addText(text)) text = "" }
            Keys.onEscapePressed: { text = ""; root.desk.typing = false }
            onEnabledChanged: if (!enabled) text = ""
            Say { visible: parent.text === ""; anchors.verticalCenter: parent.verticalCenter; size: 14; font.weight: Font.Normal; color: Theme.Shizuku.muted; text: add.on ? "Call the bank 11:30" : "Add something" }
        }
        Say { id: due; anchors { right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter } size: 14; color: Theme.Shizuku.cream; text: line.parsed?.due ? Theme.Todo.when(line.parsed) : "" }
    }
}
