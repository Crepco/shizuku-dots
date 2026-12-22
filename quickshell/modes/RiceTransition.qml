// Changing rices. Each screen is frozen (a grim snapshot laid over everything) and
// at once shrinks into a card on the other rice's colour. That rice is dressed
// behind it, then the card is put away to one side and the colour clears.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import "../" as Theme

Scope {
    id: root
    Component.onCompleted: Theme.Rice.hasTransition = true
    Component.onDestruction: Theme.Rice.hasTransition = false

    readonly property string dir: Quickshell.env("XDG_RUNTIME_DIR") + "/shizuku-rice"
    property string target: ""
    property int stamp: 0
    property bool covering: false
    property bool leaving: false
    property int dir_: 1                   // Sora comes from the right, Shizuku from the left

    Connections {
        target: Theme.Rice
        function onRequested(id) {
            root.target = id
            root.dir_ = id === "sora" ? -1 : 1
            root.stamp++
            shut.restart()
        }
    }
    Timer { id: shut; interval: Theme.Rice.tidyFirst ? 190 : 10; onTriggered: snap.running = true }      // let an open panel or the picker go first
    Process {
        id: snap
        command: ["sh", "-c", "mkdir -p '" + root.dir + "'; rm -f '" + root.dir + "'/*; " +
            Quickshell.screens.map(s => "grim -t ppm -o '" + s.name + "' '" + root.dir + "/" + s.name + "-" + root.stamp + ".ppm' &").join(" ") + " wait"]
        onExited: code => {
            if (code !== 0) { Theme.Rice.wear(root.target); Theme.Rice.busy = false; return }
            root.leaving = false
            root.backdrop = Theme.Rice.look(root.target).colors?.bg ?? "#0d1a22"
            root.shown = 0
            root.covering = true
            bail.restart()
        }
    }
    property color backdrop: "black"
    property int shown: 0                  // screens whose picture is up
    onShownChanged: if (covering && shown === Quickshell.screens.length) dress.restart()
    Timer { id: dress; interval: 230; onTriggered: { root.waiting = true; Theme.Rice.wear(root.target) } }

    // the new palette landed; give the wallpaper, the windows and the apps a beat
    property bool waiting: false
    Connections {
        target: Theme.Shizuku
        function onThemeChanged() { if (root.waiting) { root.waiting = false; settle.restart() } }
    }
    Timer { id: settle; interval: 480; onTriggered: root.leave() }
    Timer { id: bail; interval: 7000; onTriggered: if (root.covering && !root.leaving) root.leave() }      // never stay frozen
    function leave() { settle.stop(); waiting = false; leaving = true; done.restart() }
    Timer { id: done; interval: 480; onTriggered: { root.covering = false; root.leaving = false; Theme.Rice.busy = false; tidy.running = true } }
    Process { id: tidy; command: ["rm", "-rf", root.dir] }

    Variants {
        model: Quickshell.screens
        LazyLoader {
            id: slot
            required property var modelData
            active: root.covering
            PanelWindow {
                id: win
                screen: slot.modelData
                anchors { top: true; bottom: true; left: true; right: true }
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.namespace: "quickshell-rice"
                color: "transparent"

                property real shrink: 0       // full screen → card
                property real away: 0         // card → gone
                NumberAnimation on shrink { running: shot.status === Image.Ready; to: 1; duration: 240; easing.type: Easing.OutCubic }
                NumberAnimation on away { running: root.leaving; to: 1; duration: 440; easing.type: Easing.InOutCubic }
                Rectangle {
                    anchors.fill: parent
                    visible: shot.status === Image.Ready
                    color: root.backdrop
                    opacity: 1 - win.away
                }
                Item {
                    id: card
                    width: win.width; height: win.height
                    x: root.dir_ * win.away * win.width * 1.04
                    scale: 1 - 0.14 * win.shrink
                    RectangularShadow {
                        anchors.fill: parent
                        visible: win.shrink > 0 && win.away < 1
                        radius: pic.radius
                        blur: 60; offset.y: 14
                        color: Qt.rgba(0, 0, 0, 0.45 * win.shrink)
                    }
                    ClippingRectangle {
                        id: pic
                        anchors.fill: parent
                        radius: 34 * win.shrink
                        color: "black"
                        visible: shot.status === Image.Ready
                        Image {
                            id: shot
                            onStatusChanged: if (status === Image.Ready || status === Image.Error) root.shown++
                            anchors.fill: parent
                            source: "file://" + root.dir + "/" + slot.modelData.name + "-" + root.stamp + ".ppm"
                            cache: false
                            smooth: win.shrink > 0
                        }
                    }
                }
            }
        }
    }
}
