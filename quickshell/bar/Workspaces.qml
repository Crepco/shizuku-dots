import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import "../" as Theme

// Numbered workspace squares with a sliding active indicator.
//   active → a wider peach cell with its app's icon, occupied → number, empty → dim dot.
// Scroll to cycle workspaces.
Item {
    id: root
    Layout.preferredHeight: 26
    implicitWidth: row.implicitWidth
    implicitHeight: 26

    readonly property int activeWs: Hyprland.focusedWorkspace?.id ?? 1
    readonly property int cell: 26
    readonly property int gap: 2

    readonly property int wide: appIcon !== "" ? 50 : cell
    // icon of the window in use on the active workspace
    readonly property string appIcon: {
        if (DesktopEntries.applications.values.length === 0) return ""     // re-run once the app list has loaded
        const t = Hyprland.activeToplevel
        if (!t || t.workspace?.id !== activeWs) return ""
        const cls = t.wayland?.appId ?? t.lastIpcObject?.class ?? ""
        if (cls.startsWith("org.quickshell")) return ""      // our own Settings window
        const e = DesktopEntries.heuristicLookup(cls)
        return e ? Quickshell.iconPath(e.icon, true) : ""
    }

    function occupied(id) {
        const ws = Hyprland.workspaces.values.find(w => w.id === id)
        return ws ? (ws.lastIpcObject?.windows ?? 0) > 0 : false
    }
    function shownCount() {
        let n = Math.max(5, root.activeWs)
        for (const w of Hyprland.workspaces.values)
            if (w.id > n && w.id <= 10) n = w.id
        return n
    }
    function go(id) { Hyprland.dispatch("hl.dsp.focus({ workspace = " + id + " })") }

    // sliding indicator
    Rectangle {
        y: 0
        width: root.wide; height: root.cell
        radius: 6
        Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        x: (root.activeWs - 1) * (root.cell + root.gap)
        color: Theme.Shizuku.peach
        Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
    }

    Row {
        id: row
        y: 0
        spacing: root.gap
        Repeater {
            model: root.shownCount()
            Item {
                id: cellItem
                required property int index
                readonly property int wsId: index + 1
                readonly property bool active: root.activeWs === wsId
                readonly property bool busy: root.occupied(wsId)
                width: active ? root.wide : root.cell; height: root.cell
                Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

                Rectangle {
                    anchors.fill: parent
                    radius: 6
                    color: ma.containsMouse && !cellItem.active ? Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.08) : "transparent"
                }
                Image {
                    anchors { right: parent.right; rightMargin: 7; verticalCenter: parent.verticalCenter }
                    width: 17; height: 17
                    visible: cellItem.active && root.appIcon !== ""
                    source: visible ? root.appIcon : ""
                    sourceSize: Qt.size(34, 34)
                }
                Text {
                    x: cellItem.active && root.appIcon !== "" ? 10 : (parent.width - width) / 2
                    anchors.verticalCenter: parent.verticalCenter
                    visible: cellItem.active || cellItem.busy
                    text: cellItem.wsId
                    color: cellItem.active ? Theme.Shizuku.bg : Theme.Shizuku.cream
                    font.family: Theme.Fonts.mono
                    font.pixelSize: Theme.Fonts.sizeSm
                    font.weight: cellItem.active ? Font.Bold : Font.Medium
                    Behavior on color { ColorAnimation { duration: 180 } }
                }
                Rectangle {
                    anchors.centerIn: parent
                    visible: !cellItem.active && !cellItem.busy
                    width: 5; height: 5; radius: 2.5
                    color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.3)
                }
                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.go(cellItem.wsId)
                }
            }
        }
    }

    Theme.WheelSteps { id: notch }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: e => {
            const n = notch.take(e)
            const to = Math.max(1, Math.min(10, root.activeWs - Math.sign(n)))
            if (n && to !== root.activeWs) root.go(to)
        }
    }
}
