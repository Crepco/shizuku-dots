import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import "../" as Theme
import "../dashboard"

Item {
    id: root
    signal leave()
    focus: true
    Component.onCompleted: { Theme.Lyrics.stage = true; forceActiveFocus(); wake() }
    Component.onDestruction: Theme.Lyrics.stage = false

    readonly property var player: Theme.Media.player
    readonly property real lean: Theme.Shizuku.lean
    readonly property real seam: width * 0.30          // where the cover ends, halfway down
    readonly property color ink: "#f7f1f0"
    readonly property bool sung: Theme.Lyrics.have

    property real intro: 0
    NumberAnimation on intro { from: 0; to: 1; duration: 620; easing.type: Easing.OutCubic }

    // the controls and the pointer leave after a moment of quiet
    property bool awake: true
    function wake() { awake = true; doze.restart() }
    Timer { id: doze; interval: 2600; onTriggered: if (!seekMa.pressed && Theme.Media.playing) root.awake = false }
    Connections { target: Theme.Media; function onPlayingChanged() { root.wake() } }

    function seekBy(s) { if (player?.canSeek) player.position = Math.max(0, Math.min(Theme.Media.length, player.position + s)) }
    Keys.onPressed: e => {
        switch (e.key) {
        case Qt.Key_Escape: case Qt.Key_Q: root.leave(); break
        case Qt.Key_Space: player?.togglePlaying(); break
        case Qt.Key_Left: seekBy(-5); break
        case Qt.Key_Right: seekBy(5); break
        case Qt.Key_N: player?.next(); break
        case Qt.Key_P: player?.previous(); break
        default: return
        }
        wake(); e.accepted = true
    }

    // ── the room: the cover's colours, drawn tiny and spread wide ──
    Item {
        width: 240; height: 135
        scale: root.width / 240 * 1.15; transformOrigin: Item.TopLeft
        x: -root.width * 0.07; y: -root.height * 0.07
        Image { id: art; anchors.fill: parent; source: Theme.Media.art; sourceSize.width: 48; fillMode: Image.PreserveAspectCrop; asynchronous: true; visible: false }
        MultiEffect {
            anchors.fill: parent; source: art
            blurEnabled: true; blur: 1; blurMax: 48; autoPaddingEnabled: false
            saturation: -0.12
            opacity: art.status === Image.Ready ? 0.75 : 0
            Behavior on opacity { NumberAnimation { duration: 500 } }
        }
    }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.rgba(0.05, 0.04, 0.06, 0.30) }
            GradientStop { position: 1; color: Qt.rgba(0.05, 0.04, 0.06, 0.66) }
        }
    }

    // ── the music, along the bottom ──
    Row {
        id: sky
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 220
        readonly property int n: 32
        opacity: Theme.Beat.bars.length ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 400 } }
        Repeater {
            model: sky.n * 2
            Item {
                required property int index
                readonly property int band: index < sky.n ? sky.n - 1 - index : index - sky.n
                width: sky.width / (sky.n * 2); height: sky.height
                Rectangle {      // leaning like everything else; plain rectangles stay cheap at 24 fps
                    x: 2; y: parent.height - height
                    width: parent.width - 4; height: 5 + Theme.Beat.at(parent.band) * 190
                    radius: 2; antialiasing: true
                    color: Theme.Shizuku.alpha(Theme.Media.accent, 0.20)
                    transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -root.lean, 0, 0,  0, 1, 0, 0,  0, 0, 1, 0,  0, 0, 0, 1) }
                }
            }
        }
    }

    // ── the record, half out of its sleeve ──
    Record {
        id: record
        width: Math.min(root.height * 0.62, 680)
        x: root.seam - width * (0.86 - 0.42 * root.intro)
        y: (root.height - height) / 2 - 40
        label: 0.42
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.player?.togglePlaying() }
    }

    // ── the sleeve ──
    Theme.Pane {
        x: -root.width * 0.12 - (1 - root.intro) * 260
        width: root.seam + root.width * 0.12; height: root.height
        Rectangle { anchors.fill: parent; color: Theme.Shizuku.surfaceAlt }
        Image {
            // the picture fills what can be seen of the pane, not the part off screen
            x: root.width * 0.12; width: parent.width - x; height: parent.height
            source: Theme.Media.art
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            opacity: status === Image.Ready ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 400 } }
        }
        Text { anchors.centerIn: parent; visible: Theme.Media.art === ""; text: "󰎈"; color: Theme.Shizuku.muted; font.family: Theme.Fonts.mono; font.pixelSize: 160 }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.45; color: "transparent" }
                GradientStop { position: 1; color: Qt.rgba(0.05, 0.04, 0.06, 0.72) }
            }
        }
    }
    Theme.Slit { at: root.seam - (1 - root.intro) * 260; width: 3; color: Theme.Media.accent }

    // ── words ──
    Item {
        id: words
        x: root.seam + record.width * 0.62 + 40
        width: root.width - x - 70
        y: 0; height: root.height
        opacity: root.intro
        readonly property real mid: height * 0.43
        readonly property real step: 96
        // where the song is, in lines; eases from one to the next
        property real pos: Theme.Lyrics.idx
        Behavior on pos { NumberAnimation { duration: 460; easing.type: Easing.OutCubic } }

        Repeater {
            model: root.sung ? Theme.Lyrics.lines : []
            Text {
                id: line
                required property var modelData
                required property int index
                readonly property real off: index - words.pos
                readonly property real near: Math.max(0, 1 - Math.abs(off))        // 1 on the line being sung
                visible: Math.abs(off) < 4.6
                y: words.mid + off * words.step - height / 2 + (off > 0 ? 16 : -16) * Math.min(1, Math.abs(off))
                // everything follows the slope of the cut
                x: -root.lean * (y + height / 2 - words.mid)
                width: words.width
                transformOrigin: Item.Left
                scale: 0.60 + 0.40 * near
                opacity: near + (1 - near) * Math.max(0, 0.50 - 0.105 * Math.abs(off))
                text: modelData[1] || "♪"
                textFormat: Text.PlainText
                color: root.ink
                font.family: Theme.Fonts.family; font.pixelSize: 50; font.weight: Font.Black
                wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; lineHeight: 0.92
                MouseArea { anchors.fill: parent; enabled: root.player?.canSeek ?? false; cursorShape: Qt.PointingHandCursor; onClicked: root.player.position = line.modelData[0] + 0.05 }
            }
        }
        // nothing to sing along to: the title is the show
        Column {
            visible: !root.sung
            y: words.mid - height / 2
            width: parent.width
            spacing: 6
            Text {
                width: parent.width
                text: root.player?.trackTitle ? Theme.Media.title : "Nothing playing"
                textFormat: Text.PlainText
                color: root.ink
                font.family: Theme.Fonts.family; font.pixelSize: 76; font.weight: Font.Black
                wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight; lineHeight: 0.9
            }
            Text { width: parent.width; text: Theme.Media.artist; textFormat: Text.PlainText; color: Theme.Media.accent; font.family: Theme.Fonts.family; font.pixelSize: 30; font.weight: Font.ExtraBold; elide: Text.ElideRight }
            Text { visible: Theme.Lyrics.loading; text: "Looking for the words…"; color: root.ink; opacity: 0.6; font.family: Theme.Fonts.family; font.pixelSize: 18; font.weight: Font.DemiBold }
        }
    }

    // ── what it is, on the sleeve ──
    Column {
        anchors { left: parent.left; bottom: parent.bottom; leftMargin: 44; bottomMargin: 40 }
        opacity: root.intro
        width: root.width * 0.19
        spacing: 0
        visible: root.sung
        Text { width: parent.width; text: Theme.Media.title; textFormat: Text.PlainText; color: root.ink; font.family: Theme.Fonts.family; font.pixelSize: 28; font.weight: Font.Black; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; lineHeight: 0.95 }
        Text { width: parent.width; text: Theme.Media.artist; textFormat: Text.PlainText; color: Theme.Media.accent; font.family: Theme.Fonts.family; font.pixelSize: 17; font.weight: Font.ExtraBold; elide: Text.ElideRight }
    }

    // ── controls: only while you are there ──
    Item {
        id: deck
        anchors { left: words.left; right: words.right; bottom: parent.bottom; bottomMargin: 46 }
        anchors.leftMargin: -root.lean * root.height * 0.42
        height: 84
        opacity: root.awake ? root.intro : 0
        Behavior on opacity { NumberAnimation { duration: 260 } }
        transform: Translate { y: root.awake ? 0 : 14; Behavior on y { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } } }

        Theme.Dancer {
            anchors.bottom: seek.verticalCenter; anchors.bottomMargin: 1
            x: seek.frac * seek.width - width / 2
            who: Theme.Prefs.get("shell", "mediaDancer", "shigure")
            size: 92; hop: 8
        }
        Item {
            id: seek
            width: parent.width; height: 22
            property real drag: -1
            readonly property real frac: drag >= 0 ? drag : Theme.Media.progress
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width; height: 4; radius: 2; color: Qt.rgba(1, 1, 1, 0.18)
                Rectangle { width: parent.width * seek.frac; height: 4; radius: 2; color: Theme.Media.accent }
            }
            MouseArea {
                id: seekMa
                anchors.fill: parent; anchors.topMargin: -6; anchors.bottomMargin: -6
                enabled: (root.player?.canSeek ?? false) && Theme.Media.length > 0
                cursorShape: Qt.PointingHandCursor
                function f(x) { return Math.max(0, Math.min(1, x / width)) }
                onPressed: m => seek.drag = f(m.x)
                onPositionChanged: m => { if (pressed) seek.drag = f(m.x) }
                onReleased: { root.player.position = seek.drag * Theme.Media.length; seek.drag = -1; root.wake() }
            }
        }
        RowLayout {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            spacing: 10
            RoundBtn { glyph: "󰒮"; implicitWidth: 40; onTapped: root.player?.previous() }
            RoundBtn { glyph: Theme.Media.playing ? "󰏤" : "󰐊"; big: true; implicitWidth: 50; onTapped: root.player?.togglePlaying() }
            RoundBtn { glyph: "󰒭"; implicitWidth: 40; onTapped: root.player?.next() }
            Text {
                Layout.leftMargin: 12
                text: Theme.Media.fmt(seek.frac * Theme.Media.length) + " / " + Theme.Media.fmt(Theme.Media.length)
                color: root.ink; opacity: 0.75
                font.family: Theme.Fonts.mono; font.pixelSize: 13; font.weight: Font.Bold
            }
            Item { Layout.fillWidth: true }
            Text { text: "esc  leave"; color: root.ink; opacity: 0.55; font.family: Theme.Fonts.family; font.pixelSize: 13; font.weight: Font.DemiBold }
        }
    }

    HoverHandler {
        property point last
        onPointChanged: { const p = point.position; if (Math.hypot(p.x - last.x, p.y - last.y) > 3) { last = p; root.wake() } }
        cursorShape: root.awake ? Qt.ArrowCursor : Qt.BlankCursor
    }
}
