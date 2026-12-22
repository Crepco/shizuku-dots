import QtQuick
import "../" as Theme

// The strip at the bottom of the capture screen: photo, video or colour.
Rectangle {
    id: root
    readonly property bool over: hover.hovered && opacity > 0.5
    readonly property var modes: [
        { id: "photo",  icon: "\u{F0100}", label: "Photo",  accent: Theme.Shizuku.peach },
        { id: "video",  icon: "\u{F0567}", label: "Video",  accent: Theme.Shizuku.rose },
        { id: "colour", icon: "\u{F020A}", label: "Colour", accent: Theme.Shizuku.cream }
    ]
    readonly property int at: Math.max(0, modes.findIndex(m => m.id === Theme.Shots.mode))
    width: row.implicitWidth + 12; height: 52
    radius: 12
    color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.95)
    border.width: 1
    border.color: Theme.Shizuku.alpha(Theme.Shizuku.border, 0.6)
    Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    MouseArea { anchors.fill: parent }

    // the lit part slides between the modes
    Rectangle {
        x: 6 + root.at * 112; y: 6
        width: 112; height: 40; radius: 10
        color: root.modes[root.at].accent
        Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: 180 } }
    }
    Row {
        id: row
        x: 6; y: 6; height: 40
        Repeater {
            model: root.modes
            Item {
                id: seg
                required property var modelData
                required property int index
                readonly property color ink: index === root.at ? Theme.Shizuku.bg : ma.containsMouse ? Theme.Shizuku.fg : Theme.Shizuku.fgDim
                width: 112; height: 40
                Row {
                    anchors.centerIn: parent
                    spacing: 9
                    Text { anchors.verticalCenter: parent.verticalCenter; text: seg.modelData.icon; color: seg.ink; font.family: Theme.Fonts.mono; font.pixelSize: 18 }
                    Text { anchors.verticalCenter: parent.verticalCenter; text: seg.modelData.label; color: seg.ink; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd; font.weight: Font.Bold }
                }
                MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Theme.Shots.mode = seg.modelData.id }
            }
        }
        Item { width: 14; height: 40; Rectangle { anchors.centerIn: parent; width: 1; height: 22; color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.14) } }
        // with video: record the sound too
        Rectangle {
            readonly property bool on: Theme.Shots.sound
            visible: Theme.Shots.mode === "video"
            anchors.verticalCenter: parent.verticalCenter
            width: snd.implicitWidth + 24; height: 32; radius: 10
            color: on ? Theme.Shizuku.alpha(Theme.Shizuku.rose, 0.22) : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.07)
            Row {
                id: snd
                anchors.centerIn: parent
                spacing: 7
                Text { anchors.verticalCenter: parent.verticalCenter; text: Theme.Shots.sound ? "\u{F057E}" : "\u{F0581}"; color: Theme.Shots.sound ? Theme.Shizuku.rose : Theme.Shizuku.fgDim; font.family: Theme.Fonts.mono; font.pixelSize: 15 }
                Text { anchors.verticalCenter: parent.verticalCenter; text: Theme.Shots.sound ? "With sound" : "No sound"; color: Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm; font.weight: Font.Bold }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Theme.Shots.sound = !Theme.Shots.sound }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            leftPadding: 12; rightPadding: 12
            text: Theme.Shots.mode === "colour" ? "click to copy" : "click a window, drag an area, enter for all"
            color: Theme.Shizuku.fgDim
            font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm
        }
    }
}
