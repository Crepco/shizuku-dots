import QtQuick
import Quickshell
import "../" as Theme

// The way out, as a column on the right edge with one of the dancers waving you
// off. It opens on Lock; arrows and Enter, a letter, or the mouse.
Item {
    id: root
    implicitWidth: 112
    implicitHeight: col.height + 32
    focus: true
    Component.onCompleted: Qt.callLater(forceActiveFocus)

    readonly property var actions: [
        { icon: "\u{F033E}", key: "L", label: "Lock",      cmd: "qs ipc call lock activate" },
        { icon: "\u{F0594}", key: "S", label: "Sleep",     cmd: "systemctl suspend" },
        { icon: "\u{F0343}", key: "O", label: "Log out",   cmd: "uwsm stop" },
        { icon: "\u{F0709}", key: "R", label: "Restart",   cmd: "systemctl reboot" },
        { icon: "\u{F0425}", key: "P", label: "Shut down", cmd: "systemctl poweroff" }
    ]
    property int sel: 0
    function run(i) { Quickshell.execDetached(["bash", "-c", actions[i].cmd]); Theme.Controls.close() }

    Keys.onPressed: e => {
        const n = actions.length
        if (e.key === Qt.Key_Down || e.key === Qt.Key_Tab) sel = (sel + 1) % n
        else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab) sel = (sel + n - 1) % n
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) run(sel)
        else if (e.key === Qt.Key_Escape) Theme.Controls.close()
        else {
            const i = actions.findIndex(a => a.key === e.text.toUpperCase())
            if (i < 0) return
            run(i)
        }
        e.accepted = true
    }

    Column {
        id: col
        anchors.centerIn: parent
        spacing: 10
        component Way: Tap {
            id: way
            required property int at
            readonly property var a: root.actions[at]
            readonly property bool last: at === 4
            width: 80; height: 72
            radius: 16
            fill: Theme.Shizuku.surfaceAlt
            fillOn: last ? Theme.Shizuku.rose : Theme.Shizuku.peach
            on: root.sel === at
            onHotChanged: if (hot) root.sel = at
            onTapped: root.run(at)
            Column {
                anchors.centerIn: parent
                spacing: 3
                Sym { anchors.horizontalCenter: parent.horizontalCenter; size: 23; text: way.a.icon; color: way.on ? way.ink : way.last ? Theme.Shizuku.rose : way.ink }
                Say { anchors.horizontalCenter: parent.horizontalCenter; size: 11; text: way.a.label; color: way.on ? way.ink : Theme.Shizuku.fgDim }
            }
        }
        Way { at: 0 }
        Way { at: 1 }
        Item {
            width: 80; height: Theme.Crew.on ? 92 : 0
            visible: height > 0
            Theme.Dancer { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; who: Theme.Crew.walker(0); size: 88; hop: 5 }
        }
        Way { at: 2 }
        Way { at: 3 }
        Way { at: 4 }
    }
}
