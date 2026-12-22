import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray
import "../" as Theme
import "../controls"
import "glyphs.js" as Glyphs

// What grows out beside a bar icon: the window in use, a tray menu, Wi-Fi,
// Bluetooth, displays or the battery.
Item {
    id: root
    property string name: ""
    implicitWidth: hold.item ? hold.item.implicitWidth + 32 : 0
    implicitHeight: hold.item ? hold.item.implicitHeight + 32 : 0
    Loader {
        id: hold
        x: 16; y: 16
        sourceComponent: root.name === "window" ? windowC : root.name.startsWith("tray:") ? trayC : root.name === "wifi" ? wifiC
                       : root.name === "bluetooth" ? blueC : root.name === "monitors" ? monC : root.name === "battery" ? batC : null
        onLoaded: fresh.restart()
        NumberAnimation on opacity { id: fresh; from: 0; to: 1; duration: 200; easing.type: Easing.OutCubic }
    }

    component Page: Item { default property alias page: box.data; property int wide: 340; implicitWidth: wide; implicitHeight: box.children[0]?.implicitHeight ?? 0; Item { id: box; width: parent.wide; height: parent.implicitHeight } }
    Component { id: wifiC; Page { WifiPage { width: 340; showBack: false } } }
    Component { id: blueC; Page { BluetoothPage { width: 340; showBack: false } } }
    Component { id: monC; Page { wide: 440; MonitorsPanel { width: 440; showBack: false } } }

    // ── the window, live, with what it is ──
    Component {
        id: windowC
        ColumnLayout {
            id: win
            readonly property var t: Hyprland.activeToplevel
            readonly property var entry: DesktopEntries.heuristicLookup(t?.wayland?.appId ?? "")
            spacing: 12
            RowLayout {
                spacing: 12
                IconImage { implicitSize: 34; source: Quickshell.iconPath(win.entry?.icon ?? "", "application-x-executable") }
                ColumnLayout {
                    spacing: 1
                    Say { Layout.maximumWidth: 300; size: 14; font.weight: Font.DemiBold; text: win.entry?.name ?? win.t?.wayland?.appId ?? "" }
                    Say { Layout.maximumWidth: 300; size: 12; color: Theme.Shizuku.muted; text: win.t?.title ?? ""; textFormat: Text.PlainText }
                }
            }
            ClippingRectangle {
                readonly property real ar: view.sourceSize.height > 0 ? view.sourceSize.width / view.sourceSize.height : 1.7
                Layout.preferredWidth: ar > 1.2 ? 346 : 346 * 0.62
                Layout.preferredHeight: Math.min(230, Layout.preferredWidth / ar)
                Layout.alignment: Qt.AlignHCenter
                radius: 12
                color: Theme.Shizuku.surfaceAlt
                ScreencopyView { id: view; anchors.fill: parent; captureSource: win.t?.wayland ?? null; live: true }
            }
        }
    }

    // ── a tray icon's own menu ──
    Component {
        id: trayC
        ColumnLayout {
            id: menu
            readonly property var app: SystemTray.items.values[parseInt(root.name.slice(5))] ?? null
            property var inside: null            // a submenu being looked at
            spacing: 2
            QsMenuOpener { id: opener; menu: menu.inside ?? menu.app?.menu ?? null }
            Say {
                Layout.leftMargin: 10; Layout.bottomMargin: 6; Layout.maximumWidth: 240
                size: 12; color: Theme.Shizuku.peach; font.weight: Font.DemiBold
                text: menu.inside ? "\u2039  " + menu.inside.text : menu.app?.tooltipTitle || menu.app?.title || ""
                MouseArea { anchors.fill: parent; enabled: menu.inside !== null; cursorShape: Qt.PointingHandCursor; onClicked: menu.inside = null }
            }
            Repeater {
                model: opener.children
                Item {
                    id: row
                    required property var modelData
                    Layout.preferredWidth: 240
                    Layout.preferredHeight: modelData.isSeparator ? 9 : 34
                    Rectangle { visible: row.modelData.isSeparator; anchors.centerIn: parent; width: parent.width - 20; height: 1; color: Theme.Shizuku.border }
                    Tap {
                        visible: !row.modelData.isSeparator
                        anchors.fill: parent
                        radius: 9
                        enabled: row.modelData.enabled
                        opacity: enabled ? 1 : 0.45
                        onTapped: row.modelData.hasChildren ? menu.inside = row.modelData : row.modelData.triggered()
                        RowLayout {
                            anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                            spacing: 9
                            Sym { visible: row.modelData.checkState === Qt.Checked; size: 14; text: "\u{F012C}"; color: Theme.Shizuku.peach }
                            Say { Layout.fillWidth: true; size: 13; text: row.modelData.text }
                            Sym { visible: row.modelData.hasChildren; size: 14; text: "\u{F0142}"; color: Theme.Shizuku.muted }
                        }
                    }
                }
            }
        }
    }

    // ── charge ──
    Component {
        id: batC
        ColumnLayout {
            id: bat
            readonly property var dev: UPower.displayDevice
            readonly property bool charging: dev?.state === UPowerDeviceState.Charging
            function span(s) { const h = Math.floor(s / 3600), m = Math.round(s % 3600 / 60); return h ? h + " h " + m + " min" : m + " min" }
            implicitWidth: 244
            spacing: 14
            RowLayout {
                spacing: 14
                Text { text: Math.round((bat.dev?.percentage ?? 0) * 100); color: Theme.Shizuku.fg; font.family: Theme.Fonts.display; font.pixelSize: 44; font.weight: Font.DemiBold }
                ColumnLayout {
                    spacing: 1
                    Say { size: 13; font.weight: Font.DemiBold; text: bat.charging ? "Charging" : UPower.onBattery ? "On battery" : "Plugged in" }
                    Say {
                        size: 12; color: Theme.Shizuku.muted; visible: text !== ""
                        text: bat.charging && bat.dev.timeToFull > 0 ? bat.span(bat.dev.timeToFull) + " until full"
                            : UPower.onBattery && bat.dev?.timeToEmpty > 0 ? bat.span(bat.dev.timeToEmpty) + " left" : ""
                    }
                }
            }
            Rectangle {
                Layout.fillWidth: true; implicitHeight: 10; radius: 5
                color: Theme.Shizuku.surface
                Rectangle { height: parent.height; radius: 5; width: Math.max(10, parent.width * (bat.dev?.percentage ?? 0)); color: !UPower.onBattery ? Theme.Shizuku.sage : Theme.Shizuku.peach }
            }
            Tap {
                Layout.fillWidth: true; implicitHeight: 44
                fill: Theme.Shizuku.surfaceAlt
                on: Theme.Prefs.saver
                onTapped: Theme.Prefs.setSaver(!Theme.Prefs.saver)
                RowLayout {
                    anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                    spacing: 12
                    Sym { size: 17; text: "\u{F032A}"; color: parent.parent.ink }
                    Say { Layout.fillWidth: true; size: 13; text: "Battery saver"; color: parent.parent.ink }
                }
            }
        }
    }
}
