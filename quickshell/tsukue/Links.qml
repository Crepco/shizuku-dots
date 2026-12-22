import QtQuick
import Quickshell
import Quickshell.Bluetooth
import "../" as Theme
import "../sora"
import "../controls/bt.js" as Bt

// Networks or headphones, as one flat list: what is connected first. Press to
// connect; press what is connected (or right-click what is known) for more.
Item {
    id: root
    required property var desk
    property bool blue: false
    implicitHeight: 32 + Math.max(34, Math.min(400, list.contentHeight))

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool on: blue ? adapter?.enabled ?? false : Theme.Net.radioOn
    property string opened: ""          // the row that shows more
    onOpenedChanged: desk.typing = !blue && opened !== "" && !(byId[opened]?.known ?? true)
    Component.onCompleted: {
        if (blue) { if (on) adapter.discovering = true }
        else { Theme.Net.listNetworks(); if (Theme.Net.radioOn) Theme.Net.rescan() }
    }
    Component.onDestruction: { if (blue && adapter?.discovering) adapter.discovering = false; desk.typing = false }
    function flip() { blue ? adapter && (adapter.enabled = !adapter.enabled, adapter.enabled && later.start()) : Theme.Net.setRadio(!Theme.Net.radioOn) }
    Timer { id: later; interval: 800; onTriggered: if (root.on) root.adapter.discovering = true }

    // ── one shape for both kinds ──
    // some devices leave several old pairings under one name: the connected one speaks for them
    readonly property var devices: {
        if (!blue || !on) return []
        const seen = {}
        return (adapter.devices?.values ?? []).filter(d => d.paired || d.connected || d.deviceName)
            .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || a.name.localeCompare(b.name))
            .filter(d => seen[d.name] ? false : (seen[d.name] = true))
    }
    readonly property var rows: {
        if (!on) return []
        if (blue) return devices.map(d => ({ id: d.address, name: d.name, dev: d, active: d.connected, known: d.paired, secured: false, glyph: Bt.glyph(d),
            say: d.pairing || pairing === d.address ? "Pairing…" : d.state === BluetoothDeviceState.Connecting ? "Connecting…" : d.state === BluetoothDeviceState.Disconnecting ? "Leaving…"
               : d.connected && d.batteryAvailable ? Math.round(d.battery * 100) + "%" : "" }))
        return Theme.Net.networks.map(n => ({ id: n.ssid, name: n.ssid, net: n, active: n.active, known: n.known, secured: n.secured, glyph: Theme.Net.signalIcon(n.signal),
            say: Theme.Net.connecting === n.ssid ? "Connecting…" : Theme.Net.failed === n.ssid ? (n.secured && !n.known ? "Wrong password?" : "No luck") : "" }))
    }
    readonly property var byId: { const m = {}; for (const r of rows) m[r.id] = r; return m }
    ScriptModel { id: ids; values: root.rows.map(r => r.id) }

    // pairing: trust it and connect once it says yes
    property string pairing: ""
    readonly property var pairDev: devices.find(d => d.address === pairing) ?? null
    Connections {
        target: root.pairDev
        function onPairedChanged() { const d = root.pairDev; if (d?.paired) { d.trusted = true; if (!d.connected) d.connect(); root.pairing = "" } }
        function onPairingChanged() { const d = root.pairDev; if (d && !d.pairing && !d.paired) root.pairing = "" }
    }
    function press(r) {
        if (blue) {
            const d = r.dev
            if (d.connected) { opened = opened === r.id ? "" : r.id; return }
            if (adapter.discovering) adapter.discovering = false      // a scan alongside makes audio slow to come up
            opened = ""
            if (d.paired) d.connect(); else { pairing = d.address; d.pair() }
        } else {
            if (Theme.Net.connecting) return
            if (r.active || (r.secured && !r.known)) opened = opened === r.id ? "" : r.id
            else { opened = ""; Theme.Net.connect(r.net) }
        }
    }
    function leave(r) { opened = ""; blue ? r.dev.disconnect() : Theme.Net.disconnect(r.id) }
    function forget(r) { opened = ""; blue ? r.dev.forget() : Theme.Net.forget(r.id) }

    // ── the top line ──
    Tap {
        x: 14; y: -2; width: tl.implicitWidth + 34; height: 27; radius: 7
        onTapped: Theme.Controls.close()
        Say { id: tl; x: 8; anchors.verticalCenter: parent.verticalCenter; size: 14; color: Theme.Shizuku.muted; text: root.blue ? "Bluetooth" : "Wi-Fi" }
        Sym { anchors { left: tl.right; leftMargin: 6; verticalCenter: parent.verticalCenter } size: 14; text: "\u{F0156}"; color: Theme.Shizuku.muted; opacity: parent.hot ? 1 : 0.6 }
    }
    Tap {
        x: 206; y: -3; width: 28; height: 28; radius: 7
        visible: root.on
        onTapped: root.blue ? root.adapter.discovering = !root.adapter.discovering : Theme.Net.rescan()
        readonly property bool busy: root.blue ? root.adapter?.discovering ?? false : Theme.Net.scanning
        Sym { anchors.centerIn: parent; size: 16; text: "\u{F0450}"; color: parent.busy ? Theme.Shizuku.peach : Theme.Shizuku.fgDim; RotationAnimator on rotation { running: root.on && (root.blue ? root.adapter?.discovering ?? false : Theme.Net.scanning); from: 0; to: 360; duration: 1100; loops: Animation.Infinite } }
    }
    Tap {
        x: 236; y: -3; width: 28; height: 28; radius: 7
        onTapped: { Theme.Controls.close(); Quickshell.execDetached(["qs", "ipc", "call", "settings", "open", root.blue ? "bluetooth" : "network"]) }
        Sym { anchors.centerIn: parent; size: 16; text: "\u{F0493}"; color: Theme.Shizuku.fgDim }
    }
    Flick { x: 270; y: 1; on: root.on; onFlipped: root.flip() }

    ListView {
        id: list
        y: 32; width: parent.width; height: Math.max(0, parent.height - y)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: ids
        displaced: Transition { NumberAnimation { property: "y"; duration: 200; easing.type: Easing.OutCubic } }
        move: Transition { NumberAnimation { property: "y"; duration: 200; easing.type: Easing.OutCubic } }
        delegate: Item {
            id: row
            required property string modelData
            readonly property var r: root.byId[modelData] ?? ({ id: modelData, name: modelData, active: false, known: false, secured: false, glyph: "", say: "" })
            readonly property bool open: root.opened === modelData
            readonly property bool asks: !root.blue && r.secured && !r.known && !r.active
            width: list.width; height: open ? 82 : 40
            Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            clip: true
            Rectangle { x: 16; width: 292; height: parent.height - 2; radius: 10; color: Theme.Shizuku.alpha(Theme.Shizuku.fg, row.r.active ? 0.08 : ma.containsMouse || row.open ? 0.05 : 0); Behavior on color { ColorAnimation { duration: 130 } } }
            Sym { x: 24; width: 22; height: 38; size: 18; text: row.r.glyph; color: row.r.active ? Theme.Shizuku.peach : Theme.Shizuku.fgDim }
            Say { x: 56; width: 236 - (st.visible ? st.implicitWidth + 12 : 0) - (lock.visible ? 26 : 0); height: 38; verticalAlignment: Text.AlignVCenter; size: 14; textFormat: Text.PlainText; color: row.r.active ? Theme.Shizuku.fg : Theme.Shizuku.fgDim; text: row.r.name }
            Say { id: st; anchors { right: parent.right; rightMargin: lock.visible ? 48 : 28 } height: 38; verticalAlignment: Text.AlignVCenter; visible: text !== ""; size: 13; font.weight: Font.Normal; color: !root.blue && Theme.Net.failed === row.modelData ? Theme.Shizuku.mauve : Theme.Shizuku.muted; text: row.r.say }
            Sym { id: lock; x: 282; height: 38; visible: row.asks; size: 14; text: "\u{F033E}"; color: Theme.Shizuku.muted }
            Rectangle { x: 286; y: 16; width: 7; height: 7; radius: 3.5; visible: row.r.active && row.r.say === ""; color: Theme.Shizuku.peach }
            MouseArea { id: ma; width: parent.width; height: 38; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: e => e.button === Qt.RightButton && row.r.known ? root.opened = row.open ? "" : row.modelData : root.press(row.r) }

            // what more there is: a password to type, or ways to let go
            Loader {
                y: 41; x: 26; width: 272; height: 32
                active: row.open
                sourceComponent: row.asks ? askC : moreC
            }
            Component {
                id: moreC
                Row {
                    spacing: 6
                    component Do: Tap { property string say; width: dl.implicitWidth + 24; height: 31; radius: 7; fill: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.07); Say { id: dl; anchors.centerIn: parent; size: 13; text: parent.say } }
                    Do { visible: row.r.active; say: "Disconnect"; onTapped: root.leave(row.r) }
                    Do { visible: row.r.known || root.blue; say: "Forget"; onTapped: root.forget(row.r) }
                }
            }
            Component {
                id: askC
                Rectangle {
                    radius: 7; color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.45)
                    border.width: 1.5; border.color: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.8)
                    TextInput {
                        id: pw
                        property bool plain: false
                        anchors { left: parent.left; right: eye.left; leftMargin: 11; rightMargin: 6; verticalCenter: parent.verticalCenter }
                        clip: true
                        echoMode: plain ? TextInput.Normal : TextInput.Password
                        passwordCharacter: "•"
                        color: Theme.Shizuku.fg; selectionColor: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.4)
                        font.family: Theme.Fonts.family; font.pixelSize: 14
                        Component.onCompleted: Qt.callLater(forceActiveFocus)
                        onAccepted: if (text.length >= 8) { Theme.Net.connect(row.r.net, text); root.opened = "" }
                        Keys.onEscapePressed: root.opened = ""
                        Say { anchors.verticalCenter: parent.verticalCenter; visible: parent.text === ""; size: 14; font.weight: Font.Normal; color: Theme.Shizuku.muted; text: "Password" }
                    }
                    Tap { id: eye; anchors { right: parent.right; rightMargin: 3; verticalCenter: parent.verticalCenter } width: 28; height: 26; radius: 6; onTapped: { pw.plain = !pw.plain; pw.forceActiveFocus() } Sym { anchors.centerIn: parent; size: 16; text: pw.plain ? "\u{F0209}" : "\u{F0208}"; color: Theme.Shizuku.fgDim } }
                }
            }
        }
    }
    Say { visible: list.count === 0; x: 22; y: 34; size: 14; color: Theme.Shizuku.fgDim; text: !root.on ? "Off" : root.blue ? "Looking for devices…" : "Looking for networks…" }
}
