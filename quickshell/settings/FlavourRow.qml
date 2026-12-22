import QtQuick
import Quickshell
import Quickshell.Io
import "../" as Theme

// The wallpaper's colours worn seven ways; each tile shows its own.
Item {
    id: root
    implicitHeight: 96
    property var list: []
    property string current: "soft"
    readonly property var names: ({ soft: "Soft", deep: "Deep", rich: "Rich", mono: "Mono", duo: "Duo", second: "Swapped", tonal: "Tonal", earthy: "Earthy" })
    readonly property real lean: Theme.Shizuku.lean * 70
    readonly property real step: (width - lean + 6) / Math.max(1, list.length)

    Process {
        id: ask
        running: true
        command: [Quickshell.shellDir + "/scripts/wallpaper.py", "flavours"]
        stdout: StdioCollector { onStreamFinished: { try { const d = JSON.parse(text); root.list = d.flavours; root.current = d.current } catch (e) {} } }
    }
    // a new wallpaper or light / dark gives every tile new colours
    Connections { target: Theme.Shizuku; function onThemeChanged() { again.restart() } }
    Timer { id: again; interval: 300; onTriggered: ask.running = true }

    Repeater {
        model: root.list
        Item {
            id: tile
            required property var modelData
            required property int index
            readonly property var c: modelData.colors
            readonly property bool on: modelData.id === root.current
            x: index * root.step
            width: root.step + root.lean - 6; height: root.height
            Theme.Slab {
                width: parent.width; height: 70; radius: !Theme.Rice.shizuku ? 12 : 8
                color: tile.c.bg
                line: tile.on ? Theme.Shizuku.peach : Theme.Shizuku.alpha(Theme.Shizuku.fg, ma.containsMouse ? 0.4 : 0.14)
                lineWidth: tile.on ? 3 : 1
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 14; spacing: !Theme.Rice.shizuku ? 4 : -3
                Repeater {
                    model: ["peach", "cream", "slateBlue"]
                    Theme.Slab {
                        required property string modelData
                        required property int index
                        width: !Theme.Rice.shizuku ? 16 : index ? 27 : 42; height: 42; radius: 4
                        color: tile.c[modelData]
                    }
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.horizontalCenterOffset: -root.lean / 2
                y: 76
                text: root.names[tile.modelData.id]
                color: tile.on ? Theme.Shizuku.peach : Theme.Shizuku.fgDim
                font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm + 1; font.weight: tile.on ? Font.ExtraBold : Font.DemiBold
            }
            MouseArea {
                id: ma
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: { root.current = tile.modelData.id; Theme.Shizuku.setFlavour(tile.modelData.id) }
            }
        }
    }
}
