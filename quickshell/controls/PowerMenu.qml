import QtQuick
import Quickshell
import "../" as Theme

// Power menu: the wallpaper cut into slanted slices, one per action (the same
// cut as the wallpaper picker). The slice in use opens up and says what it does.
// ←/→ and Enter, the letter on each slice, or the mouse. It opens on Lock, so a
// stray Enter never costs any work.
Item {
    id: root
    focus: true

    readonly property real slant: Theme.Shizuku.lean
    readonly property real sliceH: Math.min(460, height * 0.46)
    readonly property real narrow: Math.min(190, width * 0.105)
    readonly property real wide: narrow * 2.2
    readonly property real gap: 12
    readonly property real rowW: (actions.length - 1) * (narrow + gap) + wide

    readonly property var actions: [
        { icon: "\u{F033E}", key: "L", label: "Lock",      hint: "Everything keeps running behind the lock screen", accent: Theme.Shizuku.peach,     cmd: "qs ipc call lock activate" },
        { icon: "\u{F0594}", key: "S", label: "Sleep",     hint: "Low power, your windows stay open",               accent: Theme.Shizuku.cream,     cmd: "systemctl suspend" },
        { icon: "\u{F0343}", key: "O", label: "Log out",   hint: "Closes every app and returns to the login screen", accent: Theme.Shizuku.slateBlue, cmd: "uwsm stop" },
        { icon: "\u{F0709}", key: "R", label: "Restart",   hint: "Closes every app and starts again",               accent: Theme.Shizuku.sage,      cmd: "systemctl reboot" },
        { icon: "\u{F0425}", key: "P", label: "Shut down", hint: "Closes every app and turns the computer off",     accent: Theme.Shizuku.rose,      cmd: "systemctl poweroff" }
    ]
    property int sel: 0
    function run(i) { Quickshell.execDetached(["bash", "-c", actions[i].cmd]); Theme.Controls.close() }

    Keys.onPressed: e => {
        const n = actions.length
        switch (e.key) {
        case Qt.Key_Left: case Qt.Key_Backtab: sel = (sel + n - 1) % n; break
        case Qt.Key_Right: case Qt.Key_Tab: sel = (sel + 1) % n; break
        case Qt.Key_Return: case Qt.Key_Enter: if (!e.isAutoRepeat) run(sel); break
        case Qt.Key_Escape: Theme.Controls.close(); break
        default: {
            // a letter moves to its action; pressing it again runs it
            const i = actions.findIndex(a => a.key === e.text.toUpperCase())
            if (i < 0 || e.isAutoRepeat) return
            if (i === sel && armed) run(i); else { sel = i; armed = true }
            e.accepted = true
            return
        }
        }
        armed = false
        e.accepted = true
    }
    property bool armed: false

    property real intro: 0
    NumberAnimation on intro { from: 0; to: 1; duration: 340; easing.type: Easing.OutCubic }

    Rectangle { anchors.fill: parent; color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.66 * root.intro) }
    MouseArea { anchors.fill: parent; onClicked: Theme.Controls.close() }

    Column {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: row.top; bottomMargin: Theme.Crew.on ? 128 : 44 }
        opacity: root.intro
        spacing: -2
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(new Date(), "h:mm AP")
            color: Theme.Shizuku.fg
            font.family: Theme.Fonts.family; font.pixelSize: 44; font.weight: Font.Black
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Up for " + Theme.SysStats.uptime
            color: Theme.Shizuku.fgDim
            font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeLg; font.weight: Font.DemiBold
        }
    }

    Item {
        id: row
        width: root.rowW; height: root.sliceH
        anchors.centerIn: parent

        // stands on the open slice and hops over as you move
        Theme.Dancer {
            id: guide
            who: Theme.Crew.walker(4)
            size: 104
            anchors.bottom: parent.top
            anchors.bottomMargin: -2
            playful: false
            x: root.sel * (root.narrow + root.gap) + root.wide / 2 + root.slant * root.sliceH / 2 - width / 2
            Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
            onXChanged: if (!hopping.running && root.intro >= 1) hopping.restart()
            SequentialAnimation { id: hopping; ScriptAction { script: guide.jump() } PauseAnimation { duration: 300 } }
        }
        Repeater {
            model: root.actions
            Item {
                id: slice
                required property var modelData
                required property int index
                readonly property bool current: index === root.sel
                // each slice lands a beat after the one before it
                readonly property real t: Math.max(0, Math.min(1, root.intro * 1.6 - index * 0.12))
                height: row.height
                width: current ? root.wide : root.narrow
                x: index * (root.narrow + root.gap) + (index > root.sel ? root.wide - root.narrow : 0)
                y: (1 - t) * (index % 2 ? -46 : 46)
                opacity: t
                Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

                Item {
                    anchors.fill: parent
                    clip: true
                    transform: Matrix4x4 {
                        matrix: Qt.matrix4x4(1, -root.slant, 0, root.slant * slice.height / 2,
                                             0, 1, 0, 0,  0, 0, 1, 0,  0, 0, 0, 1)
                    }
                    // one picture behind all the slices, so together they show the wallpaper
                    Image {
                        x: -slice.x - root.slant * slice.height / 2
                        width: root.rowW + root.slant * slice.height
                        height: slice.height
                        source: "file://" + Theme.Shizuku.wallStill
                        sourceSize.width: 1280
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        transform: Matrix4x4 {
                            matrix: Qt.matrix4x4(1, root.slant, 0, -root.slant * slice.height / 2,
                                                 0, 1, 0, 0,  0, 0, 1, 0,  0, 0, 0, 1)
                        }
                    }
                    Rectangle {
                        anchors.fill: parent
                        color: Theme.Shizuku.bg
                        opacity: slice.current ? 0.10 : 0.70
                        Behavior on opacity { NumberAnimation { duration: 220 } }
                    }
                    Rectangle {
                        anchors.fill: parent
                        opacity: slice.current ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 220 } }
                        gradient: Gradient {
                            GradientStop { position: 0.30; color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0) }
                            GradientStop { position: 1; color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.88) }
                        }
                    }
                    Rectangle {
                        anchors.fill: parent
                        antialiasing: true
                        color: "transparent"
                        border.width: slice.current ? 2 : 1
                        border.color: slice.current ? slice.modelData.accent : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.14)
                    }
                }

                // upright content
                Rectangle {
                    id: chip
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.horizontalCenterOffset: slice.current ? -root.slant * (y + height / 2 - slice.height / 2) : 0
                    y: slice.current ? slice.height - 168 : (slice.height - height) / 2 - 14
                    width: slice.current ? 72 : 56; height: width; radius: width / 2
                    color: slice.current ? slice.modelData.accent : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.10)
                    Behavior on y { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                    Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: 180 } }
                    Text {
                        anchors.centerIn: parent
                        text: slice.modelData.icon
                        color: slice.current ? Theme.Shizuku.bg : Theme.Shizuku.fg
                        font.family: Theme.Fonts.mono
                        font.pixelSize: slice.current ? 34 : 26
                    }
                }
                Text {
                    anchors { top: chip.bottom; topMargin: 12; horizontalCenter: chip.horizontalCenter }
                    text: slice.modelData.label
                    color: slice.current ? Theme.Shizuku.fg : Theme.Shizuku.fgDim
                    font.family: Theme.Fonts.family
                    font.pixelSize: slice.current ? 24 : Theme.Fonts.sizeLg
                    font.weight: slice.current ? Font.Black : Font.Bold
                }
                MouseArea {
                    anchors.fill: parent
                    // the hit area leans like the slice
                    containmentMask: QtObject {
                        function contains(p: point): bool {
                            const x = p.x + root.slant * (p.y - slice.height / 2)
                            return x >= 0 && x <= slice.width && p.y >= 0 && p.y <= slice.height
                        }
                    }
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    // only a moving mouse selects: opening under a resting pointer keeps Lock
                    onPositionChanged: { root.sel = slice.index; root.armed = false }
                    onClicked: root.run(slice.index)
                }
            }
        }
    }

    Column {
        anchors { horizontalCenter: parent.horizontalCenter; top: row.bottom; topMargin: 40 }
        opacity: root.intro
        spacing: 14
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.actions[root.sel].hint
            color: Theme.Shizuku.fg
            font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeXl; font.weight: Font.DemiBold
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "←→  choose      enter  go      esc  back"
            color: Theme.Shizuku.fgDim
            font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm
        }
    }
}
