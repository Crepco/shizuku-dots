import QtQuick
import QtQuick.Layouts
import Quickshell
import "../" as Theme
import "../sky"
import "../wallpaper/faces"

Page {
    id: page
    title: "Desktop"
    subtitle: "What an empty workspace looks like. It all steps aside as soon as a window opens."

    readonly property string face: Theme.Prefs.get("shell", "deskFace", "Corner")
    readonly property string mood: Theme.Prefs.get("shell", "mood", "sky")
    readonly property bool on: Theme.Prefs.get("shell", "desk", true)
    readonly property real third: (width - 28) / 3
    property var now: new Date()
    Timer { interval: 1000; repeat: true; running: true; onTriggered: page.now = new Date() }

    component Wall: Image {
        anchors.fill: parent
        source: "file://" + Theme.Shizuku.wallStill
        sourceSize.width: 480
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }

    Card {
        icon: "\u{F0954}"
        title: "Desktop clock"
        hint: "Time, song and lyrics on the wallpaper"
        Toggle { on: page.on; onFlipped: v => Theme.Prefs.set("shell", "desk", v, false) }
    }

    Section { text: "CLOCK" }
    Flow {
        Layout.fillWidth: true
        spacing: 14
        opacity: page.on ? 1 : 0.45
        Repeater {
            model: ["Corner", "Stack", "Words", "Slice", "Quiet"]
            PickTile {
                id: tile
                required property string modelData
                width: page.third
                name: modelData
                current: page.on && page.face === modelData
                onPicked: { Theme.Prefs.set("shell", "deskFace", modelData, false); if (!page.on) Theme.Prefs.set("shell", "desk", true, false) }
                Wall {}
                Rectangle {
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                    height: parent.height * 0.75
                    gradient: Gradient {
                        GradientStop { position: 0; color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0) }
                        GradientStop { position: 1; color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.86) }
                    }
                }
                Loader {       // the real thing, seen from further away
                    width: 1920; height: 1080
                    scale: tile.width / 1920; transformOrigin: Item.TopLeft
                    source: "../wallpaper/faces/" + tile.modelData + ".qml"
                    onLoaded: item.now = Qt.binding(() => page.now)
                }
            }
        }
    }

    Section { text: "IN THE AIR" }
    Flow {
        Layout.fillWidth: true
        spacing: 14
        Repeater {
            model: [{ id: "sky", name: "Like outside" }, { id: "off", name: "Nothing" }, { id: "rain", name: "Rain" },
                    { id: "snow", name: "Snow" }, { id: "petals", name: "Petals" }, { id: "fireflies", name: "Fireflies" }]
            PickTile {
                id: air
                required property var modelData
                width: page.third
                name: modelData.name
                current: page.mood === modelData.id
                onPicked: Theme.Prefs.set("shell", "mood", modelData.id, false)
                Wall {}
                Rectangle { anchors.fill: parent; color: Theme.Shizuku.bg; opacity: 0.45 }
                Mood { anchors.fill: parent; mood: air.modelData.id }
                Column {
                    visible: air.modelData.id === "sky"
                    anchors.centerIn: parent
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: Theme.Weather.icon; color: Theme.Shizuku.cream; font.family: Theme.Fonts.mono; font.pixelSize: 34 }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: Theme.Weather.ready ? Theme.Weather.label : ""; color: Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm; font.weight: Font.Bold }
                }
            }
        }
    }
    Text {
        Layout.fillWidth: true
        text: "“Like outside” only shows something while it rains or snows in " + Theme.Weather.city + "."
        color: Theme.Shizuku.muted
        font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm
    }

    Card {
        icon: "\u{F01BE}"
        title: "Wallpaper drift"
        hint: "The wallpaper slides a little as you move between workspaces"
        Toggle { on: Theme.Prefs.get("shell", "drift", true); onFlipped: v => Theme.Prefs.set("shell", "drift", v, false) }
    }
}
