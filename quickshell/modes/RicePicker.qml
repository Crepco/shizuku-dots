// Choose a rice: Super+D, or `qs ipc call rice picker`. A card each, drawn with
// the wallpaper and colours that rice was last wearing. It opens on the next one
// round, so Super+D, Enter is a trade. ← → to look, Enter or a click to change.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../" as Theme
import "../sora"

Scope {
    LazyLoader {
        active: Theme.Rice.picking || fade.alive
        PanelWindow {
            id: win
            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "quickshell-ricepicker"
            WlrLayershell.keyboardFocus: Theme.Rice.picking ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            color: Qt.rgba(0, 0, 0, 0.45 * t)

            property real t: 0
            Component.onCompleted: t = Qt.binding(() => Theme.Rice.picking ? 1 : 0)
            Behavior on t { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
            onTChanged: fade.alive = t > 0.01

            readonly property var rices: Theme.Rice.all
            property int sel: (Theme.Rice.at + 1) % rices.length
            property point rest: Qt.point(-1, -1)
            readonly property real cw: Math.min(560, width * 0.29)
            readonly property real ch: cw * 9 / 16

            Item {
                anchors.fill: parent
                focus: true
                Component.onCompleted: Qt.callLater(forceActiveFocus)
                Keys.onPressed: e => {
                    const n = win.rices.length
                    switch (e.key) {
                    case Qt.Key_Escape: Theme.Rice.picking = false; break
                    case Qt.Key_Left: case Qt.Key_Backtab: win.sel = (win.sel + n - 1) % n; break
                    case Qt.Key_Right: case Qt.Key_Tab: win.sel = (win.sel + 1) % n; break
                    case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space: win.pick(win.sel); break
                    default: return
                    }
                    e.accepted = true
                }
                MouseArea { anchors.fill: parent; onClicked: Theme.Rice.picking = false }
            }
            function pick(i) { rices[i].id === Theme.Rice.current ? Theme.Rice.picking = false : Theme.Rice.set(rices[i].id) }

            Row {
                anchors.centerIn: parent
                spacing: 30
                opacity: win.t
                Repeater {
                    model: win.rices
                    Item {
                        id: card
                        required property var modelData
                        required property int index
                        readonly property bool on: index === win.sel
                        // each name in its own rice's type
                        readonly property var face: ({ sora: ["URW Gothic", Font.DemiBold, "Adwaita Sans"], tsukue: ["Adwaita Sans", Font.DemiBold, "Adwaita Sans"] })[modelData.id] ?? ["Nunito", Font.Black, "Nunito"]
                        width: win.cw; height: win.ch + 92
                        transform: Translate { y: (1 - win.t) * (60 + card.index * 40) }
                        scale: on ? 1 : 0.92
                        opacity: on ? 1 : 0.72
                        Behavior on scale { Glide { duration: 280 } }
                        Behavior on opacity { NumberAnimation { duration: 180 } }
                        Rectangle {
                            anchors { fill: mini; margins: -5 }
                            radius: 27; color: "transparent"
                            border.width: 3; border.color: mini.c.peach
                            opacity: card.on ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: 180 } }
                        }
                        RiceMini { id: mini; width: win.cw; height: win.ch; radius: 22; rice: card.modelData.id; look: Theme.Rice.look(card.modelData.id) }
                        Text { id: nm; y: win.ch + 20; anchors.horizontalCenter: parent.horizontalCenter; text: card.modelData.name; color: "#f4f1ee"; font.family: card.face[0]; font.pixelSize: 26; font.weight: card.face[1] }
                        Text { anchors { top: nm.bottom; topMargin: 2; horizontalCenter: parent.horizontalCenter } text: card.modelData.id === Theme.Rice.current ? "In use now" : card.modelData.line; color: "#c4beb9"; font.family: card.face[2]; font.pixelSize: 14 }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            // only a moving mouse chooses, not one the cards opened under
                            onPositionChanged: m => {
                                const p = mapToItem(null, m.x, m.y)
                                if (win.rest.x < 0) win.rest = p
                                else if (Math.abs(p.x - win.rest.x) + Math.abs(p.y - win.rest.y) > 5) win.sel = card.index
                            }
                            onClicked: win.pick(card.index)
                        }
                    }
                }
            }
        }
    }
    QtObject { id: fade; property bool alive: false }      // keeps the window for its way out
}
