import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import Quickshell.Services.Notifications
import "../" as Theme
import "../sora"

// Messages as they arrive, and a timer that has run out. Press one to go to its
// app; if the app takes answers, you can type one here. A message waits while the
// pointer is on it or while you are writing back, then moves to the inbox.
Item {
    id: root
    required property var desk
    readonly property bool quiet: Theme.Controls.dnd
    // the inbox already shows them
    readonly property var live: desk.page === "inbox" ? [] : Theme.Notifs.live.values.filter(n => !quiet || n.urgency === NotificationUrgency.Critical)
    readonly property bool urgent: live.some(n => n.urgency === NotificationUrgency.Critical)
    readonly property var bell: desk.focused ? Theme.Timers.ringing : null
    readonly property int count: live.length + (bell ? 1 : 0)
    height: list.height
    visible: count > 0

    function app(n) {      // no action of its own: at least bring its window up
        const def = (n.actions ?? []).find(a => a.identifier === "default")
        if (def) { def.invoke(); return }
        const names = [n.desktopEntry, n.appName].filter(x => x).map(x => x.toLowerCase())
        const t = Hyprland.toplevels.values.find(t => names.some(k => (t.wayland?.appId ?? "").toLowerCase().includes(k)))
        if (t) Hyprland.dispatch("hl.dsp.focus({ window = \"address:0x" + String(t.address).replace(/^0x/, "") + "\" })")
        n.dismiss()
    }

    component Card: Rectangle {
        width: 292
        radius: 10
        clip: true
        // in the column a lighter patch of it; beside the strip it stands on its own
        color: Theme.Shizuku.alpha(Qt.tint(Theme.Shizuku.surface, Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.03)), 0.60 + 0.32 * (1 - root.desk.o))
        border.width: 1; border.color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.06)
        Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    }
    component Word: Tap {
        property string say
        property bool main: false
        width: lab.implicitWidth + 24; height: 30; radius: 7
        fill: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.07)
        Say { id: lab; anchors.centerIn: parent; size: 13; text: parent.say; color: parent.main ? Theme.Shizuku.peach : Theme.Shizuku.fg }
    }

    Column {
        id: list
        spacing: 8
        add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 200 } NumberAnimation { property: "x"; from: 50; to: 0; duration: 280; easing.type: Easing.OutCubic } }
        move: Transition { NumberAnimation { property: "y"; duration: 220; easing.type: Easing.OutCubic } NumberAnimation { properties: "opacity"; to: 1; duration: 200 } NumberAnimation { property: "x"; to: 0; duration: 280; easing.type: Easing.OutCubic } }

        Card {
            visible: root.bell !== null
            height: 96
            Sym {
                x: 13; y: 13; width: 24; size: 22; text: "\u{F0020}"; color: Theme.Shizuku.cream
                SequentialAnimation on rotation { running: root.bell !== null; loops: 24; NumberAnimation { to: 13; duration: 90 } NumberAnimation { to: -13; duration: 140 } NumberAnimation { to: 0; duration: 90 } PauseAnimation { duration: 1400 } }
            }
            Say { x: 48; y: 14; width: 230; size: 15; font.weight: Font.DemiBold; textFormat: Text.PlainText; text: root.bell?.label || "Time's up" }
            Row {
                x: 48; y: 51; spacing: 6
                Word { say: "Done"; main: true; onTapped: { const id = root.bell?.todo; if (id) Theme.Todo.toggle(id); Theme.Timers.hush() } }
                Word { say: "5 more minutes"; onTapped: Theme.Timers.snooze(5) }
            }
        }
        Repeater {
            model: ScriptModel { values: root.live }
            Card {
                id: card
                required property var modelData
                readonly property var n: modelData
                readonly property bool critical: n?.urgency === NotificationUrgency.Critical
                readonly property bool sticky: critical || n?.expireTimeout === 0
                readonly property bool imageIsIcon: (n?.image ?? "").startsWith("image://icon/")
                readonly property string icon: {
                    if (imageIsIcon) return n.image
                    const i = n?.appIcon || DesktopEntries.heuristicLookup(n?.appName ?? "")?.icon || ""
                    return !i ? "" : i.startsWith("/") || i.startsWith("file:") ? i : Quickshell.iconPath(i, true)
                }
                readonly property string picture: imageIsIcon ? "" : n?.image ?? ""
                readonly property var extra: (n?.actions ?? []).filter(a => a.identifier !== "default")
                property bool open: false
                height: body.height + 24
                NumberAnimation {      // it takes no room from anything, so it can stay a while
                    running: !card.sticky
                    paused: running && (over.hovered || reply.activeFocus)
                    target: card; property: "gone"; from: 0; to: 1
                    duration: Math.max(9000, card.n?.expireTimeout ?? 0)
                    onFinished: if (card.n) card.n.expire()
                }
                property real gone: 0
                HoverHandler { id: over }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.MiddleButton; onClicked: e => e.button === Qt.MiddleButton ? card.n?.dismiss() : root.app(card.n) }

                ClippingRectangle {
                    x: 12; y: 13; width: 26; height: 26; radius: card.picture ? 13 : 0
                    color: "transparent"
                    Image { id: pic; anchors.fill: parent; visible: card.picture !== "" && status === Image.Ready; source: card.picture; sourceSize.width: 52; fillMode: Image.PreserveAspectCrop; asynchronous: true }
                    IconImage { anchors.fill: parent; visible: !pic.visible && card.icon !== ""; source: card.icon }
                    Sym { anchors.centerIn: parent; visible: !pic.visible && card.icon === ""; text: card.critical ? "\u{F0026}" : "\u{F009A}"; size: 20; color: card.critical ? Theme.Shizuku.rose : Theme.Shizuku.peach }
                }
                Column {
                    id: body
                    x: 48; y: 11; width: 232
                    spacing: 1
                    Item {
                        width: parent.width; height: 19
                        Say { width: parent.width - 52; size: 14; font.weight: Font.DemiBold; textFormat: Text.PlainText; text: card.n?.summary || card.n?.appName || "" }
                        Say { anchors.right: parent.right; y: 1; visible: !over.hovered; size: 12; color: Theme.Shizuku.muted; text: card.critical ? "important" : "now" }
                        Tap { anchors { right: parent.right; rightMargin: -5 } y: -3; visible: over.hovered; width: 26; height: 26; radius: 7; onTapped: card.n?.dismiss(); Sym { anchors.centerIn: parent; size: 14; text: "\u{F0156}"; color: Theme.Shizuku.fgDim } }
                    }
                    Say {
                        width: parent.width; size: 14; font.weight: Font.Normal; color: Theme.Shizuku.fgDim
                        visible: text !== ""
                        text: Theme.Notifs.words(card.n?.body).replace(/\n/g, "<br/>")
                        textFormat: Text.StyledText; linkColor: Theme.Shizuku.peach
                        onLinkActivated: l => Qt.openUrlExternally(l)
                        wrapMode: Text.WordWrap; lineHeight: 1.08
                        maximumLineCount: over.hovered ? 9 : 3
                    }
                    Flow {
                        visible: card.extra.length > 0
                        width: parent.width; topPadding: 7; spacing: 6
                        Repeater { model: card.extra; Word { required property var modelData; say: modelData.text || "Open"; main: true; onTapped: modelData.invoke() } }
                    }
                    Item {
                        visible: card.n?.hasInlineReply ?? false
                        width: parent.width; height: 41
                        Rectangle {
                            y: 8; width: parent.width; height: 32; radius: 7
                            color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.45)
                            border.width: reply.activeFocus ? 1.5 : 0; border.color: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.8)
                            MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: { root.desk.typing = true; reply.forceActiveFocus() } }
                            TextInput {
                                id: reply
                                anchors { left: parent.left; right: parent.right; leftMargin: 10; rightMargin: 10; verticalCenter: parent.verticalCenter }
                                clip: true
                                enabled: root.desk.typing
                                color: Theme.Shizuku.fg; selectionColor: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.4)
                                font.family: Theme.Fonts.family; font.pixelSize: 14
                                onAccepted: if (text.trim()) { card.n.sendInlineReply(text.trim()); root.desk.typing = false }
                                Keys.onEscapePressed: root.desk.typing = false
                                Say { anchors.verticalCenter: parent.verticalCenter; visible: parent.text === ""; size: 14; font.weight: Font.Normal; color: Theme.Shizuku.muted; text: card.n?.inlineReplyPlaceholder || "Reply" }
                            }
                        }
                    }
                }
            }
        }
    }
}
