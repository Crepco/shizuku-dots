import QtQuick
import Quickshell
import Quickshell.Widgets
import "../" as Theme
import "../sora"

// What is playing: a turning record in a ring of sound, and one of the dancers on
// the line below. The line above is the song itself: drag along it to seek. Folded,
// only the record stays, a size smaller, above the status icons.
Item {
    id: root
    required property var desk
    readonly property var p: Theme.Media.player
    readonly property real o: desk.o
    readonly property real clear: Math.max(0, o * 2 - 1)       // what only the open column has

    // ── the line it runs along ──
    Item {
        id: seek
        x: 22; width: 280; height: 20; y: -9
        opacity: root.clear
        property real drag: -1
        readonly property bool hot: sma.containsMouse || drag >= 0
        readonly property real at: drag >= 0 ? drag : Theme.Media.progress
        Rectangle { y: 9; width: parent.width; height: 1; color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.12) }
        Rectangle { y: seek.hot ? 8 : 8.5; height: seek.hot ? 3 : 2; radius: 1; width: parent.width * seek.at; color: Theme.Media.accent; visible: Theme.Media.length > 0 }
        Rectangle { x: parent.width * seek.at - 5; y: 4.5; width: 10; height: 10; radius: 5; color: Theme.Media.accent; scale: seek.hot && Theme.Media.length > 0 ? 1 : 0; Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } } }
        MouseArea {
            id: sma
            anchors.fill: parent; hoverEnabled: true
            enabled: (root.p?.canSeek ?? false) && Theme.Media.length > 0
            cursorShape: Qt.PointingHandCursor
            function part(e) { return Math.max(0, Math.min(1, e.x / width)) }
            onPressed: e => seek.drag = part(e)
            onPositionChanged: e => { if (pressed) seek.drag = part(e) }
            onReleased: { root.p.position = seek.drag * Theme.Media.length; seek.drag = -1 }
        }
    }

    // ── the record ──
    Item {
        id: disc
        readonly property real size: root.desk.mix(32, 58)
        x: root.desk.mix(24, 62) - 50; width: 100; height: 100
        y: root.desk.mix(root.desk.h - 236 - root.y, 62) - 50
        Repeater {
            model: root.clear > 0 ? 52 : 0
            Item {
                required property int index
                readonly property int band: index < 26 ? index : 51 - index
                anchors.centerIn: parent
                rotation: (index + 0.5) * 360 / 52
                Rectangle { x: -1.25; y: -33.5 - height; width: 2.5; radius: 1.2; height: 3 + Theme.Beat.at(parent.band) * 11; color: Theme.Media.accent; opacity: root.clear * (Theme.Media.playing ? 0.95 : 0.4) }
            }
        }
        ClippingRectangle {
            anchors.centerIn: parent
            width: disc.size; height: width; radius: width / 2
            color: Theme.Shizuku.surface
            Sym { anchors.centerIn: parent; size: disc.size * 0.42; text: "\u{F075A}"; color: Theme.Shizuku.muted; visible: Theme.Media.art === "" }
            Image { anchors.fill: parent; rotation: Theme.Beat.spin; source: Theme.Media.art; sourceSize.width: 116; fillMode: Image.PreserveAspectCrop; asynchronous: true }
            Rectangle { anchors.centerIn: parent; width: disc.size * 0.17; height: width; radius: width / 2; color: Theme.Shizuku.bg }
        }
        MouseArea { anchors.centerIn: parent; width: disc.size + 8; height: width; cursorShape: Qt.PointingHandCursor; onClicked: root.o > 0.5 ? Theme.Controls.stageRequested() : root.p?.togglePlaying() }
    }

    Item {
        opacity: root.clear
        visible: opacity > 0
        anchors.fill: parent
        Column {
            id: words
            x: 122; y: 20; width: 180
            Say { width: parent.width; size: 14; font.weight: Font.DemiBold; textFormat: Text.PlainText; text: Theme.Media.title }
            Say {
                width: parent.width; size: 14; color: Theme.Shizuku.muted; font.features: ({ tnum: 1 }); textFormat: Text.PlainText
                text: seek.hot && Theme.Media.length > 0 ? Theme.Media.fmt(seek.at * Theme.Media.length) + " of " + Theme.Media.fmt(Theme.Media.length) : Theme.Media.artist
            }
        }
        MouseArea { anchors.fill: words; cursorShape: Qt.PointingHandCursor; onClicked: Theme.Controls.toggle("media") }      // the words of it
        Row {
            x: 113; y: 65; spacing: 5
            component Btn: Tap { property string g; property int s: 21; width: 36; height: 34; radius: 9; Sym { anchors.centerIn: parent; size: parent.s; text: parent.g; color: parent.hot ? Theme.Shizuku.fg : Theme.Shizuku.fgDim } }
            Btn { g: "\u{F04AE}"; onTapped: root.p.previous() }
            Btn { g: Theme.Media.playing ? "\u{F03E4}" : "\u{F040A}"; s: 23; onTapped: root.p.togglePlaying() }
            Btn { g: "\u{F04AD}"; onTapped: root.p.next() }
        }
        Theme.Dancer { anchors { right: parent.right; rightMargin: 20; bottom: parent.bottom } who: Theme.Crew.walker(0); size: 74; hop: 5 }
    }
}
