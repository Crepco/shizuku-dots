import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import "../" as Theme
import "../sora"

// The pages that take the place of today's list: levels and switches, networks,
// headphones, the month, the week's weather, the machine, the inbox, the words of
// the song, and the way out. `want` is how tall the one on show would like to be.
Item {
    id: root
    required property var desk
    property string name: ""
    readonly property real want: hold.item?.implicitHeight ?? 200
    property string last: ""
    onNameChanged: if (name !== "") last = name
    visible: opacity > 0
    opacity: name !== "" ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 140 } }

    readonly property var made: ({ adjust: adjustC, wifi: wifiC, bluetooth: blueC, battery: batC, month: monthC, sky: skyC, machine: machineC, media: mediaC, inbox: inboxC, power: powerC })
    Loader {
        id: hold
        width: parent.width
        active: root.name !== "" || root.opacity > 0
        sourceComponent: root.made[root.last] ?? null
        height: root.height
    }

    // a title, a word to press at the right, and what is underneath
    component Page: Item {
        id: page
        property string title
        property string side: ""
        property bool pressable: true
        property int tall: 200
        default property alias inner: box.data
        signal sided()
        implicitHeight: tall + 32
        Tap {
            x: 14; y: -2; width: tl.implicitWidth + 34; height: 27; radius: 7
            onTapped: Theme.Controls.close()
            Say { id: tl; x: 8; anchors.verticalCenter: parent.verticalCenter; size: 14; color: Theme.Shizuku.muted; text: page.title }
            Sym { anchors { left: tl.right; leftMargin: 6; verticalCenter: parent.verticalCenter } size: 14; text: "\u{F0156}"; color: Theme.Shizuku.muted; opacity: parent.hot ? 1 : 0.6 }
        }
        Tap {
            visible: page.side !== ""
            enabled: page.pressable
            anchors { right: parent.right; rightMargin: 16 } y: -2; width: sd.implicitWidth + 16; height: 27; radius: 7
            onTapped: page.sided()
            Say { id: sd; anchors.centerIn: parent; size: 14; color: page.pressable ? Theme.Shizuku.peach : Theme.Shizuku.muted; text: page.side }
        }
        Item { id: box; y: 32; width: parent.width; height: Math.max(0, page.height - 32) }
    }
    component Num: Say { font.features: ({ tnum: 1 }) }

    // ── levels and switches ──
    component Tube: Rectangle {
        id: tube
        property real value: 0
        property string glyph
        property color tone: Theme.Shizuku.peach
        signal moved(real v)
        signal pressedIcon()
        width: 42; height: 166; radius: 10
        color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.07)
        clip: true
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: Math.max(tube.value > 0 ? 6 : 0, parent.height * tube.value); radius: tube.value > 0.97 ? 10 : 3; bottomLeftRadius: 10; bottomRightRadius: 10; color: tube.tone; Behavior on height { enabled: !drag.pressed; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } } }
        Num { anchors.horizontalCenter: parent.horizontalCenter; y: 10; size: 13; text: Math.round(tube.value * 100); color: tube.value > 0.9 ? Theme.Shizuku.bg : Theme.Shizuku.fgDim }
        Sym { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 11 } size: 18; text: tube.glyph; color: tube.value > 0.13 ? Theme.Shizuku.bg : Theme.Shizuku.fgDim }
        Theme.WheelSteps { id: fine; unit: 24 }
        MouseArea {
            id: drag
            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
            property bool slid: false
            function put(e) { tube.moved(Math.max(0, Math.min(1, 1 - (e.y - 4) / (height - 8)))) }
            onPressed: e => { slid = e.y < height - 38; if (slid) put(e) }
            onPositionChanged: e => { if (pressed) { slid = true; put(e) } }
            onReleased: if (!slid) tube.pressedIcon()
            onWheel: e => { const n = fine.take(e); if (n) tube.moved(Math.max(0, Math.min(1, tube.value + n / 100))) }
        }
    }
    component Flip: Item {
        id: flip
        property string glyph
        property string say
        property bool on: false
        property bool more: false
        signal flipped()
        signal opened()
        width: 192; height: 38
        Tap {
            anchors.fill: parent; radius: 9
            onTapped: flip.more ? flip.opened() : flip.flipped()
            Sym { x: 8; width: 20; anchors.verticalCenter: parent.verticalCenter; size: 18; text: flip.glyph; color: flip.on ? Theme.Shizuku.peach : Theme.Shizuku.muted }
            Say { x: 37; width: 112; anchors.verticalCenter: parent.verticalCenter; size: 14; color: flip.on ? Theme.Shizuku.fg : Theme.Shizuku.fgDim; text: flip.say }
        }
        Flick { anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } on: flip.on; onFlipped: flip.flipped() }
    }
    Component {
        id: adjustC
        Page {
            title: "Controls"
            readonly property var tray: SystemTray.items.values
            tall: 168 + 14 + 40 + (tray.length ? 48 : 0)
            Row {
                x: 16; spacing: 8
                Tube {
                    readonly property var a: Theme.OsdState.sink?.audio ?? null
                    value: a?.muted ? 0 : a?.volume ?? 0
                    glyph: a?.muted ? "\u{F075F}" : "\u{F057E}"
                    onMoved: v => { if (a) { a.muted = false; a.volume = v } }
                    onPressedIcon: if (a) a.muted = !a.muted
                }
                Tube { value: Theme.Brightness.percent / 100; glyph: "\u{F00E0}"; tone: Theme.Shizuku.cream; onMoved: v => Theme.Brightness.setPercent(Math.max(1, v * 100)) }
                Column {
                    spacing: 4.6
                    Flip {
                        readonly property bool wired: Theme.Net.netState === "ethernet"
                        glyph: wired ? "\u{F0200}" : Theme.Net.radioOn ? "\u{F0928}" : "\u{F092E}"
                        say: wired ? "Wired" : !Theme.Net.radioOn ? "Wi-Fi" : Theme.Net.ssid || "Not connected"
                        on: Theme.Net.radioOn; more: true
                        onFlipped: Theme.Net.setRadio(!Theme.Net.radioOn)
                        onOpened: Theme.Controls.show("wifi")
                    }
                    Flip {
                        readonly property var bt: Bluetooth.defaultAdapter
                        readonly property var linked: (bt?.devices?.values ?? []).filter(d => d.connected)
                        glyph: !bt?.enabled ? "\u{F00B2}" : linked.length ? "\u{F00B1}" : "\u{F00AF}"
                        say: linked.length ? linked[0].name : "Bluetooth"
                        on: bt?.enabled ?? false; more: true
                        onFlipped: if (bt) bt.enabled = !bt.enabled
                        onOpened: Theme.Controls.show("bluetooth")
                    }
                    Flip { glyph: Theme.Controls.dnd ? "\u{F009B}" : "\u{F009A}"; say: "Silent"; on: Theme.Controls.dnd; onFlipped: Theme.Controls.dnd = !Theme.Controls.dnd }
                    Flip {
                        glyph: "\u{F0335}"; say: "Night light"; on: Theme.Controls.nightLight
                        onFlipped: { const now = !Theme.Controls.nightLight; Quickshell.execDetached(now ? ["hyprsunset", "-t", "4500"] : ["pkill", "-x", "hyprsunset"]); Theme.Controls.nightLight = now }
                    }
                }
            }
            // places to go
            Row {
                x: 16; y: 180
                Repeater {
                    model: [ [Theme.Shizuku.light ? "\u{F0594}" : "\u{F0599}", "Light or dark", () => Theme.Shizuku.setMode("toggle")],
                             ["\u{F051B}", "Focus", () => { Theme.Controls.close(); Theme.Controls.toggleFocus() }],
                             ["\u{F0E51}", "Screenshot", () => { Theme.Controls.close(); Theme.Shots.begin("photo", 260) }],
                             ["\u{F04C5}", "Machine", () => Theme.Controls.show("performance")],
                             ["\u{F033E}", "Lock", () => { Theme.Controls.close(); Quickshell.execDetached(["qs", "ipc", "call", "lock", "activate"]) }],
                             ["\u{F0493}", "Settings", () => Quickshell.execDetached(["qs", "ipc", "call", "settings", "open", "appearance"])] ]
                    Tap { required property var modelData; width: 292 / 6; height: 40; radius: 10; onTapped: modelData[2](); Sym { anchors.centerIn: parent; size: 19; text: parent.modelData[0]; color: parent.hot ? Theme.Shizuku.peach : Theme.Shizuku.fgDim } }
                }
            }
            // apps that live in the background; press for the window, right click for their menu
            Row {
                visible: parent.parent.tray.length > 0
                x: 16; y: 228
                Repeater {
                    model: SystemTray.items
                    Tap {
                        id: ico
                        required property var modelData
                        width: 292 / 6; height: 40; radius: 10
                        onTapped: modelData.onlyMenu ? menu.open() : modelData.activate()
                        onHeld: if (modelData.hasMenu) menu.open()
                        QsMenuAnchor { id: menu; menu: ico.modelData.menu; anchor.item: ico; anchor.edges: Edges.Top | Edges.Left; anchor.gravity: Edges.Top | Edges.Left }
                        IconImage { anchors.centerIn: parent; implicitSize: 19; source: ico.modelData.icon }
                    }
                }
            }
        }
    }

    // ── networks and headphones ──
    Component { id: wifiC; Links { desk: root.desk } }
    Component { id: blueC; Links { desk: root.desk; blue: true } }

    // ── charge ──
    Component {
        id: batC
        Page {
            id: bat
            title: "Battery"
            readonly property var dev: UPower.displayDevice
            readonly property bool charging: dev?.state === UPowerDeviceState.Charging
            function span(s) { const h = Math.floor(s / 3600), m = Math.round(s % 3600 / 60); return h ? h + " h " + m + " min" : m + " min" }
            tall: 112
            Num { id: pct; x: 21; y: -6; size: 40; font.weight: Font.Medium; font.letterSpacing: -1; text: Math.round((bat.dev?.percentage ?? 0) * 100) }
            Say { anchors { left: pct.right; leftMargin: 5; baseline: pct.baseline } size: 15; color: Theme.Shizuku.muted; text: "%" }
            Column {
                anchors { right: parent.right; rightMargin: 24 } y: 4
                Say { anchors.right: parent.right; size: 14; text: bat.charging ? "Charging" : UPower.onBattery ? "On battery" : "Plugged in" }
                Say { anchors.right: parent.right; size: 14; color: Theme.Shizuku.muted; visible: text !== ""; text: bat.charging && bat.dev.timeToFull > 0 ? bat.span(bat.dev.timeToFull) + " to go" : UPower.onBattery && bat.dev?.timeToEmpty > 0 ? bat.span(bat.dev.timeToEmpty) + " left" : "" }
            }
            Rectangle { x: 22; y: 48; width: 280; height: 6; radius: 2; color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.09); Rectangle { height: parent.height; radius: 2; width: parent.width * (bat.dev?.percentage ?? 0); color: UPower.onBattery ? Theme.Shizuku.peach : Theme.Shizuku.sage } }
            Flip { x: 14; y: 68; width: 296; glyph: "\u{F032A}"; say: "Battery saver"; on: Theme.Prefs.saver; onFlipped: Theme.Prefs.setSaver(!Theme.Prefs.saver) }
        }
    }

    // ── the month, and the next hours ──
    component Hours: Row {
        x: 16
        Repeater {
            model: Theme.Weather.hours.filter((h, i) => i > 0 && i % 3 === 0).slice(0, 6)
            Column {
                required property var modelData
                width: 292 / 6; spacing: 3
                Say { anchors.horizontalCenter: parent.horizontalCenter; size: 12; font.weight: Font.Normal; color: Theme.Shizuku.muted; text: Theme.Weather.hourName(modelData.date) }
                Sym { anchors.horizontalCenter: parent.horizontalCenter; size: 20; text: Theme.Weather.glyph(modelData.code, modelData.day); color: modelData.rain >= 50 ? Theme.Shizuku.slateBlue : Theme.Shizuku.cream }
                Num { anchors.horizontalCenter: parent.horizontalCenter; size: 13; color: Theme.Shizuku.fgDim; text: Math.round(modelData.temp) + "°" }
            }
        }
    }
    Component {
        id: monthC
        Page {
            id: month
            property int off: 0
            readonly property date first: { const d = new Date(Theme.Notifs.now); return new Date(d.getFullYear(), d.getMonth() + off, 1) }
            readonly property int lead: first.getDay()
            readonly property int days: new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate()
            readonly property int rows: Math.ceil((lead + days) / 7)
            readonly property var today: new Date(Theme.Notifs.now)
            title: Qt.formatDate(first, first.getFullYear() === today.getFullYear() ? "MMMM" : "MMMM yyyy")
            tall: 24 + rows * 33 + (Theme.Weather.ready ? 82 : 0)
            Row {
                parent: month; anchors { right: parent.right; rightMargin: 16 } y: -3
                Tap { visible: month.off !== 0; width: 56; height: 28; radius: 7; onTapped: month.off = 0; Say { anchors.centerIn: parent; size: 14; color: Theme.Shizuku.peach; text: "Today" } }
                Tap { width: 30; height: 28; radius: 7; onTapped: month.off--; Sym { anchors.centerIn: parent; size: 18; text: "\u{F0141}"; color: Theme.Shizuku.fgDim } }
                Tap { width: 30; height: 28; radius: 7; onTapped: month.off++; Sym { anchors.centerIn: parent; size: 18; text: "\u{F0142}"; color: Theme.Shizuku.fgDim } }
            }
            Repeater { model: ["S", "M", "T", "W", "T", "F", "S"]; Say { required property string modelData; required property int index; x: 16 + index * 292 / 7; width: 292 / 7; horizontalAlignment: Text.AlignHCenter; size: 12; font.weight: Font.Normal; color: Theme.Shizuku.muted; text: modelData } }
            Grid {
                x: 16; y: 22; columns: 7
                Repeater {
                    model: month.rows * 7
                    Item {
                        required property int index
                        readonly property int d: index - month.lead + 1
                        readonly property bool on: month.off === 0 && d === month.today.getDate()
                        width: 292 / 7; height: 33
                        Rectangle { anchors.centerIn: parent; width: 32; height: 28; radius: 8; color: Theme.Shizuku.peach; visible: parent.on }
                        Num { anchors.centerIn: parent; visible: parent.d > 0 && parent.d <= month.days; size: 14; font.weight: parent.on ? Font.DemiBold : Font.Normal; text: parent.d; color: parent.on ? Theme.Shizuku.bg : parent.index % 7 === 0 ? Theme.Shizuku.muted : Theme.Shizuku.fg }
                    }
                }
            }
            Hours { y: 24 + month.rows * 33 + 14; visible: Theme.Weather.ready }
        }
    }

    // ── the week ──
    Component {
        id: skyC
        Page {
            id: sky
            readonly property var w: Theme.Weather
            readonly property real lo: Math.min(...w.days.map(d => d.lo))
            readonly property real hi: Math.max(...w.days.map(d => d.hi))
            title: w.city
            side: w.ready ? w.outlook : "No answer yet"; pressable: false
            tall: w.ready ? 88 + w.days.length * 31 : 30
            Hours { visible: sky.w.ready }
            Repeater {
                model: sky.w.days
                Item {
                    id: day
                    required property var modelData
                    required property int index
                    y: 84 + index * 31; width: 324; height: 31
                    Say { x: 22; anchors.verticalCenter: parent.verticalCenter; size: 14; color: day.index ? Theme.Shizuku.fgDim : Theme.Shizuku.fg; text: day.index ? Qt.formatDate(day.modelData.date, "ddd") : "Today" }
                    Sym { x: 78; width: 24; anchors.verticalCenter: parent.verticalCenter; size: 18; text: sky.w.glyph(day.modelData.code, true); color: day.modelData.rain >= 50 ? Theme.Shizuku.slateBlue : Theme.Shizuku.cream }
                    Num { x: 116; width: 30; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; size: 14; color: Theme.Shizuku.muted; text: Math.round(day.modelData.lo) + "°" }
                    Rectangle {
                        x: 158; width: 100; height: 5; radius: 2; anchors.verticalCenter: parent.verticalCenter
                        color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.08)
                        readonly property real span: Math.max(1, sky.hi - sky.lo)
                        Rectangle { height: 5; radius: 2; x: parent.width * (day.modelData.lo - sky.lo) / parent.span; width: Math.max(5, parent.width * (day.modelData.hi - day.modelData.lo) / parent.span); color: Theme.Shizuku.cream; opacity: 0.85 }
                    }
                    Num { x: 268; width: 34; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; size: 14; text: Math.round(day.modelData.hi) + "°" }
                }
            }
        }
    }

    // ── the machine ──
    Component {
        id: machineC
        Page {
            id: mac
            readonly property var s: Theme.SysStats
            Component.onCompleted: s.watchApps = true
            Component.onDestruction: s.watchApps = false
            title: "Machine"
            side: "Up " + s.uptime; pressable: false
            tall: 4 * 34 + 14 + 5 * 27
            Repeater {
                model: [["Processor", mac.s.cpu / 100, Math.round(mac.s.cpu) + "%"], ["Memory", mac.s.mem / 100, mac.s.memUsed.toFixed(1) + " GB"], ["Storage", mac.s.disk / 100, Math.round(mac.s.diskTotal - mac.s.diskUsed) + " GB free"], ["Heat", mac.s.temp / 100, Math.round(mac.s.temp) + "°"]]
                Item {
                    required property var modelData
                    required property int index
                    y: index * 34; width: 324; height: 34
                    Say { x: 22; size: 14; color: Theme.Shizuku.fgDim; text: modelData[0] }
                    Num { anchors { right: parent.right; rightMargin: 24 } size: 14; text: modelData[2] }
                    Rectangle { x: 22; y: 22; width: 280; height: 4; radius: 2; color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.09); Rectangle { height: 4; radius: 2; width: parent.width * Math.max(0.01, Math.min(1, modelData[1])); color: modelData[1] > 0.85 ? Theme.Shizuku.mauve : Theme.Shizuku.peach; Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } } } }
                }
            }
            Repeater {
                model: mac.s.apps.slice(0, 5)
                Item {
                    required property var modelData
                    required property int index
                    y: 4 * 34 + 12 + index * 27; width: 324; height: 27
                    Say { x: 22; width: 160; size: 14; color: Theme.Shizuku.fgDim; textFormat: Text.PlainText; text: modelData.name }
                    Num { x: 176; width: 50; horizontalAlignment: Text.AlignRight; size: 14; color: Theme.Shizuku.muted; text: Math.round(modelData.cpu) + "%" }
                    Num { anchors { right: parent.right; rightMargin: 24 } size: 14; color: Theme.Shizuku.muted; text: modelData.gib.toFixed(1) + " GB" }
                }
            }
        }
    }

    // ── the words of the song ──
    Component {
        id: mediaC
        Page {
            id: med
            Component.onCompleted: Theme.Lyrics.tab = true
            Component.onDestruction: Theme.Lyrics.tab = false
            title: Theme.Media.player ? Theme.Media.album || "Playing" : "Nothing playing"
            side: Theme.Media.players.length > 1 ? Theme.Media.player.identity : ""
            onSided: { const l = Theme.Media.players, i = l.indexOf(Theme.Media.player); Theme.Media.chosenId = l[(i + 1) % l.length].identity }
            tall: Theme.Lyrics.have ? 214 : 28
            Say { visible: !Theme.Lyrics.have; x: 22; size: 14; color: Theme.Shizuku.fgDim; text: Theme.Lyrics.loading ? "Looking for the words…" : "No words for this one" }
            ListView {
                x: 22; width: 280; height: parent.height
                visible: Theme.Lyrics.have
                clip: true
                model: visible ? Theme.Lyrics.lines : []
                currentIndex: Math.max(0, Theme.Lyrics.idx)
                preferredHighlightBegin: 74; preferredHighlightEnd: 110
                highlightRangeMode: ListView.ApplyRange
                highlightMoveDuration: 320
                delegate: Say {
                    required property var modelData
                    required property int index
                    readonly property bool on: index === Theme.Lyrics.idx
                    width: 280; bottomPadding: 9
                    size: 15; wrapMode: Text.WordWrap; elide: Text.ElideNone; textFormat: Text.PlainText
                    text: modelData[1] || "♪"
                    color: on ? Theme.Shizuku.fg : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.34)
                    Behavior on color { ColorAnimation { duration: 220 } }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (Theme.Media.player?.canSeek) Theme.Media.player.position = modelData[0] }
                }
            }
        }
    }

    // ── what came in ──
    Component {
        id: inboxC
        Page {
            id: inbox
            title: "Inbox"
            side: Theme.Notifs.count > 0 ? "Clear" : ""
            onSided: Theme.Notifs.clear()
            tall: Theme.Notifs.count ? Math.min(480, feed.contentHeight) : 28
            Say { visible: Theme.Notifs.count === 0; x: 22; size: 14; color: Theme.Shizuku.fgDim; text: "Nothing waiting for you" }
            ListView {
                id: feed
                x: 14; width: 296; height: parent.height
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: ScriptModel { values: Theme.Notifs.list; objectProp: "id" }
                remove: Transition { NumberAnimation { property: "x"; to: 60; duration: 160 } NumberAnimation { property: "opacity"; to: 0; duration: 160 } }
                displaced: Transition { NumberAnimation { property: "y"; duration: 200; easing.type: Easing.OutCubic } }
                delegate: Rectangle {
                    id: msg
                    required property var modelData
                    width: 296; height: txt.height + 16
                    radius: 10
                    color: Theme.Shizuku.alpha(Theme.Shizuku.fg, hov.hovered ? 0.05 : 0)
                    HoverHandler { id: hov }
                    IconImage { id: ic; x: 8; y: 10; implicitSize: 20; visible: msg.modelData.icon !== ""; source: msg.modelData.icon }
                    Sym { x: 8; y: 8; width: 20; visible: !ic.visible; size: 18; text: msg.modelData.glyph || "\u{F009A}"; color: Theme.Shizuku.peach }
                    Column {
                        id: txt
                        x: 38; y: 8; width: 248
                        Say { width: parent.width - 40; size: 14; textFormat: Text.PlainText; text: msg.modelData.summary || msg.modelData.app }
                        Say { width: parent.width; size: 13; font.weight: Font.Normal; color: Theme.Shizuku.muted; visible: text !== ""; textFormat: Text.PlainText; wrapMode: Text.WordWrap; maximumLineCount: hov.hovered ? 6 : 2; text: Theme.Notifs.words(msg.modelData.body).replace(/\s*\n\s*/g, " ") }
                    }
                    Say { anchors { right: parent.right; rightMargin: 10 } y: 10; visible: !hov.hovered; size: 12; font.weight: Font.Normal; color: Theme.Shizuku.muted; text: Theme.Notifs.ago(msg.modelData.time) }
                    Tap { anchors { right: parent.right; rightMargin: 4 } y: 4; width: 26; height: 26; radius: 7; visible: hov.hovered; onTapped: Theme.Notifs.remove(msg.modelData.id); Sym { anchors.centerIn: parent; size: 14; text: "\u{F0156}"; color: Theme.Shizuku.fgDim } }
                }
            }
        }
    }

    // ── the way out ──
    Component {
        id: powerC
        Page {
            id: out
            title: "Leaving?"
            tall: 5 * 40
            readonly property var ways: [
                { icon: "\u{F033E}", key: "L", label: "Lock",      cmd: "qs ipc call lock activate" },
                { icon: "\u{F0594}", key: "S", label: "Sleep",     cmd: "systemctl suspend" },
                { icon: "\u{F0343}", key: "O", label: "Log out",   cmd: "uwsm stop" },
                { icon: "\u{F0709}", key: "R", label: "Restart",   cmd: "systemctl reboot" },
                { icon: "\u{F0425}", key: "P", label: "Shut down", cmd: "systemctl poweroff" }
            ]
            property int sel: 0
            function run(i) { Quickshell.execDetached(["bash", "-c", ways[i].cmd]); Theme.Controls.close() }
            focus: true
            Component.onCompleted: Qt.callLater(forceActiveFocus)
            Keys.onPressed: e => {
                const n = ways.length
                if (e.key === Qt.Key_Down || e.key === Qt.Key_Tab) sel = (sel + 1) % n
                else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab) sel = (sel + n - 1) % n
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) run(sel)
                else if (e.key === Qt.Key_Escape) Theme.Controls.close()
                else { const i = ways.findIndex(a => a.key === e.text.toUpperCase()); if (i < 0) return; run(i) }
                e.accepted = true
            }
            Repeater {
                model: out.ways
                Tap {
                    id: way
                    required property var modelData
                    required property int index
                    readonly property bool sel: out.sel === index
                    x: 16; y: index * 40; width: 292; height: 40; radius: 10; scale: 1
                    fill: sel ? Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.095) : "transparent"
                    onHotChanged: if (hot) out.sel = index
                    onTapped: out.run(index)
                    Sym { x: 10; width: 22; anchors.verticalCenter: parent.verticalCenter; size: 19; text: way.modelData.icon; color: way.index === 4 ? Theme.Shizuku.mauve : way.sel ? Theme.Shizuku.peach : Theme.Shizuku.fgDim }
                    Say { x: 46; anchors.verticalCenter: parent.verticalCenter; size: 14; color: way.sel ? Theme.Shizuku.fg : Theme.Shizuku.fgDim; text: way.modelData.label }
                    Say { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } size: 13; color: Theme.Shizuku.muted; text: way.modelData.key }
                }
            }
        }
    }
}
