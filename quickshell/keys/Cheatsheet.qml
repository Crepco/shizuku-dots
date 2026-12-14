// Keyboard shortcut cheatsheet: Super+/ or `qs ipc call keys toggle`.
// Reads the live shortcuts from `hyprctl binds` (so a shortcut changed in
// Settings shows its new keys), grouped by the "Group: text" descriptions in
// hyprland.lua. Start typing to search; Esc or a click outside closes it.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../" as Theme

Scope {
    id: root
    property bool open: false
    property var rows: []     // { group, text, keys: [..] }

    function toggle() { open ? close() : show() }
    function show() { reader.running = true; open = true }
    function close() { open = false }

    IpcHandler {
        target: "keys"
        function toggle(): void { root.toggle() }
    }

    // ── reading the shortcuts ──
    function keyName(k) {
        const names = { "mouse_down": "Scroll ↓", "mouse_up": "Scroll ↑", "mouse:272": "Left drag", "mouse:273": "Right drag",
                        "left": "←", "right": "→", "up": "↑", "down": "↓", "Print": "PrtSc", "Tab": "Tab",
                        "XF86AudioRaiseVolume": "Vol +", "XF86AudioLowerVolume": "Vol −", "XF86AudioMute": "Mute",
                        "XF86AudioMicMute": "Mic mute", "XF86MonBrightnessUp": "Bright +", "XF86MonBrightnessDown": "Bright −",
                        "XF86AudioNext": "Next", "XF86AudioPrev": "Prev", "XF86AudioPlay": "Play", "XF86AudioPause": "Pause",
                        "slash": "/", "Return": "Enter", "space": "Space", "Escape": "Esc" }
        return names[k] ?? k
    }
    function mods(mask) {
        const m = []
        if (mask & 64) m.push("Super")
        if (mask & 4) m.push("Ctrl")
        if (mask & 8) m.push("Alt")
        if (mask & 1) m.push("Shift")
        return m
    }
    function parse(binds) {
        const out = [], seen = {}
        for (const b of binds) {
            if (!b.description || b.submap) continue
            const cut = b.description.indexOf(": ")
            const group = cut > 0 ? b.description.slice(0, cut) : "Other"
            const plain = cut > 0 ? b.description.slice(cut + 2) : b.description
            // "Go to workspace 1", "… 2" … collapse into one row
            const numbered = / \d+$/.test(plain)
            // the four arrow / hjkl variants of a move collapse too
            const dir = / (left|right|up|down)$/i.test(plain) && ["left", "right", "up", "down"].includes(b.key)
            const text = numbered ? plain.replace(/ \d+$/, " 1–10") : dir ? plain.replace(/ \S+$/, "") + " window" : plain
            const id = group + "|" + text
            if (seen[id]) continue
            seen[id] = true
            out.push({ group: group, text: text,
                       keys: mods(b.modmask).concat([numbered ? "1 … 0" : dir ? "← ↑ → ↓" : keyName(b.key)]) })
        }
        return out
    }
    readonly property var order: ["Shell", "Apps", "Windows", "Workspaces", "Screenshots", "Media keys"]
    Process {
        id: reader
        command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector {
            onStreamFinished: { try { root.rows = root.parse(JSON.parse(text)) } catch (e) { console.warn("keys:", e) } }
        }
    }

    LazyLoader {
        active: root.open
        PanelWindow {
            id: win
            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "quickshell-keys"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            color: "transparent"

            // the groups that match the search, in a fixed order
            readonly property var groups: {
                const q = search.text.trim().toLowerCase()
                const hit = r => !q || (r.group + " " + r.text + " " + r.keys.join(" ")).toLowerCase().includes(q)
                const names = root.order.concat([...new Set(root.rows.map(r => r.group))].filter(g => !root.order.includes(g)))
                return names.map(g => ({ name: g, rows: root.rows.filter(r => r.group === g && hit(r)) }))
                            .filter(g => g.rows.length > 0)
            }
            readonly property int found: groups.reduce((n, g) => n + g.rows.length, 0)

            Rectangle {
                anchors.fill: parent
                color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.5)
                opacity: enter.value
                MouseArea { anchors.fill: parent; onClicked: root.close() }
            }
            NumberAnimation { id: enter; property real value: 0; target: enter; property: "value"; from: 0; to: 1; duration: 260; easing.type: Easing.OutCubic; running: true }

            Rectangle {
                id: card
                anchors.centerIn: parent
                width: Math.min(1120, win.width - 80)
                height: Math.min(win.height - 60, masonry.height + 170)   // hug the shortcuts
                radius: 18
                color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.9)
                border.width: 1
                border.color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.06)
                opacity: enter.value
                transform: Translate { y: 18 * (1 - enter.value) }
                MouseArea { anchors.fill: parent }   // clicks inside don't close

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 26
                    spacing: 18

                    // header: title, search, count
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 16
                        ColumnLayout {
                            spacing: 2
                            Text {
                                text: "Shortcuts"
                                color: Theme.Shizuku.fg
                                font.family: Theme.Fonts.family
                                font.pixelSize: 26
                                font.weight: Font.Black
                            }
                            Text {
                                text: win.found + (win.found === 1 ? " shortcut" : " shortcuts")
                                color: Theme.Shizuku.muted
                                font.family: Theme.Fonts.mono
                                font.pixelSize: Theme.Fonts.sizeSm - 1
                            }
                        }
                        Item { Layout.fillWidth: true }
                        Rectangle {
                            Layout.preferredWidth: 340
                            Layout.preferredHeight: 40
                            radius: 20
                            color: Theme.Shizuku.surfaceAlt
                            border.width: 1
                            border.color: search.activeFocus ? Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.5) : "transparent"
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 14; anchors.rightMargin: 14
                                spacing: 10
                                Text { text: "\u{F0349}"; color: Theme.Shizuku.muted; font.family: Theme.Fonts.mono; font.pixelSize: 16 }
                                TextInput {
                                    id: search
                                    Layout.fillWidth: true
                                    focus: true
                                    color: Theme.Shizuku.fg
                                    font.family: Theme.Fonts.family
                                    font.pixelSize: Theme.Fonts.sizeMd
                                    selectionColor: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.4)
                                    clip: true
                                    Keys.onEscapePressed: text ? text = "" : root.close()
                                    Text {
                                        visible: !search.text
                                        text: "Search shortcuts…"
                                        color: Theme.Shizuku.muted
                                        font: search.font
                                    }
                                }
                            }
                        }
                    }

                    // the groups, flowing into columns
                    Flickable {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        contentHeight: masonry.height
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        // masonry: each group drops into the shortest column
                        Row {
                            id: masonry
                            width: parent.width
                            spacing: 14
                            readonly property int cols: width > 1000 ? 3 : width > 640 ? 2 : 1
                            readonly property real colW: (width - spacing * (cols - 1)) / cols
                            readonly property var split: {
                                const out = [], h = []
                                for (let i = 0; i < cols; i++) { out.push([]); h.push(0) }
                                // biggest groups first, so the columns come out even
                                for (const g of win.groups.slice().sort((x, y) => y.rows.length - x.rows.length)) {
                                    const i = h.indexOf(Math.min(...h))
                                    out[i].push(g)
                                    h[i] += g.rows.length + 2.5
                                }
                                return out
                            }
                            Repeater {
                                model: masonry.split
                                Column {
                                    required property var modelData
                                    width: masonry.colW
                                    spacing: 14
                                    Repeater {
                                        model: modelData
                                        Rectangle {
                                            id: grp
                                            required property var modelData
                                            width: masonry.colW
                                            height: gcol.implicitHeight + 24
                                            radius: 14
                                            color: Theme.Shizuku.alpha(Theme.Shizuku.surfaceAlt, 0.7)

                                            ColumnLayout {
                                                id: gcol
                                                anchors.left: parent.left; anchors.right: parent.right
                                                anchors.top: parent.top
                                                anchors.margins: 14
                                                spacing: 7

                                                RowLayout {
                                                    spacing: 8
                                                    Rectangle {   // the rice's slanted tick
                                                        width: 12; height: 4; radius: 1
                                                        color: Theme.Shizuku.peach
                                                        transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -0.4, 0, 0.8, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
                                                    }
                                                    Text {
                                                        text: grp.modelData.name.toUpperCase()
                                                        color: Theme.Shizuku.peach
                                                        font.family: Theme.Fonts.family
                                                        font.pixelSize: Theme.Fonts.sizeSm - 1
                                                        font.weight: Font.Black
                                                        font.letterSpacing: 1.6
                                                    }
                                                }

                                                Repeater {
                                                    model: grp.modelData.rows
                                                    RowLayout {
                                                        id: row
                                                        required property var modelData
                                                        Layout.fillWidth: true
                                                        spacing: 10
                                                        Text {
                                                            Layout.fillWidth: true
                                                            text: row.modelData.text
                                                            color: Theme.Shizuku.fgDim
                                                            font.family: Theme.Fonts.family
                                                            font.pixelSize: Theme.Fonts.sizeSm + 1
                                                            elide: Text.ElideRight
                                                        }
                                                        Row {
                                                            spacing: 4
                                                            Repeater {
                                                                model: row.modelData.keys
                                                                // a keycap: raised by a thicker bottom edge
                                                                Rectangle {
                                                                    required property string modelData
                                                                    width: Math.max(26, cap.implicitWidth + 14)
                                                                    height: 24
                                                                    radius: 6
                                                                    color: Theme.Shizuku.border
                                                                    Rectangle {
                                                                        anchors.fill: parent
                                                                        anchors.bottomMargin: 2
                                                                        radius: 6
                                                                        color: Theme.Shizuku.surface
                                                                        Text {
                                                                            id: cap
                                                                            anchors.centerIn: parent
                                                                            text: modelData
                                                                            color: modelData === "Super" ? Theme.Shizuku.peach : Theme.Shizuku.fg
                                                                            font.family: Theme.Fonts.mono
                                                                            font.pixelSize: Theme.Fonts.sizeSm - 2
                                                                            font.weight: Font.Bold
                                                                        }
                                                                    }
                                                                }
                                                            }
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: win.found === 0 && root.rows.length > 0
                            text: "No shortcut matches “" + search.text + "”"
                            color: Theme.Shizuku.muted
                            font.family: Theme.Fonts.family
                            font.pixelSize: Theme.Fonts.sizeMd
                        }
                    }

                    // footer
                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            Layout.fillWidth: true
                            text: "Type to search · Esc to close"
                            color: Theme.Shizuku.muted
                            font.family: Theme.Fonts.mono
                            font.pixelSize: Theme.Fonts.sizeSm - 2
                        }
                        Text {
                            text: "Change shortcuts in Settings  \u{F0142}"
                            color: editMa.containsMouse ? Theme.Shizuku.peach : Theme.Shizuku.muted
                            font.family: Theme.Fonts.family
                            font.pixelSize: Theme.Fonts.sizeSm - 1
                            font.weight: Font.Bold
                            MouseArea {
                                id: editMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { root.close(); Quickshell.execDetached(["qs", "ipc", "call", "settings", "open", "keys"]) }
                            }
                        }
                    }
                }
            }
        }
    }
}
