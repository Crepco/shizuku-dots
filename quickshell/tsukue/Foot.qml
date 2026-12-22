import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import "../" as Theme
import "../sora"

// The status line: a row at the foot of the open column, a stack on the folded one.
// Press for the page behind it; scroll on the speaker for volume. The volume and
// brightness keys draw their level right here, along the row or up the strip.
Item {
    id: root
    required property var desk
    readonly property real o: desk.o
    readonly property var o_: Theme.OsdState
    readonly property var sink: o_.sink?.audio ?? null
    readonly property real vol: sink?.volume ?? 0
    readonly property var bat: UPower.displayDevice
    readonly property real charge: (bat?.percentage ?? 0) * 100
    readonly property bool telling: o_.active && desk.focused && desk.page !== "adjust"
    property string tells: ""
    property string under: ""            // the page of the icon under the pointer
    Theme.WheelSteps { id: fine; unit: 24 }
    function turn(e) { const n = fine.take(e); if (n && sink) { sink.muted = false; sink.volume = Math.max(0, Math.min(1, vol + n * 0.01)) } }
    function go(page) { Theme.Controls.toggle(page === "adjust" ? "controls" : page) }
    Connections { target: root.o_; function onTypeChanged() { if (root.o_.type) root.tells = root.o_.type } }
    property real t: telling ? 1 : 0
    Behavior on t { NumberAnimation { duration: 130 } }

    Rectangle { x: 16; y: root.height - 58; width: 292; height: 1; color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.10); opacity: Math.max(0, root.o * 2 - 1) }

    component Mark: Tap {
        id: mark
        property string glyph
        property string say: ""
        property string goes: ""
        property int at                    // left edge in the row
        property int full: 38              // width in the row
        property int slot: -1              // place in the stack, from the top; -1: only in the row
        property color tone: Theme.Shizuku.fgDim
        readonly property bool here: root.desk.page !== "" && root.desk.page === goes
        width: root.desk.mix(40, full); height: 40
        x: root.desk.mix(4, at)
        y: root.desk.mix(root.height - 52 - 44 * (3 - (slot < 0 ? 3 : slot)), root.height - 49)
        radius: 10
        opacity: (slot < 0 ? Math.max(0, root.o * 2 - 1) : 1) * (1 - root.t)
        visible: opacity > 0
        fill: here ? Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.10) : "transparent"
        onTapped: root.go(goes)
        onHotChanged: if (slot >= 0) root.under = hot ? goes : root.under === goes ? "" : root.under
        Sym { id: gl; x: root.desk.mix(20, mark.say ? 18 : mark.full / 2) - width / 2; anchors.verticalCenter: parent.verticalCenter; size: 18; text: mark.glyph; color: mark.here || mark.hot ? Theme.Shizuku.fg : mark.tone }
        Say { x: 31; anchors.verticalCenter: parent.verticalCenter; size: 14; font.features: ({ tnum: 1 }); color: mark.here || mark.hot ? Theme.Shizuku.fg : Theme.Shizuku.fgDim; opacity: Math.max(0, root.o * 2 - 1); text: mark.say }
    }

    Mark {
        at: 16; slot: 0; goes: "wifi"
        glyph: Theme.Net.netState === "ethernet" ? "\u{F0200}" : !Theme.Net.radioOn ? "\u{F092E}" : Theme.Net.netState === "wifi" ? Theme.Net.signalIcon(Theme.Net.signal) : "\u{F092F}"
        tone: Theme.Net.netState === "disconnected" ? Theme.Shizuku.muted : Theme.Shizuku.fgDim
    }
    Mark {
        readonly property var bt: Bluetooth.defaultAdapter
        readonly property bool linked: (bt?.devices?.values ?? []).some(d => d.connected)
        at: 55; goes: "bluetooth"
        glyph: !bt?.enabled ? "\u{F00B2}" : linked ? "\u{F00B1}" : "\u{F00AF}"
        tone: linked ? Theme.Shizuku.peach : bt?.enabled ? Theme.Shizuku.fgDim : Theme.Shizuku.muted
    }
    Mark {
        at: 93; full: 60; slot: 1; goes: "adjust"
        glyph: root.sink?.muted || root.vol === 0 ? "\u{F075F}" : root.vol < 0.34 ? "\u{F057F}" : root.vol < 0.67 ? "\u{F0580}" : "\u{F057E}"
        say: root.sink?.muted ? "off" : Math.round(root.vol * 100)
        onHeld: if (root.sink) root.sink.muted = !root.sink.muted
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.NoButton; onWheel: e => root.turn(e) }
    }
    Mark {
        visible: opacity > 0 && (root.bat?.isLaptopBattery ?? false)
        at: 153; full: 78; slot: 2; goes: "battery"
        readonly property bool fed: !UPower.onBattery
        glyph: fed ? "\u{F0084}" : root.charge > 95 ? "\u{F0079}" : String.fromCodePoint(0xF007A + Math.max(0, Math.min(8, Math.floor(root.charge / 10) - 1)))
        tone: fed ? Theme.Shizuku.sage : root.charge <= 15 ? Theme.Shizuku.rose : Theme.Shizuku.fgDim
        say: Math.round(root.charge) + "%"
    }
    Mark {
        at: 232; slot: 3; goes: "inbox"
        glyph: Theme.Controls.dnd ? "\u{F009B}" : "\u{F009A}"
        Rectangle { visible: Theme.Notifs.unread > 0; x: parent.width / 2 + 3; y: 9; width: 8; height: 8; radius: 4; color: Theme.Shizuku.cream }
    }
    Mark { at: 270; goes: "power"; glyph: "\u{F0425}" }

    // ── what a key just changed ──
    readonly property bool gauge: tells === "volume" || tells === "brightness" || tells === "power"
    readonly property real level: Math.max(0, Math.min(1, o_.value / 100))
    readonly property color tone: o_.muted ? Theme.Shizuku.borderMid : tells === "brightness" ? Theme.Shizuku.cream : tells === "power" ? o_.tone : Theme.Shizuku.peach
    Item {      // along the row
        x: 16; y: root.height - 49; width: 292; height: 40
        opacity: root.t * Math.max(0, root.o * 2 - 1)
        visible: opacity > 0
        Sym { x: 9; anchors.verticalCenter: parent.verticalCenter; visible: root.gauge; size: 18; text: root.o_.icon; color: root.tone }
        Theme.LayoutGlyph { x: 9; anchors.verticalCenter: parent.verticalCenter; visible: root.tells === "layout"; layout: Theme.Layouts.shown; color: Theme.Shizuku.peach }
        Rectangle {
            visible: root.gauge
            x: 42; width: 204; height: 8; radius: 3; anchors.verticalCenter: parent.verticalCenter
            color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.10)
            Rectangle { height: parent.height; radius: 3; width: parent.width * root.level; color: root.tone; Behavior on width { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } } }
        }
        Say { anchors { right: parent.right; rightMargin: 9; verticalCenter: parent.verticalCenter } visible: root.gauge; size: 14; font.features: ({ tnum: 1 }); text: root.o_.muted ? "off" : Math.round(root.o_.value) }
        Say { x: 42; anchors.verticalCenter: parent.verticalCenter; visible: root.tells === "layout"; size: 14; text: Theme.Layouts.nameOf(Theme.Layouts.shown) }
    }
    Rectangle {      // or up the strip
        x: 6; y: root.height - 188; width: 36; height: 172; radius: 10
        opacity: root.t * Math.max(0, 1 - root.o * 2)
        visible: opacity > 0
        color: Theme.Shizuku.surface
        clip: true
        Rectangle { visible: root.gauge; anchors.bottom: parent.bottom; width: parent.width; height: parent.height * root.level; radius: 10; color: root.tone; Behavior on height { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } } }
        Say { anchors.horizontalCenter: parent.horizontalCenter; y: 10; visible: root.gauge; size: 13; font.features: ({ tnum: 1 }); color: root.level > 0.9 ? Theme.Shizuku.bg : Theme.Shizuku.fgDim; text: Math.round(root.o_.value) }
        Sym { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 10 } visible: root.gauge; size: 17; text: root.o_.icon; color: root.level > 0.12 ? Theme.Shizuku.bg : Theme.Shizuku.fgDim }
        Theme.LayoutGlyph { anchors.centerIn: parent; visible: root.tells === "layout"; layout: Theme.Layouts.shown; color: Theme.Shizuku.peach }
    }
}
