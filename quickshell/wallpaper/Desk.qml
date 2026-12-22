import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Hyprland
import "../" as Theme
import "../sky"
import "faces"      // so the shell scans that folder: the loader below only names files

// The empty desktop: a large clock (one of faces/), the song and the line being
// sung beside it, and the music as a skyline along the bottom edge. It all sits
// on the wallpaper and steps aside as soon as the workspace has a window.
Item {
    id: root
    required property var screen
    property bool live: true

    readonly property var ws: Hyprland.monitorFor(screen)?.activeWorkspace ?? null
    readonly property bool shown: live && !Theme.Controls.focus
        && Theme.Prefs.get("shell", "desk", true)
        && (ws?.toplevels?.values.length ?? 0) === 0
    readonly property bool music: Theme.Media.playing
    property bool counted: false
    function count(on) { if (on !== counted) { counted = on; Theme.Lyrics.desks += on ? 1 : -1 } }
    onShownChanged: count(shown)
    Component.onCompleted: count(shown)
    Component.onDestruction: count(false)

    opacity: shown ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: root.shown ? 320 : 140; easing.type: Easing.OutCubic } }

    // a veil in the theme's own background colour keeps the text readable on any picture
    Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: parent.height * (root.face === "Quiet" ? 0.26 : root.face === "Stack" ? 0.78 : 0.62)
        gradient: Gradient {     // eased by hand: a straight ramp shows its edge on a white wallpaper
            GradientStop { position: 0;    color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0) }
            GradientStop { position: 0.18; color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.03) }
            GradientStop { position: 0.34; color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.20) }
            GradientStop { position: 0.52; color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.54) }
            GradientStop { position: 0.78; color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.76) }
            GradientStop { position: 1;    color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.88) }
        }
    }

    Mood { anchors.fill: parent; active: root.shown }

    // ── skyline: lows in the middle, highs out to both edges ──
    Item {
        id: sky
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 110
        readonly property int n: 32
        readonly property real step: width / (n * 2)
        opacity: root.music && Theme.Beat.wanted ? 1 : 0
        visible: opacity > 0 && root.visible
        Behavior on opacity { NumberAnimation { duration: 400 } }
        Repeater {
            model: sky.visible ? sky.n * 2 : 0
            Rectangle {
                required property int index
                readonly property int band: index < sky.n ? sky.n - 1 - index : index - sky.n
                x: index * sky.step + 3
                anchors.bottom: parent.bottom
                anchors.bottomMargin: -4
                width: sky.step - 6
                height: 8 + Theme.Beat.at(band) * 100
                radius: 4
                color: Qt.tint(Theme.Media.accent, Theme.Shizuku.alpha(Theme.Shizuku.cream, band / sky.n))
                opacity: 0.34
            }
        }
    }

    // ── clock ──
    property var now: new Date()
    Timer { interval: 1000; repeat: true; running: root.visible; triggeredOnStart: true; onTriggered: root.now = new Date() }

    // how it looks is chosen in Settings → Desktop (wallpaper/faces)
    readonly property string face: Theme.Prefs.get("shell", "deskFace", "Corner")
    Loader {
        anchors.fill: parent
        active: root.visible
        source: "faces/" + (["Corner", "Stack", "Words", "Slice", "Quiet"].includes(root.face) ? root.face : "Corner") + ".qml"
        onLoaded: { item.now = Qt.binding(() => root.now); arrive.restart() }
        NumberAnimation on opacity { id: arrive; from: 0; to: 1; duration: 320; easing.type: Easing.OutCubic }
    }

    // ── the song ──
    ColumnLayout {
        anchors { right: parent.right; bottom: parent.bottom; rightMargin: 56; bottomMargin: 74 }
        width: Math.min(640, root.width * 0.4)
        spacing: 16
        opacity: root.music ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 300 } }

        Text {
            Layout.fillWidth: true
            visible: Theme.Lyrics.have
            horizontalAlignment: Text.AlignRight
            text: Theme.Lyrics.current
            color: Theme.Shizuku.fg
            font.family: Theme.Fonts.family
            font.pixelSize: 30
            font.weight: Font.ExtraBold
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
            onTextChanged: rise.restart()
            transform: Translate { id: lift }
            ParallelAnimation {
                id: rise
                NumberAnimation { target: lift; property: "y"; from: 10; to: 0; duration: 240; easing.type: Easing.OutCubic }
            }
        }
        RowLayout {
            Layout.alignment: Qt.AlignRight
            spacing: 14
            ColumnLayout {
                spacing: 0
                Text {
                    Layout.alignment: Qt.AlignRight
                    Layout.maximumWidth: 420
                    text: Theme.Media.title
                    color: Theme.Shizuku.fg
                    font.family: Theme.Fonts.family; font.pixelSize: 17; font.weight: Font.Bold
                    elide: Text.ElideRight
                }
                Text {
                    Layout.alignment: Qt.AlignRight
                    Layout.maximumWidth: 420
                    text: Theme.Media.artist
                    color: Theme.Shizuku.fgDim
                    font.family: Theme.Fonts.family; font.pixelSize: 14; font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
            }
            ClippingRectangle {
                visible: Theme.Media.art !== ""
                implicitWidth: 52; implicitHeight: 52; radius: 12
                color: Theme.Shizuku.surface
                Image {
                    anchors.fill: parent
                    source: root.visible ? Theme.Media.art : ""
                    sourceSize.width: 104
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }
        }
    }
}
