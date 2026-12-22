import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Mpris
import "../" as Theme
import "../dashboard"

// The cover inside a ring of sound, what is playing, and the words as they are sung.
Item {
    id: root
    implicitWidth: 860
    implicitHeight: 292
    Cava { id: cava }
    Component.onCompleted: Theme.Lyrics.tab = true
    Component.onDestruction: Theme.Lyrics.tab = false
    readonly property var p: Theme.Media.player

    Item {
        id: ring
        x: 4; width: 288; height: 288
        readonly property int n: cava.bars.length || 56
        Repeater {
            model: ring.n * 2
            Item {
                required property int index
                readonly property int band: index < ring.n ? index : ring.n * 2 - 1 - index
                anchors.centerIn: parent
                rotation: (index + 0.5) * 180 / ring.n
                Rectangle {
                    x: -1.5; y: -92 - height
                    width: 3; radius: 1.5
                    height: 5 + (cava.bars[parent.band] ?? 0) * 0.44
                    color: Theme.Media.accent
                }
            }
        }
        ClippingRectangle {
            anchors.centerIn: parent; width: 164; height: 164; radius: 82
            color: Theme.Shizuku.surface
            Sym { anchors.centerIn: parent; size: 48; text: "\u{F075A}"; color: Theme.Shizuku.borderMid }
            Image { anchors.fill: parent; source: Theme.Media.art; sourceSize.width: 328; fillMode: Image.PreserveAspectCrop; asynchronous: true }
        }
        MouseArea { anchors.centerIn: parent; width: 164; height: 164; cursorShape: Qt.PointingHandCursor; onClicked: { Theme.Controls.close(); Theme.Controls.stageRequested() } }
    }

    Column {
        x: 316; width: 280
        anchors.verticalCenter: parent.verticalCenter
        Say { width: parent.width; horizontalAlignment: Text.AlignHCenter; size: 20; font.weight: Font.Bold; text: root.p ? Theme.Media.title : "Nothing playing"; wrapMode: Text.WordWrap; maximumLineCount: 2 }
        Say { width: parent.width; topPadding: 4; horizontalAlignment: Text.AlignHCenter; size: 14; color: Theme.Media.accent; text: Theme.Media.artist }
        Say { width: parent.width; topPadding: 2; horizontalAlignment: Text.AlignHCenter; size: 12; color: Theme.Shizuku.muted; text: Theme.Media.album; visible: text !== "" }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            topPadding: 18; spacing: 10
            visible: root.p !== null
            Tap { width: 42; height: 46; radius: 14; anchors.verticalCenter: undefined; onTapped: root.p.previous(); Sym { anchors.centerIn: parent; size: 23; text: "\u{F04AE}" } }
            Tap { width: 60; height: 46; radius: 14; on: true; fillOn: Theme.Media.accent; onTapped: root.p.togglePlaying(); Sym { anchors.centerIn: parent; size: 25; text: Theme.Media.playing ? "\u{F03E4}" : "\u{F040A}"; color: Theme.Shizuku.bg } }
            Tap { width: 42; height: 46; radius: 14; onTapped: root.p.next(); Sym { anchors.centerIn: parent; size: 23; text: "\u{F04AD}" } }
        }
        // the seek bar: a solid part, a gap, and what is left
        Item {
            width: parent.width; height: 50
            visible: Theme.Media.length > 0
            Item {
                id: seek
                y: 22; width: parent.width; height: 6
                property real drag: -1
                readonly property real at: drag >= 0 ? drag : Theme.Media.progress
                Rectangle { width: Math.max(6, parent.width * seek.at - 6); height: 6; radius: 3; color: Theme.Media.accent }
                Rectangle { x: parent.width * seek.at + 6; width: Math.max(0, parent.width - x); height: 6; radius: 3; color: Theme.Shizuku.surface }
                Rectangle { x: parent.width * seek.at - 2; y: -6; width: 4; height: 18; radius: 2; color: Theme.Media.accent }
                MouseArea {
                    anchors { fill: parent; margins: -10 }
                    cursorShape: Qt.PointingHandCursor
                    enabled: root.p?.canSeek ?? false
                    function part(e) { return Math.max(0, Math.min(1, (e.x - 10) / seek.width)) }
                    onPressed: e => seek.drag = part(e)
                    onPositionChanged: e => { if (pressed) seek.drag = part(e) }
                    onReleased: { root.p.position = seek.drag * Theme.Media.length; seek.drag = -1 }
                }
            }
            Say { y: 34; size: 11; color: Theme.Shizuku.muted; text: Theme.Media.fmt(Theme.Media.position) }
            Say { y: 34; anchors.right: parent.right; size: 11; color: Theme.Shizuku.muted; text: Theme.Media.fmt(Theme.Media.length) }
        }
    }

    Item {
        x: 620; width: 240; height: parent.height
        readonly property bool sung: Theme.Lyrics.have
        id: words
        Theme.Dancer { id: she; anchors.horizontalCenter: parent.horizontalCenter; y: words.sung ? 14 : 70; who: Theme.Crew.walker(2); size: words.sung ? 124 : 148; hop: 12 }
        Column {
            visible: words.sung
            anchors { left: parent.left; right: parent.right; top: she.bottom; topMargin: 14 }
            spacing: 8
            Say { id: sing; width: parent.width; horizontalAlignment: Text.AlignHCenter; size: 17; font.weight: Font.Bold; wrapMode: Text.WordWrap; maximumLineCount: 3; text: Theme.Lyrics.current
                onTextChanged: up.restart()
                NumberAnimation on opacity { id: up; from: 0.2; to: 1; duration: 240 } }
            Say { width: parent.width; horizontalAlignment: Text.AlignHCenter; size: 13; color: Theme.Shizuku.muted; wrapMode: Text.WordWrap; maximumLineCount: 2; text: Theme.Lyrics.next }
        }
    }
}
