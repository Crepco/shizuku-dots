// Focus mode: the bar steps away, popups go quiet, the wallpaper dims and a
// small pill at the top counts the session down. When time is up you get a
// "take a break" notification and everything comes back as it was.
// Super+Z, the Focus tile, or: qs ipc call focus toggle | start 50 | stop
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../" as Theme

Scope {
    id: root
    property real now: Date.now()
    readonly property real remaining: Math.max(0, Theme.Controls.focusEnd - now)
    readonly property real total: Theme.Controls.focusMins * 60000
    readonly property string clock: {
        const s = Math.ceil(remaining / 1000)
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0")
    }

    IpcHandler {
        target: "focus"
        function toggle(): void { Theme.Controls.toggleFocus() }
        function start(mins: int): void { Theme.Controls.startFocus(mins) }
        function stop(): void { Theme.Controls.stopFocus() }
    }

    Timer {
        interval: 500; repeat: true
        running: Theme.Controls.focus
        triggeredOnStart: true
        onTriggered: {
            root.now = Date.now()
            if (Theme.Controls.focusEnd - root.now <= 0) {
                const m = Theme.Controls.focusMins
                Theme.Controls.stopFocus()
                Quickshell.execDetached(["notify-send", "-a", "Focus", "-i", "alarm-symbolic",
                    "Focus session done", m + " minutes well spent. Take a break."])
            }
        }
    }

    // the countdown pill, on the focused screen
    LazyLoader {
        active: Theme.Controls.focus && !Theme.Rice.tsukue      // that one counts down in its folded column (tsukue/Desk.qml)
        PanelWindow {
            id: win
            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
            anchors { top: true }
            margins.top: 8
            implicitWidth: pill.width + 4
            implicitHeight: pill.height + 4
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "quickshell-focus"
            color: "transparent"

            Rectangle {
                id: pill
                anchors.centerIn: parent
                width: row.implicitWidth + 28
                height: 30
                radius: 10
                color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.78)
                border.width: 1
                border.color: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.25)
                opacity: 0
                Component.onCompleted: opacity = 1
                Behavior on opacity { NumberAnimation { duration: 400 } }

                // time spent, as a thin accent line along the bottom
                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    height: 2; radius: 1
                    width: (parent.width - 24) * (root.total > 0 ? 1 - root.remaining / root.total : 0)
                    color: Theme.Shizuku.peach
                }

                Row {
                    id: row
                    anchors.centerIn: parent
                    spacing: 8
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "\u{F051F}"      // timer
                        color: Theme.Shizuku.peach
                        font.family: Theme.Fonts.mono
                        font.pixelSize: 14
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: ma.containsMouse ? "end focus" : root.clock
                        color: ma.containsMouse ? Theme.Shizuku.rose : Theme.Shizuku.fg
                        font.family: Theme.Fonts.mono
                        font.pixelSize: Theme.Fonts.sizeSm
                        font.weight: Font.Bold
                    }
                }
                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Theme.Controls.stopFocus()
                }
            }
        }
    }
}
