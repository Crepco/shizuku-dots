import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import "../" as Theme
import "../sky"

// Dashboard tab. One band cut into three slices (the time on the wallpaper, the
// sky outside, the record that is on) and the week underneath; volume and
// brightness stand on the right. Anything with a tab of its own stays there.
RowLayout {
    id: root
    spacing: 14
    height: implicitHeight

    property var now: new Date()
    readonly property bool song: !!Theme.Media.player?.trackTitle
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }
    ColumnLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: 338
        spacing: 14

        // ── the band ──
        ClippingRectangle {
            id: band
            Layout.fillWidth: true
            Layout.preferredHeight: 262
            radius: 12
            color: Theme.Shizuku.surface
            readonly property real a: 330            // where the seams cross, halfway down
            readonly property real b: 532

            // you and the time, on the wallpaper
            Theme.Pane {
                x: -60; width: band.a + 60; height: band.height
                Image {
                    anchors.fill: parent
                    source: "file://" + Theme.Shizuku.wallStill
                    sourceSize.width: 960
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    opacity: status === Image.Ready ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 160 } }
                }
                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop { position: 0; color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.06) }
                        GradientStop { position: 0.45; color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.12) }
                        GradientStop { position: 0.70; color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.66) }
                        GradientStop { position: 1; color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.94) }
                    }
                }
            }
            Row {
                x: 20; anchors.bottom: parent.bottom; anchors.bottomMargin: 2
                Text {
                    text: (root.now.getHours() % 12 || 12) + ":"
                    color: Theme.Shizuku.fg
                    font.family: Theme.Fonts.family; font.pixelSize: 88; font.weight: Font.Black; font.letterSpacing: -4
                }
                Text {
                    text: String(root.now.getMinutes()).padStart(2, "0")
                    color: Theme.Shizuku.peach
                    font.family: Theme.Fonts.family; font.pixelSize: 88; font.weight: Font.Black; font.letterSpacing: -4
                }
            }
            // standing across the seam, music or not
            Theme.Dancer { x: band.a - width / 2; anchors.bottom: parent.bottom; anchors.bottomMargin: 98; who: Theme.Crew.walker(0); size: 84; z: 1 }

            // the sky
            Theme.Pane {
                id: skyPane
                x: band.a; width: band.b - band.a; height: band.height
                Sky { anchors.fill: parent }
                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop { position: 0.35; color: "transparent" }
                        GradientStop { position: 1; color: Theme.Shizuku.alpha("#15131a", 0.62) }
                    }
                }
                Rectangle { anchors.fill: parent; color: "white"; opacity: skyMa.containsMouse ? 0.05 : 0; Behavior on opacity { NumberAnimation { duration: 140 } } }
            }
            Column {
                x: band.a + 6; anchors.bottom: parent.bottom; anchors.bottomMargin: 14
                spacing: -5
                Text {
                    text: Theme.Weather.ready ? Math.round(Theme.Weather.temp) + "°" : "--°"
                    color: "#f6f1f0"
                    font.family: Theme.Fonts.family; font.pixelSize: 58; font.weight: Font.Black; font.letterSpacing: -2
                }
                Text {
                    text: Theme.Weather.ready ? Theme.Weather.label : "Waiting for the sky"
                    color: "#f6f1f0"
                    font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd; font.weight: Font.ExtraBold
                }
            }
            MouseArea { id: skyMa; x: band.a; width: band.b - band.a; height: band.height; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Theme.Controls.show("weather") }

            // the record
            Theme.Pane {
                x: band.b; width: band.width - band.b + 60; height: band.height
                Rectangle { anchors.fill: parent; color: Theme.Shizuku.surfaceAlt }
                Image {
                    id: art
                    anchors.fill: parent
                    source: Theme.Media.art
                    sourceSize.width: 64
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    visible: false
                }
                MultiEffect {
                    anchors.fill: parent
                    source: art
                    blurEnabled: true; blur: 1; blurMax: 64; blurMultiplier: 1.4
                    autoPaddingEnabled: false
                    opacity: art.status === Image.Ready ? 0.8 : 0
                    Behavior on opacity { NumberAnimation { duration: 320 } }
                }
                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop { position: 0; color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.12) }
                        GradientStop { position: 0.5; color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.55) }
                        GradientStop { position: 1; color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.90) }
                    }
                }
            }
            Record {        // leaning out of the corner
                opacity: root.song ? 1 : 0.5
                width: 196
                x: band.width - 132; y: -66
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Theme.Controls.show("media") }
            }
            ColumnLayout {
                anchors { right: parent.right; bottom: parent.bottom; rightMargin: 16; bottomMargin: 14 }
                width: band.width - band.b - 28
                spacing: 1
                Text {
                    Layout.fillWidth: true
                    text: root.song ? Theme.Media.title : "Nothing playing"
                    color: Theme.Shizuku.fg
                    font.family: Theme.Fonts.family; font.pixelSize: 17; font.weight: Font.ExtraBold
                    elide: Text.ElideRight
                }
                Text {
                    Layout.fillWidth: true
                    visible: root.song
                    text: Theme.Media.artist
                    color: Theme.Shizuku.fgDim
                    font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm; font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                Rectangle {
                    visible: root.song
                    Layout.fillWidth: true; Layout.topMargin: 10; Layout.bottomMargin: 10
                    implicitHeight: 3; radius: 1.5
                    color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.14)
                    Rectangle { width: parent.width * Theme.Media.progress; height: 3; radius: 1.5; color: Theme.Media.accent }
                }
                RowLayout {
                    spacing: 8
                    Layout.topMargin: root.song ? 0 : 8
                    RoundBtn { glyph: Theme.Media.playing ? "󰏤" : "󰐊"; big: true; onTapped: Theme.Media.player?.togglePlaying() }
                    RoundBtn { visible: root.song; glyph: "󰒮"; onTapped: Theme.Media.player?.previous() }
                    RoundBtn { visible: root.song; glyph: "󰒭"; onTapped: Theme.Media.player?.next() }
                }
            }

            Theme.Slit { at: band.a }
            Theme.Slit { at: band.b }
        }

        WeekRail { Layout.fillWidth: true; Layout.fillHeight: true; today: root.now }
    }

    // ── volume + brightness ──
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real vol: (sink?.audio?.volume ?? 0) * 100
    readonly property bool muted: sink?.audio?.muted ?? false
    PwObjectTracker { objects: root.sink ? [root.sink] : [] }

    RowLayout {
        Layout.preferredWidth: 104
        Layout.maximumWidth: 104
        Layout.fillHeight: true
        spacing: 10
        VSlider {
            Layout.fillHeight: true
            icon: root.muted || root.vol === 0 ? "󰝟" : root.vol < 35 ? "󰕿" : root.vol < 70 ? "󰖀" : "󰕾"
            dimmed: root.muted
            accent: Theme.Shizuku.peach
            value: root.vol
            onMoved: v => { if (root.sink) { root.sink.audio.volume = v / 100; if (root.muted && v > 0) root.sink.audio.muted = false } }
            onIconClicked: if (root.sink) root.sink.audio.muted = !root.muted
        }
        VSlider {
            Layout.fillHeight: true
            icon: Theme.Brightness.percent < 35 ? "󰃞" : Theme.Brightness.percent < 70 ? "󰃟" : "󰃠"
            from: 1
            accent: Theme.Shizuku.cream
            value: Theme.Brightness.percent
            onMoved: v => Theme.Brightness.setPercent(v)
        }
    }
}
