import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import "../" as Theme

// Notifications, hanging in the top right corner of the frame. The corner grows
// with every one that arrives and closes behind the last.
Item {
    id: root
    implicitWidth: 376
    implicitHeight: list.height > 0 ? list.height + 16 : 0

    Column {
        id: list
        x: 12; y: 6
        width: 352
        spacing: 8
        add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 220 } NumberAnimation { property: "x"; from: 60; to: 0; duration: 320; easing.type: Easing.OutCubic } }
        move: Transition { NumberAnimation { property: "y"; duration: 260; easing.type: Easing.OutCubic } }
        Repeater {
            model: Theme.Notifs.live
            Rectangle {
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
                property bool open: false          // the whole text and its buttons
                width: list.width
                height: body.height + 26
                radius: 16
                color: critical ? Qt.tint(Theme.Shizuku.surfaceAlt, Theme.Shizuku.alpha(Theme.Shizuku.rose, 0.22)) : Theme.Shizuku.surfaceAlt
                clip: true
                Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

                property real remain: 1
                NumberAnimation on remain {
                    running: !card.sticky
                    paused: running && over.hovered
                    from: 1; to: 0
                    duration: card.n?.expireTimeout > 0 ? card.n.expireTimeout : 6000
                    onFinished: if (card.n) card.n.expire()
                }
                HoverHandler { id: over }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onClicked: e => {
                        const def = (card.n?.actions ?? []).find(a => a.identifier === "default")
                        if (e.button === Qt.LeftButton && def) def.invoke()
                        else if (card.n) card.n.dismiss()
                    }
                }

                // icon, ringed by the time it has left
                Item {
                    id: badge
                    x: 13; y: 13
                    width: 42; height: 42
                    Theme.Pie { anchors.fill: parent; visible: !card.sticky; value: card.remain; thickness: 2; color: Theme.Shizuku.peach; track: Theme.Shizuku.border }
                    ClippingRectangle {
                        anchors.centerIn: parent
                        width: 34; height: 34; radius: 17
                        color: Theme.Shizuku.surface
                        Image { id: pic; anchors.fill: parent; visible: card.picture !== "" && status === Image.Ready; source: card.picture; sourceSize.width: 68; fillMode: Image.PreserveAspectCrop; asynchronous: true }
                        IconImage { anchors.centerIn: parent; visible: !pic.visible && card.icon !== ""; implicitSize: 20; source: card.icon }
                        Sym { anchors.centerIn: parent; visible: !pic.visible && card.icon === ""; text: card.critical ? "\u{F0026}" : "\u{F009A}"; size: 16; color: card.critical ? Theme.Shizuku.rose : Theme.Shizuku.peach }
                    }
                }
                Column {
                    id: body
                    anchors { left: badge.right; leftMargin: 12; right: parent.right; rightMargin: 14 }
                    y: 13
                    spacing: 2
                    Item {
                        width: parent.width; height: 17
                        Say { id: app; size: 12; text: card.n?.appName || "Notification"; color: card.critical ? Theme.Shizuku.rose : Theme.Shizuku.muted; width: Math.min(implicitWidth, parent.width - 60) }
                        Sym {      // more to read, or buttons
                            anchors.right: parent.right
                            visible: words.truncated || card.extra.length > 0 || card.open
                            text: "\u{F0140}"; size: 17; color: Theme.Shizuku.fgDim
                            rotation: card.open ? 180 : 0
                            Behavior on rotation { NumberAnimation { duration: 200 } }
                            MouseArea { anchors.fill: parent; anchors.margins: -8; cursorShape: Qt.PointingHandCursor; onClicked: card.open = !card.open }
                        }
                    }
                    Say { width: parent.width; size: 14; font.weight: Font.DemiBold; text: card.n?.summary ?? ""; visible: text !== ""; maximumLineCount: card.open ? 3 : 1; wrapMode: Text.WordWrap }
                    Say {
                        id: words
                        width: parent.width; size: 13; color: Theme.Shizuku.fgDim
                        visible: text !== ""
                        text: Theme.Notifs.words(card.n?.body).replace(/\n/g, "<br/>")
                        textFormat: Text.StyledText
                        linkColor: Theme.Shizuku.peach
                        onLinkActivated: l => Qt.openUrlExternally(l)
                        wrapMode: Text.WordWrap
                        maximumLineCount: card.open ? 12 : 2
                    }
                    Row {
                        visible: card.extra.length > 0
                        topPadding: 8
                        spacing: 6
                        Repeater {
                            model: card.extra
                            Tap {
                                required property var modelData
                                width: Math.min(140, lab.implicitWidth + 26); height: 30
                                radius: 9
                                fill: Theme.Shizuku.surface
                                onTapped: modelData.invoke()
                                Say { id: lab; anchors.centerIn: parent; size: 12; text: modelData.text || "Open"; color: Theme.Shizuku.peach; font.weight: Font.DemiBold }
                            }
                        }
                    }
                }
            }
        }
    }
}
