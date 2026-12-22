// Keyboard shortcut cheatsheet: Super+/ or `qs ipc call keys toggle`.
// Reads the live shortcuts from `hyprctl binds` (so a shortcut changed in
// Settings shows its new keys) and prints them on a drawn keyboard, coloured by
// the "Group: text" descriptions in hyprland.lua. Hold Shift or Ctrl to see that
// layer, start typing to search; Esc or a click outside closes it.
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
    property var rows: []     // { group, text, keys: [..] }, for the chips and the search
    property var caps: ({})   // caps["m" + modmask][key on the keyboard] = { group, text }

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
            out.push({ group: group, text: text, mask: b.modmask, off: !drawn[capName(b.key)],
                       keys: mods(b.modmask).concat([numbered ? "1 … 0" : dir ? "← ↑ → ↓" : keyName(b.key)]) })
        }
        return out
    }
    // ── the keyboard: [cap, width in keys]; the same names the shortcuts are filed under ──
    readonly property var board: [
        [["`", 1], ["1", 1], ["2", 1], ["3", 1], ["4", 1], ["5", 1], ["6", 1], ["7", 1], ["8", 1], ["9", 1], ["0", 1], ["-", 1], ["=", 1], ["Back", 2]],
        [["Tab", 1.5], ["Q", 1], ["W", 1], ["E", 1], ["R", 1], ["T", 1], ["Y", 1], ["U", 1], ["I", 1], ["O", 1], ["P", 1], ["[", 1], ["]", 1], ["\\", 1.5]],
        [["Caps", 1.75], ["A", 1], ["S", 1], ["D", 1], ["F", 1], ["G", 1], ["H", 1], ["J", 1], ["K", 1], ["L", 1], [";", 1], ["'", 1], ["Enter", 2.25]],
        [["Shift", 2.25], ["Z", 1], ["X", 1], ["C", 1], ["V", 1], ["B", 1], ["N", 1], ["M", 1], [",", 1], [".", 1], ["/", 1], ["Shift", 2.75]],
        [["Ctrl", 1.25], ["Super", 1.25], ["Alt", 1.25], ["Space", 4.75], ["Alt", 1.25], ["Ctrl", 1.25], ["←", 1], ["↑", 1], ["↓", 1], ["→", 1]]
    ]
    readonly property var drawn: { const m = {}; for (const r of board) for (const k of r) m[k[0]] = true; return m }
    function capName(k) {
        const names = { "slash": "/", "comma": ",", "period": ".", "minus": "-", "equal": "=", "semicolon": ";", "apostrophe": "'",
                        "bracketleft": "[", "bracketright": "]", "backslash": "\\", "grave": "`", "return": "Enter", "space": "Space",
                        "backspace": "Back", "tab": "Tab", "left": "←", "right": "→", "up": "↑", "down": "↓" }
        return names[k.toLowerCase()] ?? k.toUpperCase()
    }
    // short enough for a keycap
    function brief(t) {
        return t.replace(/ \(.*\)$/, "").replace(/,.*$/, "").replace(/^Send window to workspace /, "Send to ")
                .replace(/^Go to workspace /, "Space ").replace("Shortcut cheatsheet", "Shortcuts").replace("Workspace overview", "Overview")
                .replace("Quit Hyprland", "Quit").replace("Files in the terminal", "Files, terminal").replace("Clipboard history", "Clipboard")
                .replace("App launcher", "Apps").replace("Scratchpad", "Scratch").replace("Fullscreen", "Full screen").replace("Pseudo-tile", "Pseudo tile")
    }
    function fileCaps(binds) {
        const out = {}
        for (const b of binds) {
            const key = capName(b.key)
            if (!b.description || b.submap || !drawn[key]) continue
            const cut = b.description.indexOf(": ")
            const m = "m" + b.modmask
            if (!out[m]) out[m] = {}
            if (!out[m][key]) out[m][key] = { group: cut > 0 ? b.description.slice(0, cut) : "Other",
                                                              text: cut > 0 ? b.description.slice(cut + 2) : b.description }
        }
        return out
    }
    function tone(group) {
        return ({ "Shell": Theme.Shizuku.peach, "Apps": Theme.Shizuku.sage, "Windows": Theme.Shizuku.slateBlue,
                  "Workspaces": Theme.Shizuku.cream, "Screenshots": Theme.Shizuku.teal })[group] ?? Theme.Shizuku.fgDim
    }
    readonly property var order: ["Shell", "Apps", "Windows", "Workspaces", "Screenshots", "Media keys"]
    Process {
        id: reader
        command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector {
            onStreamFinished: { try { const b = JSON.parse(text); root.rows = root.parse(b); root.caps = root.fileCaps(b) } catch (e) { console.warn("keys:", e) } }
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

            readonly property string q: search.text.trim().toLowerCase()
            function hit(group, text, keys) { return (group + " " + text + " " + keys).toLowerCase().includes(q) }
            // searching: everything that matches; otherwise what has no key on the drawing
            readonly property var chips: root.rows.filter(r => q ? hit(r.group, r.text, r.keys.join(" ")) : r.off && r.group !== "Media keys")   // those say what they do

            // ── layer: the tab picked, or the modifier being held, or where the search leads ──
            readonly property var layers: Object.keys(root.caps).map(k => Number(k.slice(1))).filter(m => m > 0).sort((a, b) => a - b)
            property int picked: 64
            property int held: 0
            readonly property int layer: {
                if (held && root.caps["m" + (64 | held)]) return 64 | held
                if (q && chips.length && !chips.some(r => r.mask === picked)) {
                    const r = chips.find(r => root.caps["m" + r.mask])
                    if (r) return r.mask
                }
                return picked
            }
            readonly property var down: root.mods(layer)
            property string hint: ""

            Rectangle {
                anchors.fill: parent
                color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.5)
                opacity: enter.value
                MouseArea { anchors.fill: parent; onClicked: root.close() }
            }
            NumberAnimation { id: enter; property real value: 0; target: enter; property: "value"; from: 0; to: 1; duration: 340; easing.type: Easing.OutCubic; running: true }

            Rectangle {
                id: card
                anchors.centerIn: parent
                width: Math.min(1180, win.width - 80)
                height: body.implicitHeight + 48
                radius: 12
                color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.92)
                border.width: 1
                border.color: Theme.Shizuku.alpha(Theme.Shizuku.border, 0.55)
                opacity: enter.value
                transform: Translate { y: 18 * (1 - enter.value) }
                MouseArea { anchors.fill: parent }   // clicks inside don't close

                ColumnLayout {
                    id: body
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 24 }
                    spacing: 18

                    // title, layers, search
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 22
                        Text {
                            text: "Shortcuts"
                            color: Theme.Shizuku.fg
                            font.family: Theme.Fonts.family
                            font.pixelSize: 28
                            font.weight: Font.Black
                        }
                        Row {
                            spacing: 6
                            Repeater {
                                model: win.layers
                                Item {
                                    id: lay
                                    required property int modelData
                                    readonly property bool on: win.layer === modelData
                                    width: layText.implicitWidth + 30; height: 34
                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 5
                                        antialiasing: true
                                        color: lay.on ? Theme.Shizuku.peach : Theme.Shizuku.alpha(Theme.Shizuku.fg, layMa.containsMouse ? 0.10 : 0.05)
                                        Behavior on color { ColorAnimation { duration: 140 } }
                                        transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -0.2 * Theme.Shizuku.cut, 0, 3.4 * Theme.Shizuku.cut, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
                                    }
                                    Text {
                                        id: layText
                                        anchors.centerIn: parent
                                        text: root.mods(lay.modelData).join(" + ")
                                        color: lay.on ? Theme.Shizuku.bg : Theme.Shizuku.fgDim
                                        font.family: Theme.Fonts.family
                                        font.pixelSize: Theme.Fonts.sizeMd
                                        font.weight: Font.ExtraBold
                                    }
                                    MouseArea { id: layMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.picked = lay.modelData }
                                }
                            }
                        }
                        Item { Layout.fillWidth: true }
                        Rectangle {
                            Layout.preferredWidth: 280
                            Layout.preferredHeight: 38
                            radius: 10
                            color: Theme.Shizuku.alpha(Theme.Shizuku.surface, 0.6)
                            border.width: 1
                            border.color: Theme.Shizuku.alpha(Theme.Shizuku.peach, search.text ? 0.55 : 0.2)
                            RowLayout {
                                anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                                spacing: 10
                                Text { text: "\u{F0349}"; color: Theme.Shizuku.peach; font.family: Theme.Fonts.mono; font.pixelSize: 16 }
                                TextInput {
                                    id: search
                                    Layout.fillWidth: true
                                    focus: true
                                    color: Theme.Shizuku.fg
                                    font.family: Theme.Fonts.family
                                    font.pixelSize: Theme.Fonts.sizeMd
                                    selectionColor: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.4)
                                    clip: true
                                    Component.onCompleted: Qt.callLater(forceActiveFocus)
                                    Keys.onEscapePressed: text ? text = "" : root.close()
                                    Keys.onPressed: e => {
                                        if (e.key === Qt.Key_Shift) win.held = 1
                                        else if (e.key === Qt.Key_Control) win.held = 4
                                        else if (e.key === Qt.Key_Alt) win.held = 8
                                    }
                                    Keys.onReleased: e => { if ([Qt.Key_Shift, Qt.Key_Control, Qt.Key_Alt].includes(e.key)) win.held = 0 }
                                    Text {
                                        visible: !search.text
                                        text: "Search shortcuts"
                                        color: Theme.Shizuku.muted
                                        font: search.font
                                    }
                                }
                            }
                        }
                    }

                    // the keyboard
                    Column {
                        id: keyboard
                        Layout.fillWidth: true
                        spacing: 6
                        readonly property real unit: (width - 14 * spacing) / 15
                        Repeater {
                            model: root.board
                            Row {
                                id: line
                                required property var modelData
                                required property int index
                                spacing: keyboard.spacing
                                // widths that add up to 15 keys, whatever the number of gaps
                                readonly property real pitch: (keyboard.width + spacing) / modelData.reduce((n, k) => n + k[1], 0)
                                Repeater {
                                    model: line.modelData
                                    Key {
                                        id: key
                                        required property var modelData
                                        required property int index
                                        readonly property var bind: (root.caps["m" + win.layer] ?? {})[modelData[0]] ?? null
                                        // rows land left to right, top to bottom
                                        readonly property real t: Math.max(0, Math.min(1, enter.value * 2.1 - (index + line.index * 2) * 0.05))
                                        width: line.pitch * modelData[1] - line.spacing
                                        height: 62
                                        cap: modelData[0]
                                        label: bind ? root.brief(bind.text) : ""
                                        accent: bind ? root.tone(bind.group) : Theme.Shizuku.peach
                                        pressed: win.down.includes(modelData[0])
                                        faded: win.q !== "" && !pressed && !(bind && win.hit(bind.group, bind.text, modelData[0]))
                                        transform: Translate { y: 14 * (1 - key.t) }
                                        onHoveredChanged: {
                                            const h = bind && hovered ? win.down.concat([modelData[0]]).join(" + ") + "   " + bind.text : ""
                                            if (h || !hovered) win.hint = h
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // no key on the drawing (mouse, media keys), or the search results
                    Flow {
                        Layout.fillWidth: true
                        spacing: 8
                        Repeater {
                            model: win.chips
                            Rectangle {
                                id: chip
                                required property var modelData
                                width: chipRow.implicitWidth + 20; height: 32
                                radius: 8
                                color: Theme.Shizuku.alpha(Theme.Shizuku.surface, 0.45)
                                border.width: 1
                                border.color: Theme.Shizuku.alpha(Theme.Shizuku.border, 0.55)
                                Row {
                                    id: chipRow
                                    anchors.centerIn: parent
                                    spacing: 8
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: chip.modelData.keys.join(" + ")
                                        color: root.tone(chip.modelData.group)
                                        font.family: Theme.Fonts.mono
                                        font.pixelSize: Theme.Fonts.sizeSm
                                        font.weight: Font.Bold
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: chip.modelData.text.replace(/ \(scroll\)$/, " workspace")
                                        color: Theme.Shizuku.fgDim
                                        font.family: Theme.Fonts.family
                                        font.pixelSize: Theme.Fonts.sizeSm + 1
                                        font.weight: Font.DemiBold
                                    }
                                }
                            }
                        }
                        Text {
                            visible: win.q !== "" && win.chips.length === 0
                            text: "No shortcut matches “" + search.text + "”"
                            color: Theme.Shizuku.muted
                            font.family: Theme.Fonts.family
                            font.pixelSize: Theme.Fonts.sizeMd
                        }
                    }

                    // the key under the pointer in full, the colours, the way to change them
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 16
                        Text {
                            Layout.fillWidth: true
                            text: win.hint || "Hold Shift or Ctrl for more, or start typing"
                            color: win.hint ? Theme.Shizuku.fg : Theme.Shizuku.muted
                            font.family: Theme.Fonts.family
                            font.pixelSize: Theme.Fonts.sizeSm + 1
                            font.weight: Font.Bold
                            elide: Text.ElideRight
                        }
                        Repeater {
                            model: ["Shell", "Apps", "Windows", "Workspaces", "Screenshots"]
                            Row {
                                id: leg
                                required property string modelData
                                spacing: 7
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 12; height: 6; antialiasing: true
                                    color: root.tone(leg.modelData)
                                    transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -0.5 * Theme.Shizuku.cut, 0, 1.5 * Theme.Shizuku.cut, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
                                }
                                Text { text: leg.modelData; color: Theme.Shizuku.muted; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm; font.weight: Font.DemiBold }
                            }
                        }
                        Text {
                            Layout.leftMargin: 10
                            text: "Change them  \u{F0142}"
                            color: editMa.containsMouse ? Theme.Shizuku.peach : Theme.Shizuku.fgDim
                            font.family: Theme.Fonts.family
                            font.pixelSize: Theme.Fonts.sizeSm + 1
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
