import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import Quickshell.Widgets
import "../" as Theme
import "../dashboard"

// What the centre island shows at rest. It follows what is going on:
//   nothing       → date · clock
//   recording     → red dot · time so far · stop · clock
//   music playing → small spinning record · title · clock · live bars
//   a timer         → ring · time left · what for · clock, and buttons when it rings
//   volume, brightness, charger → chip · level · number, for a moment
// The island eases to whatever width this asks for.
Item {
    id: root
    property string screenName: ""
    readonly property bool live: Theme.Prefs.get("shell", "liveIsland", true)
    readonly property bool osd: Theme.OsdState.active && Theme.OsdState.inIsland
        && screenName === (Hyprland.focusedMonitor?.name ?? screenName)

    // a paused song stays for a few seconds, so it can be resumed from here
    readonly property bool playing: Theme.Media.playing
    property bool lingering: false
    onPlayingChanged: { lingering = !playing; if (lingering) linger.restart(); else linger.stop() }
    Timer { id: linger; interval: 6000; onTriggered: root.lingering = false }
    readonly property bool rec: Theme.Shots.recording
    readonly property bool ring: !rec && Theme.Timers.ringing !== null
    readonly property bool music: !rec && !ring && live && !!Theme.Media.player?.trackTitle && (playing || lingering)
        && Theme.Shizuku.entrance >= 1

    readonly property bool timer: !rec && !music && (ring || Theme.Timers.any)

    // a new song introduces itself: the island widens and adds the artist for a moment
    property bool announcing: false
    Timer { id: introduce; interval: 4200; onTriggered: root.announcing = false }
    Connections {
        target: Theme.Media
        function onTitleChanged() { if (root.playing) { root.announcing = true; introduce.restart(); hop.restart() } }
    }

    height: 34
    implicitWidth: osd ? osdRow.implicitWidth + 12 : rec ? recRow.implicitWidth + 12 : timer ? timerRow.implicitWidth + 12 : music ? musicRow.implicitWidth + 12 : clock.implicitWidth

    component Fade: Behavior { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

    Clock {
        id: clock
        anchors.centerIn: parent
        opacity: root.osd || root.music || root.rec || root.timer ? 0 : 1
        visible: opacity > 0
        Fade on opacity {}
    }

    // ── now playing ──
    RowLayout {
        id: musicRow
        anchors.centerIn: parent
        height: 26
        spacing: 9
        opacity: root.music && !root.osd ? 1 : 0
        visible: opacity > 0
        Fade on opacity {}

        // record with its progress ring; click it to pause or resume
        Item {
            implicitWidth: 24; implicitHeight: 24
            Ring {
                anchors.fill: parent
                thickness: 2
                accent: Theme.Media.accent
                // in steps the eye can see at this size; finer ones would redraw the bar for nothing
                value: root.music ? Math.round(Theme.Media.progress * 72) / 72 : 0
            }
            ClippingRectangle {
                anchors.centerIn: parent
                width: 18; height: 18; radius: 9
                color: Theme.Shizuku.surface
                rotation: Theme.Beat.spin
                Image {
                    anchors.fill: parent
                    source: root.music ? Theme.Media.art : ""
                    sourceSize.width: 48
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    opacity: recMa.containsMouse || !root.playing ? 0.3 : 1
                }
            }
            Text {
                anchors.centerIn: parent
                visible: recMa.containsMouse || !root.playing || Theme.Media.art === ""
                text: Theme.Media.art === "" && root.playing && !recMa.containsMouse ? "󰎈" : root.playing ? "󰏤" : "󰐊"
                color: Theme.Shizuku.fg
                font.family: Theme.Fonts.mono
                font.pixelSize: 11
            }
            MouseArea {
                id: recMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Theme.Media.player?.togglePlaying()
            }
        }

        Text {
            Layout.maximumWidth: root.announcing ? 300 : 190
            text: Theme.Media.title
            color: titleMa.containsMouse ? Theme.Shizuku.peach : Theme.Shizuku.fg
            font.family: Theme.Fonts.family
            font.pixelSize: Theme.Fonts.sizeSm + 1
            font.weight: Font.DemiBold
            elide: Text.ElideRight
            Behavior on color { ColorAnimation { duration: 120 } }
            transform: Translate { id: titleLift }
            NumberAnimation { id: hop; target: titleLift; property: "y"; from: 14; to: 0; duration: 300; easing.type: Easing.OutBack }
            MouseArea {
                id: titleMa
                anchors.fill: parent
                anchors.margins: -5
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Theme.Controls.toggle("media")
            }
        }

        Text {
            Layout.maximumWidth: 180
            visible: root.announcing && text !== ""
            text: Theme.Media.artist
            color: Theme.Media.accent
            font.family: Theme.Fonts.family
            font.pixelSize: Theme.Fonts.sizeSm + 1
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }

        // five bars, lows in the middle
        Row {
            id: wave
            Layout.alignment: Qt.AlignVCenter
            Layout.preferredHeight: 14
            spacing: 2
            Repeater {
                model: [9, 4, 1, 6, 13]
                Rectangle {
                    required property int modelData
                    anchors.verticalCenter: parent.verticalCenter
                    width: 2.5; radius: 1.25
                    height: 3 + Theme.Beat.at(modelData) * 11
                    color: Theme.Media.accent
                }
            }
        }

        TimerRow { visible: Theme.Timers.any; short: true }

        // someone always dances along
        Theme.Dancer {
            Layout.alignment: Qt.AlignVCenter
            who: root.music ? "kanna" : ""
            shown: root.music
            size: 30
            hop: 3
        }

        Text {
            text: clock.currentTime
            color: Theme.Shizuku.cream
            font.family: Theme.Fonts.mono
            font.pixelSize: Theme.Fonts.sizeMd
            font.weight: Font.DemiBold
            MouseArea {
                anchors.fill: parent
                anchors.margins: -5
                cursorShape: Qt.PointingHandCursor
                onClicked: Theme.Controls.toggle("clock")
            }
        }
    }

    RecRow {
        id: recRow
        anchors.centerIn: parent
        opacity: root.rec && !root.osd ? 1 : 0
        visible: opacity > 0
        Fade on opacity {}
    }

    RowLayout {
        id: timerRow
        anchors.centerIn: parent
        height: 26
        spacing: 14
        opacity: root.timer && !root.osd ? 1 : 0
        visible: opacity > 0
        Fade on opacity {}
        TimerRow { TapHandler { enabled: !root.ring; onTapped: Theme.Controls.toggle("inbox") } }
        Text {
            text: clock.currentTime
            color: Theme.Shizuku.cream
            font.family: Theme.Fonts.mono; font.pixelSize: Theme.Fonts.sizeMd; font.weight: Font.DemiBold
            MouseArea { anchors.fill: parent; anchors.margins: -5; cursorShape: Qt.PointingHandCursor; onClicked: Theme.Controls.toggle("clock") }
        }
    }

    // ── volume / brightness / charger ──
    RowLayout {
        id: osdRow
        readonly property bool arranging: Theme.OsdState.type === "layout"
        anchors.centerIn: parent
        height: 26
        spacing: 10
        opacity: root.osd ? 1 : 0
        visible: opacity > 0
        Fade on opacity {}
        Rectangle {
            implicitWidth: 24; implicitHeight: 24; radius: 12
            color: Theme.OsdState.tone
            Theme.LayoutGlyph { visible: osdRow.arranging; anchors.centerIn: parent; width: 14; height: 10; layout: Theme.Layouts.shown; color: Theme.Shizuku.bg }
            Text {
                visible: !osdRow.arranging
                anchors.centerIn: parent
                text: Theme.OsdState.icon
                color: Theme.Shizuku.bg
                font.family: Theme.Fonts.mono
                font.pixelSize: 14
            }
        }
        Text {
            visible: osdRow.arranging
            rightPadding: 10
            text: Theme.Layouts.nameOf(Theme.Layouts.shown)
            color: Theme.Shizuku.fg
            font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd; font.weight: Font.Bold
        }
        Rectangle {
            visible: !osdRow.arranging
            implicitWidth: 170; implicitHeight: 6; radius: 3
            color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.12)
            Rectangle {
                width: parent.width * Math.min(1, Math.max(0, Theme.OsdState.value / 100))
                height: parent.height; radius: 3
                color: Theme.OsdState.tone
                Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
            }
        }
        Text {
            visible: !osdRow.arranging
            Layout.preferredWidth: 28
            horizontalAlignment: Text.AlignRight
            text: Theme.OsdState.muted ? "off" : Math.round(Theme.OsdState.value)
            color: Theme.OsdState.muted ? Theme.Shizuku.muted : Theme.Shizuku.fg
            font.family: Theme.Fonts.mono
            font.pixelSize: Theme.Fonts.sizeMd
            font.weight: Font.Bold
        }
    }
}
