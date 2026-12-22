// Clipboard history — Super+V or `qs ipc call clipboard toggle` (needs cliphist).
// Newest first on the left, the whole of the chosen one on the right. Type to
// filter, ↑↓ to move, ←→ for the kind, Enter / click to copy, Delete removes.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Wayland
import Quickshell.Hyprland
import "../" as Theme

Scope {
    id: root
    property bool open: false
    property var items: []          // { line, text, kind, image, note }
    readonly property string thumbs: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/shizuku-clip"

    function toggle() { open ? close() : show() }
    function show() { open = true; lister.running = true }
    function close() { open = false }

    // run `cliphist <verb>` on one history line (passed as an argument, never as code)
    function act(script, line) { Quickshell.execDetached(["bash", "-c", script, "_", line || ""]) }

    IpcHandler {
        target: "clipboard"
        function toggle(): void { root.toggle() }
    }

    function kindOf(t) {
        const s = t.trim()
        if (/^(https?|ftp):\/\/\S+$/i.test(s)) return "link"
        if (/^#([0-9a-f]{6}|[0-9a-f]{3})$/i.test(s)) return "colour"
        return "text"
    }
    readonly property var glyphs: ({ image: "\u{F02E9}", link: "\u{F0337}", colour: "\u{F03D8}", text: "\u{F09A8}" })
    function tone(kind) {
        return ({ image: Theme.Shizuku.cream, link: Theme.Shizuku.peach, colour: Theme.Shizuku.sage })[kind] ?? Theme.Shizuku.slateBlue
    }

    // list the history; image entries get a thumbnail in the (private, in-RAM) runtime dir
    Process {
        id: lister
        command: ["bash", "-c", `
            command -v cliphist >/dev/null || exit 0
            umask 077; mkdir -p "$1"
            cliphist list | head -n 100 | while IFS=$'\\t' read -r id preview; do
                case "$preview" in
                    "[[ binary data"*) [ -s "$1/$id" ] || printf '%s\\t%s' "$id" "$preview" | cliphist decode > "$1/$id" ;;
                esac
                printf '%s\\t%s\\n' "$id" "$preview"
            done`, "_", root.thumbs]
        stdout: StdioCollector {
            onStreamFinished: root.items = text.split("\n").filter(l => l !== "").map(l => {
                const tab = l.indexOf("\t"), preview = l.slice(tab + 1)
                const image = preview.startsWith("[[ binary data")
                // "[[ binary data 134 KiB png 500x680 ]]"
                const m = image ? preview.match(/data ([\d.]+ \S+) (\S+) (\d+)x(\d+)/) : null
                return { line: l, text: image ? "Picture" : preview, image: image ? "file://" + root.thumbs + "/" + l.slice(0, tab) : "",
                         kind: image ? "image" : root.kindOf(preview),
                         note: m ? m[3] + " × " + m[4] + "  ·  " + m[1].replace("KiB", "KB").replace("MiB", "MB") : "" }
            })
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
            WlrLayershell.namespace: "quickshell-clipboard"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            color: "transparent"

            property int cur: 0
            property string kind: ""         // "" = everything
            readonly property var kinds: [["", "All"], ["image", "Pictures"], ["link", "Links"], ["text", "Text"]]
            readonly property var shown: {
                const q = query.text.toLowerCase()
                return root.items.filter(i => (!kind || i.kind === kind || kind === "text" && i.kind === "colour")
                                              && (!q || i.text.toLowerCase().includes(q)))
            }
            readonly property var sel: shown[cur] ?? null
            function turn(d) { const i = kinds.findIndex(k => k[0] === kind); kind = kinds[(i + d + kinds.length) % kinds.length][0]; cur = 0 }

            // the history lists only the first line or so: fetch the rest for the preview
            property string full: ""
            onSelChanged: { full = ""; if (sel && sel.kind !== "image") fetch.restart() }
            Timer { id: fetch; interval: 60; onTriggered: { reader.running = false; reader.line = win.sel?.line ?? ""; reader.running = win.sel !== null } }
            Process {
                id: reader
                property string line: ""
                command: ["bash", "-c", 'printf "%s" "$1" | cliphist decode | head -c 6000', "_", line]
                stdout: StdioCollector { onStreamFinished: if (win.sel?.line === reader.line) win.full = text }
            }
            function pick(i) {
                const it = shown[i]
                if (!it) return
                root.act('printf "%s" "$1" | cliphist decode | wl-copy', it.line)
                root.close()
            }
            function remove(i) {
                const it = shown[i]
                if (!it) return
                root.act('printf "%s" "$1" | cliphist delete', it.line)
                root.items = root.items.filter(x => x.line !== it.line)
                cur = Math.max(0, Math.min(i, shown.length - 1))
            }

            MouseArea { anchors.fill: parent; onClicked: root.close() }

            Rectangle {
                id: card
                width: Math.min(980, win.width - 80); height: 560
                anchors.centerIn: parent
                radius: 12
                color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.92)
                border.width: 1
                border.color: Theme.Shizuku.alpha(Theme.Shizuku.border, 0.55)
                MouseArea { anchors.fill: parent }   // clicks inside don't close

                NumberAnimation on scale { from: 0.96; to: 1; duration: 200; easing.type: Easing.OutCubic }
                NumberAnimation on opacity { from: 0; to: 1; duration: 140 }

                // ── search + kinds ──
                RowLayout {
                    id: head
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
                    spacing: 14
                    Rectangle {
                        Layout.preferredWidth: 372
                        implicitHeight: 44
                        radius: 10
                        color: Theme.Shizuku.alpha(Theme.Shizuku.surface, 0.6)
                        border.width: 1
                        border.color: Theme.Shizuku.alpha(Theme.Shizuku.peach, query.text ? 0.55 : 0.2)
                        Text { id: glass; x: 14; anchors.verticalCenter: parent.verticalCenter; text: "\u{F014C}"; color: Theme.Shizuku.peach; font.family: Theme.Fonts.mono; font.pixelSize: 19 }
                        TextInput {
                            id: query
                            anchors { left: glass.right; leftMargin: 12; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                            clip: true
                            focus: true
                            color: Theme.Shizuku.fg
                            font.family: Theme.Fonts.family
                            font.pixelSize: Theme.Fonts.sizeLg
                            Component.onCompleted: Qt.callLater(forceActiveFocus)
                            onTextChanged: win.cur = 0
                            Keys.onPressed: e => {
                                const n = win.shown.length
                                if (e.key === Qt.Key_Escape) root.close()
                                else if (e.key === Qt.Key_Down || e.key === Qt.Key_Tab) win.cur = n ? (win.cur + 1) % n : 0
                                else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab) win.cur = n ? (win.cur - 1 + n) % n : 0
                                else if (e.key === Qt.Key_Right && text === "") win.turn(1)
                                else if (e.key === Qt.Key_Left && text === "") win.turn(-1)
                                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) win.pick(win.cur)
                                else if (e.key === Qt.Key_Delete) win.remove(win.cur)
                                else return
                                e.accepted = true
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: parent.text === ""
                                text: "Search what you copied"
                                color: Theme.Shizuku.muted
                                font: parent.font
                            }
                        }
                    }
                    Row {
                        spacing: 4
                        Repeater {
                            model: win.kinds
                            Item {
                                id: tab
                                required property var modelData
                                readonly property bool on: win.kind === modelData[0]
                                width: tabText.implicitWidth + 26; height: 32
                                Rectangle {
                                    anchors.fill: parent
                                    radius: 5
                                    antialiasing: true
                                    color: tab.on ? Theme.Shizuku.peach : Theme.Shizuku.alpha(Theme.Shizuku.fg, tabMa.containsMouse ? 0.08 : 0)
                                    Behavior on color { ColorAnimation { duration: 140 } }
                                    transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -0.2 * Theme.Shizuku.cut, 0, 3.2 * Theme.Shizuku.cut, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
                                }
                                Text {
                                    id: tabText
                                    anchors.centerIn: parent
                                    text: tab.modelData[1]
                                    color: tab.on ? Theme.Shizuku.bg : Theme.Shizuku.fgDim
                                    font.family: Theme.Fonts.family
                                    font.pixelSize: Theme.Fonts.sizeMd
                                    font.weight: Font.ExtraBold
                                }
                                MouseArea { id: tabMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { win.kind = tab.modelData[0]; win.cur = 0 } }
                            }
                        }
                    }
                    Item { Layout.fillWidth: true }
                    Rectangle {
                        implicitWidth: wipeText.implicitWidth + 22; implicitHeight: 32; radius: 8
                        color: Theme.Shizuku.alpha(Theme.Shizuku.rose, wipeMa.containsMouse ? 0.22 : 0)
                        Behavior on color { ColorAnimation { duration: 120 } }
                        Text {
                            id: wipeText
                            anchors.centerIn: parent
                            // forgetting everything takes a second click
                            text: wipeMa.armed ? "Sure? Clear all" : "Clear all"
                            color: Theme.Shizuku.rose
                            font.family: Theme.Fonts.family
                            font.pixelSize: Theme.Fonts.sizeMd
                            font.weight: Font.Bold
                        }
                        MouseArea {
                            id: wipeMa
                            property bool armed: false
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onExited: armed = false
                            onClicked: {
                                if (!armed) { armed = true; return }
                                armed = false
                                root.act('cliphist wipe; rm -rf "$XDG_RUNTIME_DIR/shizuku-clip"'); root.items = []
                            }
                        }
                    }
                }

                // ── the list ──
                ListView {
                    id: list
                    anchors { left: parent.left; top: head.bottom; bottom: foot.top; leftMargin: 16; topMargin: 12; bottomMargin: 10 }
                    width: 372
                    clip: true
                    spacing: 4
                    boundsBehavior: Flickable.StopAtBounds
                    model: win.shown
                    currentIndex: win.cur
                    onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

                    delegate: Rectangle {
                        id: row
                        required property var modelData
                        required property int index
                        readonly property bool on: index === win.cur
                        readonly property color accent: root.tone(modelData.kind)
                        width: ListView.view.width
                        height: 54
                        radius: 10
                        color: Theme.Shizuku.alpha(accent, on ? 0.13 : 0)
                        border.width: on ? 1 : 0
                        border.color: Theme.Shizuku.alpha(accent, 0.34)
                        Behavior on color { ColorAnimation { duration: 110 } }

                        ClippingRectangle {
                            id: pic
                            x: 8; anchors.verticalCenter: parent.verticalCenter
                            width: row.modelData.kind === "image" ? 60 : 38; height: 38
                            radius: row.modelData.kind === "image" ? 7 : 19
                            color: row.modelData.kind === "colour" ? row.modelData.text.trim()
                                 : row.on && row.modelData.kind !== "image" ? row.accent : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.07)
                            Image {
                                anchors.fill: parent
                                source: row.modelData.image
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                sourceSize.width: 160
                            }
                            Text {
                                anchors.centerIn: parent
                                visible: row.modelData.kind === "text" || row.modelData.kind === "link"
                                text: root.glyphs[row.modelData.kind]
                                color: row.on ? Theme.Shizuku.bg : row.accent
                                font.family: Theme.Fonts.mono
                                font.pixelSize: 17
                            }
                        }
                        Column {
                            anchors { left: pic.right; leftMargin: 12; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                            Text {
                                width: parent.width
                                // a link reads better without its https://
                                text: row.modelData.kind === "link" ? row.modelData.text.trim().replace(/^https?:\/\/(www\.)?/, "") : row.modelData.text.trim()
                                textFormat: Text.PlainText
                                color: row.on ? Theme.Shizuku.fg : Theme.Shizuku.fgDim
                                font.family: Theme.Fonts.family
                                font.pixelSize: Theme.Fonts.sizeMd
                                font.weight: Font.Bold
                                maximumLineCount: 1
                                elide: Text.ElideRight
                            }
                            Text {
                                visible: text !== ""
                                text: row.modelData.note
                                color: Theme.Shizuku.muted
                                font.family: Theme.Fonts.family
                                font.pixelSize: Theme.Fonts.sizeSm
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            // only a moving mouse selects, so scrolling with the keys isn't hijacked
                            onPositionChanged: win.cur = row.index
                            onClicked: win.pick(row.index)
                        }
                    }
                }

                // ── the chosen one, whole ──
                ClippingRectangle {
                    id: stage
                    anchors { left: list.right; right: parent.right; top: list.top; bottom: list.bottom; leftMargin: 14; rightMargin: 16 }
                    radius: 12
                    color: win.sel?.kind === "colour" ? win.sel.text.trim() : Theme.Shizuku.alpha(Theme.Shizuku.surface, 0.45)
                    border.width: 1
                    border.color: Theme.Shizuku.alpha(Theme.Shizuku.border, 0.55)
                    Behavior on color { ColorAnimation { duration: 160 } }

                    Image {
                        anchors { fill: parent; margins: 14 }
                        visible: win.sel?.kind === "image"
                        source: win.sel?.image ?? ""
                        // small pictures stay their own size
                        fillMode: implicitWidth < width && implicitHeight < height ? Image.Pad : Image.PreserveAspectFit
                        asynchronous: true
                        sourceSize.width: 1100
                        sourceSize.height: 900
                        opacity: status === Image.Ready ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 120 } }
                    }
                    Flickable {
                        anchors { fill: parent; margins: 20 }
                        visible: win.sel !== null && win.sel.kind !== "image" && win.sel.kind !== "colour"
                        contentHeight: body.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        Text {
                            id: body
                            width: parent.width
                            text: win.full || (win.sel?.text ?? "")
                            textFormat: Text.PlainText
                            color: win.sel?.kind === "link" ? Theme.Shizuku.peach : Theme.Shizuku.fg
                            font.family: win.sel?.kind === "link" ? Theme.Fonts.family : Theme.Fonts.mono
                            // short snippets get to be big
                            font.pixelSize: text.length < 60 ? 22 : text.length < 240 ? 16 : 13
                            font.weight: text.length < 60 ? Font.Bold : Font.Normal
                            lineHeight: 1.25
                            wrapMode: Text.Wrap
                        }
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: win.sel?.kind === "colour"
                        text: (win.sel?.text ?? "").trim().toUpperCase()
                        color: stage.color.hslLightness > 0.55 ? "#1a1a1a" : "#f4f4f4"
                        font.family: Theme.Fonts.mono
                        font.pixelSize: 34
                        font.weight: Font.Bold
                    }
                    Column {
                        anchors.centerIn: parent
                        visible: win.sel === null
                        spacing: 8
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "\u{F014C}"; color: Theme.Shizuku.borderMid; font.family: Theme.Fonts.mono; font.pixelSize: 44 }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: root.items.length ? "Nothing like that here" : "Nothing copied yet"
                            color: Theme.Shizuku.muted
                            font.family: Theme.Fonts.family
                            font.pixelSize: Theme.Fonts.sizeMd
                        }
                    }
                }

                RowLayout {
                    id: foot
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 18; rightMargin: 18; bottomMargin: 12 }
                    Text {
                        Layout.fillWidth: true
                        text: win.shown.length ? (win.cur + 1) + " of " + win.shown.length : ""
                        color: Theme.Shizuku.muted
                        font.family: Theme.Fonts.mono
                        font.pixelSize: Theme.Fonts.sizeSm
                    }
                    Text {
                        text: "enter  copy      ←→  kind      delete  remove      esc  close"
                        color: Theme.Shizuku.muted
                        font.family: Theme.Fonts.family
                        font.pixelSize: Theme.Fonts.sizeSm
                    }
                }
            }
        }
    }
}
