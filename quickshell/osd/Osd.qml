// Volume / brightness / charger feedback. The centre island shows it (bar/LiveClock.qml);
// this floating card stands in when the bar is hidden: focus mode or a fullscreen window.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../" as Theme

Scope {
    id: root
    readonly property var osd: Theme.OsdState

    // one line: round chip (as on the Controls tiles) · bar · number
    LazyLoader {
        active: root.osd.active && !root.osd.inIsland
        PanelWindow {
            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
            anchors { bottom: true }
            margins.bottom: 56

            implicitWidth: 312
            implicitHeight: 72
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            mask: Region {}      // never in the way of a click

            Rectangle {
                id: card
                property real enter: 0
                NumberAnimation on enter { from: 0; to: 1; duration: 180; easing.type: Easing.OutCubic }
                width: parent.width; height: 56
                y: 4 + 12 * (1 - enter)
                opacity: enter
                radius: Theme.Shizuku.radiusMd
                color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.80)
                border.color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.09)
                border.width: 1

                readonly property color tone: root.osd.tone
                readonly property bool layout: root.osd.type === "layout"

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 11; anchors.rightMargin: 16
                    spacing: 14

                    Rectangle {
                        implicitWidth: 34; implicitHeight: 34; radius: 17
                        color: card.tone
                        Behavior on color { ColorAnimation { duration: 140 } }
                        Theme.LayoutGlyph { visible: card.layout; anchors.centerIn: parent; layout: Theme.Layouts.shown; color: Theme.Shizuku.bg }
                        Text {
                            visible: !card.layout
                            anchors.centerIn: parent
                            text: root.osd.icon
                            color: Theme.Shizuku.bg
                            font.family: Theme.Fonts.mono
                            font.pixelSize: 17
                        }
                    }
                    Text {
                        visible: card.layout
                        Layout.fillWidth: true
                        text: Theme.Layouts.nameOf(Theme.Layouts.shown)
                        color: Theme.Shizuku.fg
                        font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd + 1; font.weight: Font.Bold
                    }
                    Rectangle {
                        visible: !card.layout
                        Layout.fillWidth: true
                        implicitHeight: 6
                        radius: 3
                        color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.12)
                        Rectangle {
                            width: parent.width * Math.min(1, Math.max(0, root.osd.value / 100))
                            height: parent.height
                            radius: 3
                            color: card.tone
                            Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                        }
                    }
                    Text {
                        visible: !card.layout
                        Layout.preferredWidth: 34      // fixed, so the bar never jumps from 99 to 100
                        horizontalAlignment: Text.AlignRight
                        text: root.osd.muted ? "off" : Math.round(root.osd.value)
                        color: root.osd.muted ? Theme.Shizuku.muted : Theme.Shizuku.fg
                        font.family: Theme.Fonts.mono
                        font.pixelSize: Theme.Fonts.sizeMd + 1
                        font.weight: Font.Bold
                    }
                }
            }
        }
    }
}
