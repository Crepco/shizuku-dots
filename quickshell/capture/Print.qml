// What was just captured, as an instant print: it slides up in the corner and
// develops. Point at it for pin, open, folder and bin; it leaves by itself.
import QtQuick
import Quickshell
import Quickshell.Wayland
import "../" as Theme

LazyLoader {
    id: root
    // kept while it slides away
    property var shot: null
    readonly property var live: Theme.Shots.card
    onLiveChanged: if (live) shot = live
    active: shot !== null

    PanelWindow {
        id: win
        screen: Quickshell.screens.find(s => s.name === Theme.Shots.monitor) ?? Quickshell.screens[0]
        anchors { bottom: true; right: true }
        exclusionMode: Theme.Rice.tsukue ? ExclusionMode.Normal : ExclusionMode.Ignore      // beside the column, not on it
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell-print"
        color: "transparent"
        visible: !Theme.Shots.hush      // never in the next picture
        implicitWidth: 290; implicitHeight: 300
        mask: Region { item: card }

        readonly property var shot: root.shot ?? ({})
        readonly property bool colour: shot.kind === "colour"
        // paper stays paper in both modes, like the notes
        readonly property color paper: Qt.tint("#EEE7D7", Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.07))
        readonly property color ink: "#2F2A25"
        readonly property color inkSoft: "#7A7063"

        Timer {
            running: root.live !== null && !hover.hovered
            interval: win.colour ? 3200 : 5200
            onTriggered: Theme.Shots.card = null
        }
        property real out: 1
        readonly property bool here: root.live !== null
        onHereChanged: slide.restart()
        Component.onCompleted: slide.restart()
        NumberAnimation {
            id: slide
            target: win; property: "out"
            to: win.here ? 0 : 1
            duration: win.here ? 380 : 200
            easing.type: win.here ? Easing.OutCubic : Easing.InCubic
            onFinished: if (!win.here) root.shot = null
        }

        Rectangle {
            id: card
            readonly property real ratio: win.shot.w > 0 ? win.shot.h / win.shot.w : 0.6
            width: 244
            height: photo.height + 56
            x: win.width - width - 22
            y: win.height - height - 22 + win.out * (height + 40)
            radius: 6
            color: win.paper
            HoverHandler { id: hover }
            Rectangle { anchors.fill: parent; anchors.margins: -1; radius: 7; z: -1; color: Qt.rgba(0, 0, 0, 0.35) }

            Rectangle {
                id: photo
                x: 10; y: 10
                width: parent.width - 20
                height: win.colour ? 96 : Math.max(84, Math.min(196, width * card.ratio))
                color: win.colour ? win.shot.hex : "#26221F"
                clip: true
                Image {
                    anchors.fill: parent
                    visible: !win.colour
                    source: win.shot.thumb ? "file://" + win.shot.thumb : ""
                    // whole picture when it fits the print, a crop when it is very long
                    fillMode: card.ratio > 1.2 || card.ratio < 0.3 ? Image.PreserveAspectFit : Image.PreserveAspectCrop
                    sourceSize.width: 560
                    asynchronous: true
                    cache: false
                }
                // developing
                Rectangle {
                    id: fog
                    anchors.fill: parent
                    visible: !win.colour && opacity > 0
                    color: "#4A4038"
                    NumberAnimation on opacity { from: 0.96; to: 0; duration: 1100; easing.type: Easing.InOutQuad }
                }
                Rectangle {
                    anchors.centerIn: parent
                    visible: win.shot.kind === "video" && !acts.visible
                    width: 44; height: 44; radius: 22
                    color: Qt.rgba(0, 0, 0, 0.55)
                    Text { anchors.centerIn: parent; text: "\u{F040A}"; color: "white"; font.family: Theme.Fonts.mono; font.pixelSize: 22 }
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: !win.colour
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { Theme.Shots.open(win.shot); Theme.Shots.card = null }
                }
                Rectangle {
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                    height: 46
                    visible: acts.visible
                    gradient: Gradient {
                        GradientStop { position: 0; color: "transparent" }
                        GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.6) }
                    }
                }
                Row {
                    id: acts
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 8 }
                    visible: hover.hovered && !win.colour
                    spacing: 8
                    Repeater {
                        model: [
                            { icon: "\u{F0403}", act: "pin",    photo: true },
                            { icon: "\u{F03CC}", act: "open",   photo: false },
                            { icon: "\u{F024B}", act: "reveal", photo: false },
                            { icon: "\u{F0A7A}", act: "bin",    photo: false }
                        ].filter(a => !a.photo || win.shot.kind === "photo")
                        Rectangle {
                            id: act
                            required property var modelData
                            width: 32; height: 32; radius: 16
                            color: am.containsMouse ? (modelData.act === "bin" ? Theme.Shizuku.rose : win.paper) : Qt.rgba(0.12, 0.10, 0.09, 0.82)
                            Text { anchors.centerIn: parent; text: act.modelData.icon; color: am.containsMouse ? win.ink : "#F3ECE0"; font.family: Theme.Fonts.mono; font.pixelSize: 16 }
                            MouseArea {
                                id: am
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    const s = win.shot, a = act.modelData.act
                                    if (a === "pin") Theme.Shots.pin(s)
                                    else if (a === "bin") Theme.Shots.bin(s)
                                    else { a === "open" ? Theme.Shots.open(s) : Theme.Shots.reveal(s); Theme.Shots.card = null }
                                }
                            }
                        }
                    }
                }
            }
            Text {
                x: 12
                anchors { bottom: parent.bottom; bottomMargin: 13 }
                text: win.colour ? win.shot.hex : win.shot.kind === "video" ? "Recording" : "Screenshot"
                color: win.ink
                font.family: win.colour ? Theme.Fonts.mono : "C059"
                font.pixelSize: 17
                font.italic: !win.colour
            }
            Text {
                anchors { right: parent.right; rightMargin: 12; bottom: parent.bottom; bottomMargin: 15 }
                text: win.colour ? "copied" : win.shot.kind === "video"
                    ? Math.floor(win.shot.secs / 60) + ":" + String(win.shot.secs % 60).padStart(2, "0") + " · copied" : win.shot.w + "×" + win.shot.h + " · copied"
                color: win.inkSoft
                font.family: Theme.Fonts.mono; font.pixelSize: 11
            }
        }
    }
}
