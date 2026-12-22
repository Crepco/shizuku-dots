// Corner marks around the part of the screen being recorded. They sit just
// outside it, so they are never in the video, and clicks go through.
import QtQuick
import Quickshell
import Quickshell.Wayland
import "../" as Theme

LazyLoader {
    active: Theme.Shots.recording && Theme.Shots.region !== null
    PanelWindow {
        id: win
        readonly property var r: Theme.Shots.region ?? ({ x: 0, y: 0, w: 0, h: 0 })
        screen: Quickshell.screens.find(s => s.name === r.mon) ?? Quickshell.screens[0]
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell-rec"
        color: "transparent"
        mask: Region {}
        Repeater {
            model: 4
            Item {
                id: tick
                required property int index
                readonly property bool rt: index % 2 === 1
                readonly property bool bt: index > 1
                x: rt ? win.r.x + win.r.w + 5 - width : win.r.x - 5
                y: bt ? win.r.y + win.r.h + 5 - height : win.r.y - 5
                width: 24; height: 24
                Rectangle { width: 24; height: 3; y: tick.bt ? 21 : 0; color: Theme.Shizuku.rose }
                Rectangle { width: 3; height: 24; x: tick.rt ? 21 : 0; color: Theme.Shizuku.rose }
            }
        }
    }
}
