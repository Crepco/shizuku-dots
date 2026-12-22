import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import Quickshell.Bluetooth
import "../" as Theme
import "glyphs.js" as Glyphs

// The bar down the left of the frame. From the top: launcher, workspaces (each one
// shows what is open on it), the window you are in, tray, inbox, clock, connections,
// power. Rest the pointer on an icon and its panel grows out beside it.
Item {
    id: root
    required property var screen
    signal hover(string name, real at, bool over)

    // where a named icon sits, for panels opened by a shortcut
    function placeOf(name) {
        const it = name === "wifi" ? wifi : name === "bluetooth" ? blue : name === "monitors" ? bat : null
        return it ? it.mapToItem(root, 0, it.height / 2).y : height / 2
    }

    readonly property var mon: Hyprland.monitorFor(screen)
    readonly property int current: mon?.activeWorkspace?.id ?? 1
    readonly property var top_: Hyprland.activeToplevel?.monitor === mon ? Hyprland.activeToplevel : null
    readonly property bool empty: (mon?.activeWorkspace?.toplevels?.values.length ?? 0) === 0
    function cls(t) { return t?.wayland?.appId ?? t?.lastIpcObject?.class ?? "" }

    component Spot: Item {
        id: spot
        property string name: ""
        property alias text: ic.text
        property alias tone: ic.color
        property int size: 19
        signal tapped()
        signal side()
        width: 36; height: 30
        Rectangle {
            anchors.fill: parent
            radius: 10
            color: Theme.Shizuku.alpha(Theme.Shizuku.fg, spotMa.pressed ? 0.14 : 0.08)
            opacity: spotMa.containsMouse ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }
        Sym { id: ic; anchors.centerIn: parent; size: spot.size }
        MouseArea {
            id: spotMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: e => e.button === Qt.RightButton ? spot.side() : spot.tapped()
            onContainsMouseChanged: if (spot.name) root.hover(spot.name, spot.mapToItem(root, 0, spot.height / 2).y, containsMouse)
        }
    }

    // ── launcher ──
    Spot {
        id: logo
        anchors.horizontalCenter: parent.horizontalCenter
        y: 10
        height: 34
        size: 21
        text: Theme.Distro.logo
        tone: Theme.Shizuku.peach
        onTapped: Theme.Controls.toggle("launcher")
        onSide: Theme.Rice.picking = true
    }

    // ── workspaces ──
    Rectangle {
        id: spaces
        anchors { horizontalCenter: parent.horizontalCenter; top: logo.bottom; topMargin: 8 }
        width: 36
        height: col.height + 8
        radius: 12
        color: Theme.Shizuku.surfaceAlt
        readonly property int shown: Math.max(5, ...Hyprland.workspaces.values.filter(w => w.id > 0 && w.id <= 10 && w.monitor === root.mon).map(w => w.id))

        // the marker: its leading edge arrives first and the trailing one follows
        readonly property Item target: cells.count > 0 ? cells.itemAt(root.current - 1) : null
        readonly property real top_: target ? target.y + 4 : 4
        readonly property real end_: target ? top_ + target.height : 32
        property real a: top_
        property real b: end_
        property bool down: true
        onTop_Changed: down = top_ > a
        Behavior on a { NumberAnimation { duration: spaces.down ? 380 : 170; easing.type: Easing.OutCubic } }
        Behavior on b { NumberAnimation { duration: spaces.down ? 170 : 380; easing.type: Easing.OutCubic } }
        Rectangle {
            x: 4; y: spaces.a
            width: 28; height: Math.max(20, spaces.b - spaces.a)
            radius: 9
            color: Theme.Shizuku.peach
        }

        Column {
            id: col
            x: 0; y: 4
            width: parent.width
            Repeater {
                id: cells
                model: spaces.shown
                Item {
                    id: cell
                    required property int index
                    readonly property int ws: index + 1
                    readonly property bool on: ws === root.current
                    readonly property var wins: Hyprland.workspaces.values.find(w => w.id === ws)?.toplevels?.values ?? []
                    readonly property var kinds: {
                        const seen = []
                        for (const t of wins) { const g = Glyphs.of(root.cls(t)); if (!seen.includes(g)) seen.push(g) }
                        return seen.slice(0, 3)
                    }
                    width: parent.width
                    height: 28 + Math.max(0, kinds.length - 1) * 23
                    Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    Rectangle {
                        anchors.centerIn: parent
                        visible: cell.kinds.length === 0
                        width: cell.on ? 8 : 5; height: width; radius: width / 2
                        color: cell.on ? Theme.Shizuku.bg : spMa.containsMouse ? Theme.Shizuku.fg : Theme.Shizuku.borderMid
                        Behavior on width { NumberAnimation { duration: 160 } }
                    }
                    Column {
                        anchors.centerIn: parent
                        Repeater {
                            model: cell.kinds
                            Sym {
                                required property string modelData
                                width: 28; height: 23
                                size: 16
                                text: modelData
                                color: cell.on ? Theme.Shizuku.bg : spMa.containsMouse ? Theme.Shizuku.fg : Theme.Shizuku.fgDim
                                Behavior on color { ColorAnimation { duration: 160 } }
                            }
                        }
                    }
                    MouseArea {
                        id: spMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + cell.ws + " })")
                    }
                }
            }
        }
        Theme.WheelSteps { id: notch }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            onWheel: e => {
                const n = notch.take(e)
                if (n) Hyprland.dispatch("hl.dsp.focus({ workspace = " + Math.max(1, Math.min(10, root.current - n)) + " })")
            }
        }
    }

    // ── the window in use, written downwards ──
    Item {
        id: now
        anchors { top: spaces.bottom; bottom: foot.top; topMargin: 18; bottomMargin: 18 }
        width: parent.width
        clip: true
        readonly property string title: root.empty || !root.top_ ? "Desktop" : root.top_.title || root.cls(root.top_)
        readonly property real room: height
        Item {
            id: line
            anchors.centerIn: parent
            width: parent.width
            height: Math.min(now.room, 30 + words.width)
            Sym {
                id: mark
                anchors.horizontalCenter: parent.horizontalCenter
                height: 22; size: 16
                text: root.empty || !root.top_ ? "\u{F0379}" : Glyphs.of(root.cls(root.top_))
                color: Theme.Shizuku.peach
            }
            Item {
                anchors { horizontalCenter: parent.horizontalCenter; top: mark.bottom; topMargin: 8 }
                width: words.height; height: words.width
                Say {
                    id: words
                    anchors.centerIn: parent
                    rotation: 90
                    size: 13
                    width: Math.min(implicitWidth, Math.max(0, Math.min(330, now.room - 30)))
                    text: now.title
                    textFormat: Text.PlainText
                    color: Theme.Shizuku.fgDim
                    onTextChanged: swap.restart()
                    NumberAnimation on opacity { id: swap; from: 0; to: 1; duration: 260; easing.type: Easing.OutCubic }
                }
            }
        }
        MouseArea {
            anchors { fill: line }
            hoverEnabled: true
            enabled: !root.empty
            onContainsMouseChanged: root.hover("window", line.mapToItem(root, 0, line.height / 2).y, containsMouse)
            onClicked: Quickshell.execDetached(["qs", "ipc", "call", "overview", "toggle"])
        }
    }

    // ── everything at the foot ──
    Column {
        id: foot
        anchors { bottom: parent.bottom; bottomMargin: 10; horizontalCenter: parent.horizontalCenter }
        width: 36
        spacing: 8

        Column {
            width: parent.width
            visible: tray.count > 0
            Repeater {
                id: tray
                model: SystemTray.items
                Item {
                    id: bead
                    required property var modelData
                    required property int index
                    width: 36; height: 30
                    Image {
                        anchors.centerIn: parent
                        width: 18; height: 18
                        source: bead.modelData.icon
                        sourceSize: Qt.size(36, 36)
                        opacity: beadMa.containsMouse ? 1 : 0.86
                    }
                    MouseArea {
                        id: beadMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        onContainsMouseChanged: if (bead.modelData.hasMenu) root.hover("tray:" + bead.index, bead.mapToItem(root, 0, bead.height / 2).y, containsMouse)
                        onClicked: e => e.button === Qt.MiddleButton ? bead.modelData.secondaryActivate() : bead.modelData.activate()
                    }
                }
            }
        }

        Spot {
            text: Theme.Controls.dnd ? "\u{F009B}" : Theme.Notifs.unread > 0 ? "\u{F009A}" : "\u{F009C}"
            tone: Theme.Notifs.unread > 0 && !Theme.Controls.dnd ? Theme.Shizuku.peach : Theme.Shizuku.fgDim
            onTapped: Theme.Controls.toggle("inbox")
            onSide: Theme.Controls.dnd = !Theme.Controls.dnd
        }

        // clock
        Item {
            width: 36; height: 62
            SystemClock { id: clock; precision: SystemClock.Minutes }
            Column {
                anchors.centerIn: parent
                spacing: -3
                Repeater {
                    model: [Qt.formatTime(clock.date, "hh ap").slice(0, 2), Qt.formatTime(clock.date, "mm")]
                    Text {
                        required property string modelData
                        required property int index
                        width: 36
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData
                        color: index ? Theme.Shizuku.peach : Theme.Shizuku.fg
                        font.family: Theme.Fonts.display; font.pixelSize: 20; font.weight: Font.DemiBold
                    }
                }
                Say { width: 36; topPadding: 4; horizontalAlignment: Text.AlignHCenter; size: 10; text: Qt.formatTime(clock.date, "ap"); color: Theme.Shizuku.muted }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Theme.Controls.toggle("dashboard") }
        }

        // connections and charge
        Rectangle {
            width: 36
            height: links.height + 8
            radius: 12
            color: Theme.Shizuku.surfaceAlt
            Column {
                id: links
                y: 4
                Spot {
                    id: wifi
                    name: "wifi"; size: 17
                    text: !Theme.Net.radioOn && Theme.Net.netState !== "ethernet" ? "\u{F092E}" : Theme.Net.netState === "ethernet" ? "\u{F0200}"
                        : Theme.Net.netState === "wifi" ? Theme.Net.signalIcon(Theme.Net.signal) : "\u{F092F}"
                    tone: Theme.Net.netState === "disconnected" ? Theme.Shizuku.muted : Theme.Shizuku.fg
                    onTapped: Theme.Controls.toggle("wifi")
                    onSide: Theme.Net.setRadio(!Theme.Net.radioOn)
                }
                Spot {
                    id: blue
                    name: "bluetooth"; size: 17
                    readonly property var bt: Bluetooth.defaultAdapter
                    readonly property bool linked: (bt?.devices?.values ?? []).some(d => d.connected)
                    visible: bt !== null
                    text: !bt?.enabled ? "\u{F00B2}" : linked ? "\u{F00B1}" : "\u{F00AF}"
                    tone: linked ? Theme.Shizuku.peach : bt?.enabled ? Theme.Shizuku.fg : Theme.Shizuku.muted
                    onTapped: Theme.Controls.toggle("bluetooth")
                    onSide: if (bt) bt.enabled = !bt.enabled
                }
                Spot {
                    id: bat
                    name: "battery"; size: 17
                    readonly property var dev: UPower.displayDevice
                    readonly property real pct: (dev?.percentage ?? 0) * 100
                    visible: dev?.isLaptopBattery ?? false
                    text: !UPower.onBattery ? "\u{F0084}" : pct >= 95 ? "\u{F0079}" : pct < 10 ? "\u{F008E}" : String.fromCodePoint(0xF007A + Math.floor(pct / 10) - 1)
                    tone: !UPower.onBattery ? Theme.Shizuku.sage : pct <= 15 ? Theme.Shizuku.rose : Theme.Shizuku.fg
                    onTapped: Quickshell.execDetached(["qs", "ipc", "call", "settings", "open", "battery"])
                }
            }
        }

        Spot {
            text: "\u{F0425}"
            tone: Theme.Shizuku.rose
            onTapped: Theme.Controls.toggle("power")
        }
    }
}
