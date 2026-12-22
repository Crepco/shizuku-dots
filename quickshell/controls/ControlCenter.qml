import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import "../" as Theme
import Quickshell.Widgets
import "../dashboard"
import "bt.js" as Bt

// Control center — settings only: battery on a strip of wallpaper, Wi-Fi and
// Bluetooth, light / dark cut from the wallpaper, quick switches, focus.
// Wi-Fi / Bluetooth / Displays slide in as sub pages (Theme.Controls.page).
Item {
    id: root
    implicitHeight: pager.item ? pager.item.implicitHeight : 0
    Behavior on implicitHeight { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

    property string shownPage: Theme.Controls.page
    property int dir: 1

    Connections {
        target: Theme.Controls
        function onPageChanged() {
            root.dir = Theme.Controls.page === "main" ? -1 : 1
            root.shownPage = Theme.Controls.page
        }
    }

    Loader {
        id: pager
        width: parent.width
        sourceComponent: root.shownPage === "wifi" ? wifiC
                       : root.shownPage === "bluetooth" ? btC
                       : root.shownPage === "monitors" ? monC : mainC
        onLoaded: { item.width = Qt.binding(() => pager.width); enter.restart() }

        ParallelAnimation {
            id: enter
            NumberAnimation { target: pager; property: "x"; from: 28 * root.dir; to: 0; duration: 260; easing.type: Easing.OutCubic }
            NumberAnimation { target: pager; property: "opacity"; from: 0; to: 1; duration: 200 }
        }
    }

    Component { id: wifiC; WifiPage {} }
    Component { id: btC;   BluetoothPage {} }
    Component {
        id: monC
        MonitorsPanel { showBack: true }
    }

    Component {
        id: mainC
        ColumnLayout {
            id: main
            spacing: 12

            // ── state ──
            readonly property var sink: Pipewire.defaultAudioSink
            readonly property real vol: (sink?.audio?.volume ?? 0) * 100
            readonly property bool muted: sink?.audio?.muted ?? false
            PwObjectTracker { objects: main.sink ? [main.sink] : [] }

            readonly property var bt: Bluetooth.defaultAdapter
            readonly property var btConnected: (bt?.devices?.values ?? []).filter(d => d.connected)

            readonly property var bat: UPower.displayDevice
            readonly property bool hasBat: bat?.isLaptopBattery ?? false
            readonly property real batPct: (bat?.percentage ?? 0) * 100
            readonly property bool charging: bat?.state === UPowerDeviceState.Charging
                                          || bat?.state === UPowerDeviceState.FullyCharged

            function span(secs) {
                const h = Math.floor(secs / 3600), m = Math.round((secs % 3600) / 60)
                return h > 0 ? h + "h " + m + "m" : m + " min"
            }
            readonly property string batLine: {
                if (!hasBat) return "Up for " + Theme.SysStats.uptime
                if (bat.state === UPowerDeviceState.Charging) return bat.timeToFull > 0 ? span(bat.timeToFull) + " until full" : "Charging"
                if (charging || !UPower.onBattery) return "Plugged in"
                return bat.timeToEmpty > 0 ? span(bat.timeToEmpty) + " left" : "On battery"
            }
            readonly property color batTone: charging ? Theme.Shizuku.sage : batPct <= 15 ? Theme.Shizuku.rose : Theme.Shizuku.peach

            // sections land one after another
            property real intro: 0
            NumberAnimation on intro { from: 0; to: 1; duration: 420; easing.type: Easing.OutCubic }
            function land(i) { return Math.max(0, Math.min(1, intro * 1.9 - i * 0.16)) }

            Process {
                running: true
                command: ["pgrep", "-x", "hyprsunset"]
                onExited: code => Theme.Controls.nightLight = code === 0
            }

            // ── you, on the wallpaper ──
            ClippingRectangle {
                Layout.fillWidth: true
                implicitHeight: 128
                radius: 12
                color: Theme.Shizuku.surface
                border.width: 1
                border.color: Theme.Shizuku.alpha(Theme.Shizuku.border, 0.55)
                opacity: main.land(0)

                Image {
                    width: parent.width; height: parent.height + 24
                    y: -24 * main.land(0)          // drifts into place
                    source: "file://" + Theme.Shizuku.wallStill
                    sourceSize.width: 960
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.95) }
                        GradientStop { position: 0.42; color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.78) }
                        GradientStop { position: 1; color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.12) }
                    }
                }

                Column {
                    anchors { left: parent.left; leftMargin: 16; top: parent.top; topMargin: 8 }
                    spacing: -6
                    Row {
                        spacing: 3
                        Text {
                            id: big
                            text: main.hasBat ? Math.round(main.batPct) : (Quickshell.env("USER") || "you")
                            color: Theme.Shizuku.fg
                            font.family: Theme.Fonts.family; font.pixelSize: 52; font.weight: Font.Black; font.letterSpacing: -2
                        }
                        Text {
                            visible: main.hasBat
                            anchors.baseline: big.baseline
                            text: "%"
                            color: Theme.Shizuku.fgDim
                            font.family: Theme.Fonts.family; font.pixelSize: 22; font.weight: Font.Bold
                        }
                    }
                    Text {
                        text: (main.charging ? "\u{F0084}  " : "") + main.batLine
                        color: main.charging ? Theme.Shizuku.sage : Theme.Shizuku.fgDim
                        font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd; font.weight: Font.Bold
                    }
                }

                // charge, in the picker's slanted ticks
                Row {
                    visible: main.hasBat
                    anchors { left: parent.left; leftMargin: 18; bottom: parent.bottom; bottomMargin: 14 }
                    spacing: 4
                    Repeater {
                        model: 20
                        Rectangle {
                            required property int index
                            readonly property bool lit: index < Math.ceil(main.batPct / 5 * main.land(1))
                            width: 7; height: 12
                            antialiasing: true
                            color: lit ? main.batTone : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.13)
                            Behavior on color { ColorAnimation { duration: 120 } }
                            transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -0.32 * Theme.Shizuku.cut, 0, 1.9 * Theme.Shizuku.cut, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
                        }
                    }
                }

                Row {
                    anchors { right: parent.right; bottom: parent.bottom; margins: 12 }
                    spacing: 8
                    IconButton {
                        glass: true; size: 36
                        icon: "\u{F0E51}"
                        onTapped: {
                            Theme.Controls.close()
                            Theme.Shots.begin("photo", 420)
                        }
                    }
                    IconButton {
                        glass: true; size: 36
                        icon: "\u{F033E}"
                        onTapped: { Theme.Controls.close(); Quickshell.execDetached(["qs", "ipc", "call", "lock", "activate"]) }
                    }
                    IconButton {
                        glass: true; size: 36
                        icon: "\u{F0425}"
                        accent: Theme.Shizuku.rose
                        onTapped: Theme.Controls.show("power")
                    }
                }
            }

            // ── connections ──
            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                opacity: main.land(1)
                LinkCard {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    icon: !Theme.Net.radioOn ? "\u{F092E}" : Theme.Net.netState === "ethernet" ? "\u{F0200}"
                        : Theme.Net.netState === "wifi" ? "\u{F0928}" : "\u{F092F}"
                    title: Theme.Net.netState === "ethernet" ? "Wired" : Theme.Net.radioOn && Theme.Net.netState === "wifi" ? Theme.Net.ssid : "Wi-Fi"
                    subtitle: Theme.Net.netState === "ethernet" ? "Ethernet"
                            : !Theme.Net.radioOn ? "Off"
                            : Theme.Net.netState !== "wifi" ? "Not connected"
                            : Theme.Net.signal > 75 ? "Strong signal" : Theme.Net.signal > 50 ? "Good signal"
                            : Theme.Net.signal > 25 ? "Weak signal" : "Very weak signal"
                    active: Theme.Net.radioOn || Theme.Net.netState === "ethernet"
                    accent: Theme.Shizuku.peach
                    onToggled: Theme.Net.setRadio(!Theme.Net.radioOn)
                    onOpened: Theme.Controls.go("wifi")

                    Row {
                        visible: Theme.Net.radioOn && Theme.Net.netState === "wifi"
                        spacing: 3
                        Repeater {
                            model: 4
                            Rectangle {
                                required property int index
                                anchors.bottom: parent.bottom
                                width: 6; height: 9 + index * 6
                                antialiasing: true
                                color: Theme.Net.signal > index * 25 ? Theme.Shizuku.peach : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.14)
                                Behavior on color { ColorAnimation { duration: 200 } }
                                transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -0.2 * Theme.Shizuku.cut, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
                            }
                        }
                    }
                }
                LinkCard {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    icon: !(main.bt?.enabled) ? "\u{F00B2}" : main.btConnected.length > 0 ? "\u{F00B1}" : "\u{F00AF}"
                    title: main.btConnected.length === 1 ? main.btConnected[0].name
                         : main.btConnected.length > 1 ? main.btConnected.length + " devices" : "Bluetooth"
                    subtitle: !main.bt ? "Unavailable"
                            : !main.bt.enabled ? "Off"
                            : main.btConnected.length === 1 ? "Connected"
                            : main.btConnected.length > 1 ? main.btConnected.map(d => d.name).join(", ") : "Nothing connected"
                    active: main.bt?.enabled ?? false
                    accent: Theme.Shizuku.cream
                    onToggled: if (main.bt) main.bt.enabled = !main.bt.enabled
                    onOpened: Theme.Controls.go("bluetooth")

                    // what is connected, ringed by its battery when it reports one
                    Row {
                        visible: main.bt?.enabled ?? false
                        spacing: 6
                        Repeater {
                            model: main.btConnected.slice(0, 3)
                            Ring {
                                required property var modelData
                                implicitWidth: 34; implicitHeight: 34
                                thickness: 3
                                accent: !modelData.batteryAvailable ? "transparent" : modelData.battery < 0.2 ? Theme.Shizuku.rose : Theme.Shizuku.cream
                                value: modelData.batteryAvailable ? modelData.battery : 0
                                Text {
                                    anchors.centerIn: parent
                                    text: Bt.glyph(modelData)
                                    color: Theme.Shizuku.fg
                                    font.family: Theme.Fonts.mono
                                    font.pixelSize: 15
                                }
                            }
                        }
                    }
                }
            }

            // ── light / dark ──
            ModeSplit { Layout.fillWidth: true; opacity: main.land(2) }

            // ── quick switches ──
            RowLayout {
                Layout.fillWidth: true
                spacing: 12
                opacity: main.land(3)
                QuickTile {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    icon: Theme.Controls.dnd ? "\u{F009B}" : "\u{F009A}"
                    title: "Silent"
                    subtitle: Theme.Controls.dnd ? "Popups hidden" : "Off"
                    active: Theme.Controls.dnd
                    accent: Theme.Shizuku.mauve
                    onToggled: Theme.Controls.dnd = !Theme.Controls.dnd
                }
                QuickTile {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    icon: "\u{F0335}"
                    title: "Night light"
                    subtitle: Theme.Controls.nightLight ? "Warmer, 4500K" : "Off"
                    active: Theme.Controls.nightLight
                    accent: Theme.Shizuku.slateBlue
                    onToggled: {
                        const on = !Theme.Controls.nightLight
                        Quickshell.execDetached(on ? ["hyprsunset", "-t", "4500"] : ["pkill", "-x", "hyprsunset"])
                        Theme.Controls.nightLight = on
                    }
                }
            }

            // ── focus, with how long ──
            QuickTile {
                id: focusTile
                Layout.fillWidth: true
                opacity: main.land(4)
                icon: "\u{F051F}"
                title: Theme.Controls.focus ? "Focusing" : "Focus"
                subtitle: Theme.Controls.focus ? "Until " + Qt.formatTime(new Date(Theme.Controls.focusEnd), "h:mm ap") + ", tap to end"
                                               : "Hides the bar and popups"
                active: Theme.Controls.focus
                reserve: Theme.Controls.focus ? 0 : mins.width + 12
                onToggled: { Theme.Controls.close(); Theme.Controls.toggleFocus() }

                Row {
                    id: mins
                    visible: !Theme.Controls.focus
                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    Repeater {
                        model: [15, 25, 50, 90]
                        Item {
                            id: opt
                            required property int modelData
                            readonly property bool on: Theme.Controls.focusMins === modelData
                            width: 44; height: 32
                            Rectangle {
                                anchors { fill: parent; leftMargin: 4; rightMargin: 4 }
                                radius: 5
                                antialiasing: true
                                color: opt.on ? Theme.Shizuku.peach : Theme.Shizuku.alpha(Theme.Shizuku.fg, optMa.containsMouse ? 0.10 : 0)
                                Behavior on color { ColorAnimation { duration: 140 } }
                                transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -0.2 * Theme.Shizuku.cut, 0, 3.2 * Theme.Shizuku.cut, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
                            }
                            Text {
                                anchors.centerIn: parent
                                text: opt.modelData
                                color: opt.on ? Theme.Shizuku.bg : Theme.Shizuku.fgDim
                                font.family: Theme.Fonts.mono
                                font.pixelSize: Theme.Fonts.sizeMd
                                font.weight: Font.Bold
                            }
                            MouseArea { id: optMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Theme.Controls.focusMins = opt.modelData }
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        leftPadding: 4
                        text: "min"
                        color: Theme.Shizuku.muted
                        font.family: Theme.Fonts.family
                        font.pixelSize: Theme.Fonts.sizeSm
                    }
                }
            }

            // ── the rest, quietly ──
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: -2
                Layout.bottomMargin: -4
                spacing: 0
                opacity: main.land(5)
                ShortcutButton { icon: "\u{F0379}"; text: "Displays"; onTapped: Theme.Controls.go("monitors") }
                ShortcutButton { icon: "\u{F0493}"; text: "Settings"; onTapped: { Theme.Controls.close(); Quickshell.execDetached(["qs", "ipc", "call", "settings", "open", "wallpapers"]) } }
                ShortcutButton {
                    icon: "\u{F020A}"; text: "Colour"
                    onTapped: {
                        Theme.Controls.close()
                        Theme.Shots.begin("colour", 420)
                    }
                }
                ShortcutButton { icon: "\u{F024B}"; text: "Dotfiles"; onTapped: { Theme.Controls.close(); Quickshell.execDetached(["code", Quickshell.env("HOME") + "/.config"]) } }
            }
        }
    }
}
