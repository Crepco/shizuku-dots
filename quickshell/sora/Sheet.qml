import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Widgets
import "../" as Theme
import "../inbox"

// The side sheet: switches and levels at the top, timers, and everything that was
// sent to you underneath, by app.
Item {
    id: root
    ColumnLayout {
        anchors { fill: parent; topMargin: 20; bottomMargin: 18; leftMargin: 16; rightMargin: 16 }
        spacing: 12

        // ── who and how long, and the three places to go ──
        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            ColumnLayout {
                Layout.fillWidth: true; Layout.leftMargin: 4
                spacing: 0
                Say { Layout.fillWidth: true; size: 18; font.weight: Font.Bold; text: Qt.formatDate(clock.date, "dddd, d MMM") }
                Say { size: 12; color: Theme.Shizuku.muted; text: "Up " + Theme.SysStats.uptime }
                SystemClock { id: clock; precision: SystemClock.Hours }
            }
            Repeater {
                model: [ { g: "\u{F0E51}", f: () => { Theme.Controls.close(); Theme.Shots.begin("photo", 420) } },
                         { g: "\u{F033E}", f: () => { Theme.Controls.close(); Quickshell.execDetached(["qs", "ipc", "call", "lock", "activate"]) } },
                         { g: "\u{F0493}", f: () => { Theme.Controls.close(); Quickshell.execDetached(["qs", "ipc", "call", "settings", "open", "appearance"]) } } ]
                Tap { required property var modelData; implicitWidth: 38; implicitHeight: 38; fill: Theme.Shizuku.surfaceAlt; onTapped: modelData.f(); Sym { anchors.centerIn: parent; size: 18; text: modelData.g; color: Theme.Shizuku.fgDim } }
            }
        }

        // ── switches ──
        GridLayout {
            Layout.fillWidth: true
            columns: 2; rowSpacing: 8; columnSpacing: 8
            component Flip: Tap {
                id: flip
                property string glyph
                property string name
                property string say
                property bool more: false
                signal opened()
                Layout.fillWidth: true; Layout.preferredWidth: 1
                implicitHeight: 58; radius: on ? 20 : 16
                Behavior on radius { NumberAnimation { duration: 180 } }
                fill: Theme.Shizuku.surfaceAlt
                onHeld: if (more) opened()
                Sym { id: gl; x: 16; anchors.verticalCenter: parent.verticalCenter; size: 21; text: flip.glyph; color: flip.on ? flip.ink : Theme.Shizuku.peach }
                Column {
                    anchors { left: gl.right; leftMargin: 12; right: parent.right; rightMargin: flip.more ? 34 : 10; verticalCenter: parent.verticalCenter }
                    Say { width: parent.width; size: 14; font.weight: Font.DemiBold; text: flip.name; color: flip.ink }
                    Say { width: parent.width; size: 11; text: flip.say; color: flip.on ? Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.75) : Theme.Shizuku.muted; visible: text !== "" }
                }
                Sym {
                    visible: flip.more
                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    size: 19; text: "\u{F0142}"; color: flip.on ? flip.ink : Theme.Shizuku.fgDim
                    MouseArea { anchors { fill: parent; margins: -12 } cursorShape: Qt.PointingHandCursor; onClicked: flip.opened() }
                }
            }
            Flip {
                readonly property bool wired: Theme.Net.netState === "ethernet"
                glyph: wired ? "\u{F0200}" : Theme.Net.radioOn ? "\u{F0928}" : "\u{F092E}"
                name: wired ? "Wired" : "Wi-Fi"
                say: !Theme.Net.radioOn && !wired ? "Off" : Theme.Net.netState === "wifi" ? Theme.Net.ssid : wired ? "Connected" : "Not connected"
                on: Theme.Net.radioOn || wired
                more: true
                onTapped: Theme.Net.setRadio(!Theme.Net.radioOn)
                onOpened: Theme.Controls.show("wifi")
            }
            Flip {
                readonly property var bt: Bluetooth.defaultAdapter
                readonly property var linked: (bt?.devices?.values ?? []).filter(d => d.connected)
                glyph: !bt?.enabled ? "\u{F00B2}" : linked.length ? "\u{F00B1}" : "\u{F00AF}"
                name: "Bluetooth"
                say: !bt ? "Unavailable" : !bt.enabled ? "Off" : linked.length ? linked.map(d => d.name).join(", ") : "Nothing connected"
                on: bt?.enabled ?? false
                more: true
                onTapped: if (bt) bt.enabled = !bt.enabled
                onOpened: Theme.Controls.show("bluetooth")
            }
            Flip { glyph: Theme.Controls.dnd ? "\u{F009B}" : "\u{F009A}"; name: "Silent"; say: Theme.Controls.dnd ? "Popups are off" : "Off"; on: Theme.Controls.dnd; onTapped: Theme.Controls.dnd = !Theme.Controls.dnd }
            Flip {
                glyph: "\u{F0335}"; name: "Night light"; say: Theme.Controls.nightLight ? "Warmer" : "Off"; on: Theme.Controls.nightLight
                onTapped: {
                    const now = !Theme.Controls.nightLight
                    Quickshell.execDetached(now ? ["hyprsunset", "-t", "4500"] : ["pkill", "-x", "hyprsunset"])
                    Theme.Controls.nightLight = now
                }
                Process { running: true; command: ["pgrep", "-x", "hyprsunset"]; onExited: c => Theme.Controls.nightLight = c === 0 }
            }
            Flip { glyph: Theme.Shizuku.light ? "\u{F0599}" : "\u{F0594}"; name: Theme.Shizuku.light ? "Light" : "Dark"; say: "Tap to change"; onTapped: { Theme.Controls.close(); Theme.Shizuku.setMode("toggle") } }
            Flip { glyph: "\u{F051F}"; name: "Focus"; say: Theme.Controls.focusMins + " minutes, frame away"; onTapped: { Theme.Controls.close(); Theme.Controls.toggleFocus() } }
        }

        // ── levels ──
        component Level: Item {
            id: lv
            property real value: 0
            property string glyph
            property color tone: Theme.Shizuku.peach
            signal moved(real v)
            signal iconTapped()
            Layout.fillWidth: true
            implicitHeight: 40
            Rectangle {
                anchors.fill: parent; radius: 14; color: Theme.Shizuku.surfaceAlt
                Rectangle {
                    width: 44 + (parent.width - 44) * Math.max(0, Math.min(1, lv.value)); height: parent.height; radius: 14
                    color: lv.tone
                    Behavior on width { enabled: !drag.pressed; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                    Say { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } visible: lv.value > 0.18; size: 12; font.weight: Font.Bold; color: Theme.Shizuku.bg; text: Math.round(lv.value * 100) }
                }
                Sym { x: 0; width: 44; height: parent.height; size: 18; text: lv.glyph; color: Theme.Shizuku.bg }
            }
            Theme.WheelSteps { id: fine; unit: 24 }
            MouseArea {
                id: drag
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                property bool slid: false
                function put(e) { lv.moved(Math.max(0, Math.min(1, (e.x - 22) / (width - 44)))) }
                onPressed: e => { slid = e.x > 44; if (slid) put(e) }
                onPositionChanged: e => { if (pressed) { slid = true; put(e) } }
                onReleased: if (!slid) lv.iconTapped()
                onWheel: e => { const n = fine.take(e); if (n) lv.moved(Math.max(0, Math.min(1, lv.value + n / 100))) }
            }
        }
        Level {
            readonly property var a: Theme.OsdState.sink?.audio ?? null
            value: a?.muted ? 0 : a?.volume ?? 0
            glyph: a?.muted ? "\u{F075F}" : "\u{F057E}"
            onMoved: v => { if (a) { a.muted = false; a.volume = v } }
            onIconTapped: if (a) a.muted = !a.muted
        }
        Level { value: Theme.Brightness.percent / 100; glyph: "\u{F00E0}"; tone: Theme.Shizuku.cream; onMoved: v => Theme.Brightness.setPercent(v * 100) }

        TimerStrip { Layout.fillWidth: true }

        // ── what came in ──
        RowLayout {
            Layout.fillWidth: true; Layout.topMargin: 4; Layout.leftMargin: 4
            visible: Theme.Notifs.count > 0
            Say { Layout.fillWidth: true; size: 14; font.weight: Font.Bold; text: Theme.Notifs.count === 1 ? "One notification" : Theme.Notifs.count + " notifications" }
            Tap { implicitWidth: 66; implicitHeight: 28; radius: 9; onTapped: Theme.Notifs.clear(); Say { anchors.centerIn: parent; size: 12; font.weight: Font.DemiBold; color: Theme.Shizuku.peach; text: "Clear" } }
        }
        Flickable {
            Layout.fillWidth: true; Layout.fillHeight: true
            contentHeight: feed.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Column {
                id: feed
                width: parent.width
                spacing: 8
                Repeater {
                    model: Theme.Notifs.groups
                    Panel {
                        id: grp
                        required property var modelData
                        property bool all: false
                        width: feed.width
                        height: rows.height + 24
                        clip: true
                        Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                        ClippingRectangle {
                            x: 12; y: 12; width: 34; height: 34; radius: 17; color: Theme.Shizuku.surface
                            IconImage { anchors.centerIn: parent; implicitSize: 20; visible: grp.modelData.icon !== ""; source: grp.modelData.icon }
                            Sym { anchors.centerIn: parent; visible: grp.modelData.icon === ""; size: 16; text: grp.modelData.glyph || "\u{F009A}"; color: Theme.Shizuku.peach }
                        }
                        Column {
                            id: rows
                            x: 58; y: 12; width: parent.width - 72
                            spacing: 6
                            Item {
                                width: parent.width; height: 16
                                Say { size: 12; color: Theme.Shizuku.muted; text: grp.modelData.app + (grp.modelData.items.length > 1 ? ", " + grp.modelData.items.length : "") }
                                Sym {
                                    visible: grp.modelData.items.length > 2
                                    anchors { right: parent.right; rightMargin: 22 } size: 17; text: "\u{F0140}"; color: Theme.Shizuku.fgDim; rotation: grp.all ? 180 : 0
                                    MouseArea { anchors { fill: parent; margins: -6 } cursorShape: Qt.PointingHandCursor; onClicked: grp.all = !grp.all }
                                }
                                Sym { anchors.right: parent.right; size: 14; text: "\u{F0156}"; color: Theme.Shizuku.fgDim
                                    MouseArea { anchors { fill: parent; margins: -6 } cursorShape: Qt.PointingHandCursor; onClicked: Theme.Notifs.removeApp(grp.modelData.app) } }
                            }
                            Repeater {
                                model: grp.all ? grp.modelData.items : grp.modelData.items.slice(0, 2)
                                Column {
                                    required property var modelData
                                    width: rows.width
                                    Item { width: parent.width; height: 18
                                        Say { width: parent.width - 34; size: 13; font.weight: Font.DemiBold; textFormat: Text.PlainText; text: modelData.summary }
                                        Say { anchors.right: parent.right; size: 11; color: Theme.Shizuku.muted; text: Theme.Notifs.ago(modelData.time) } }
                                    Say { width: parent.width; size: 12; color: Theme.Shizuku.fgDim; textFormat: Text.PlainText; text: Theme.Notifs.words(modelData.body); visible: text !== ""; wrapMode: Text.WordWrap; maximumLineCount: grp.all ? 6 : 2 }
                                }
                            }
                        }
                    }
                }
            }
            Column {
                visible: Theme.Notifs.count === 0
                anchors.horizontalCenter: parent.horizontalCenter
                y: Math.max(20, (parent.height - height) / 2)
                spacing: 12
                Theme.Dancer { anchors.horizontalCenter: parent.horizontalCenter; who: Theme.Crew.walker(3); size: 120 }
                Say { anchors.horizontalCenter: parent.horizontalCenter; size: 13; color: Theme.Shizuku.muted; text: Theme.Controls.dnd ? "Popups are off. Whatever comes in lands here." : "Nothing new" }
            }
        }
    }
}
