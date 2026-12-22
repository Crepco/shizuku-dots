import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../" as Theme

// Settings → Cursor: the pointer's style, the dot's colour and the size. Saved
// in prefs.json (cursor section); scripts/wallpaper.py cursor rebuilds it in
// the wallpaper's colours, and every wallpaper change keeps the choice.
Page {
    id: page
    title: "Cursor"
    subtitle: "Pick a pointer. It's painted in your wallpaper's colours."
    readonly property var p: Theme.Prefs
    readonly property string style: p.get("cursor", "style", "dot")
    readonly property string colour: p.get("cursor", "colour", "ink")
    readonly property int size: p.get("cursor", "size", 24)
    // each style's real arrow, rendered by scripts/wallpaper.py into this folder
    readonly property string previews: Quickshell.env("HOME") + "/.cache/shizuku/cursor-previews/"
    property string stamp: ""
    FileView { path: page.previews + "stamp"; watchChanges: true; printErrors: false; onFileChanged: reload(); onLoaded: page.stamp = text().trim() }
    Component.onCompleted: rebuild.restart()   // fresh previews for the current wallpaper
    // Bibata is a separate package; its tile only works once it's installed
    readonly property bool bibata: bibataCheck.loaded
    FileView { id: bibataCheck; path: "/usr/share/icons/Bibata-Modern-Classic/index.theme"; printErrors: false; watchChanges: true; onFileChanged: reload() }

    function pick(name, value) {
        p.set("cursor", name, value, false)   // no Hyprland reload needed
        rebuild.restart()
    }
    // prefs.json is written ~150 ms after a change; rebuild once it's there
    Timer {
        id: rebuild
        interval: 450
        onTriggered: Quickshell.execDetached(["python3", Quickshell.shellDir + "/scripts/wallpaper.py", "cursor"])
    }

    Section { text: "STYLE" }
    RowLayout {
        Layout.fillWidth: true
        spacing: 12
        StyleTile { id_: "dot"; name: "Dot"; hint: "A dot that opens into a ring over links" }
        StyleTile { id_: "arrow"; name: "Arrow"; hint: "The classic arrow in your palette" }
        StyleTile {
            id_: "bibata"; name: "Bibata"
            hint: page.bibata ? "Bibata's rounded shapes in your palette" : "Install: yay -S bibata-cursor-theme-bin"
            usable: page.bibata
        }
        StyleTile { id_: "adwaita"; name: "Classic"; hint: "Adwaita, as it ships" }
    }

    Section { text: "DOT COLOUR"; visible: page.style === "dot" }
    Card {
        visible: page.style === "dot"
        title: "Colour"; hint: "The rim keeps it visible on any background"
        Repeater {
            model: [{ k: "ink", n: "Black" }, { k: "accent", n: "Accent" }, { k: "light", n: "Light" }]
            Chip { required property var modelData; text: modelData.n; current: page.colour === modelData.k; onTapped: page.pick("colour", modelData.k) }
        }
    }

    Section { text: "SIZE" }
    Card {
        title: "Size"; hint: "Apps you open from now on use it straight away"
        Repeater {
            model: [{ s: 24, n: "Small" }, { s: 30, n: "Medium" }, { s: 36, n: "Large" }, { s: 48, n: "Huge" }]
            Chip { required property var modelData; text: modelData.n; current: page.size === modelData.s; onTapped: page.pick("size", modelData.s) }
        }
    }

    Section { text: "TRY IT" }
    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        TryZone { label: "Point here"; glyph: "\u{F01BF}"; shape: Qt.ArrowCursor }
        TryZone { label: "A link"; glyph: "\u{F0337}"; shape: Qt.PointingHandCursor }
        TryZone { label: "Some text"; glyph: "Aa"; shape: Qt.IBeamCursor }
        TryZone { label: "Busy"; glyph: "\u{F051F}"; shape: Qt.BusyCursor }
    }

    // ── pieces ──
    component StyleTile: Rectangle {
        id: tile
        property string id_: ""
        property string name: ""
        property string hint: ""
        property bool usable: true
        readonly property bool chosen: page.style === id_
        Layout.fillWidth: true
        implicitHeight: 150
        radius: 12
        color: Theme.Shizuku.alpha(Theme.Shizuku.surface, tma.containsMouse ? 0.62 : 0.42)
        border.width: chosen ? 2 : 1
        border.color: chosen ? Theme.Shizuku.peach : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.06)
        Behavior on color { ColorAnimation { duration: 140 } }
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 4
            Item {
                Layout.fillWidth: true; Layout.fillHeight: true
                Image {
                    anchors.centerIn: parent
                    width: 48; height: 48
                    source: page.stamp ? "file://" + page.previews + tile.id_ + ".png?" + page.stamp : ""
                    cache: false
                    smooth: false
                    fillMode: Image.PreserveAspectFit
                    opacity: tile.usable ? 1 : 0.3
                }
            }
            Text { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: tile.name; color: tile.chosen ? Theme.Shizuku.peach : Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd; font.weight: Font.Bold }
            Text { Layout.fillWidth: true; Layout.preferredHeight: 32; verticalAlignment: Text.AlignTop; horizontalAlignment: Text.AlignHCenter; text: tile.hint; color: Theme.Shizuku.fgDim; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm - 1; wrapMode: Text.WordWrap }
        }
        MouseArea { id: tma; anchors.fill: parent; hoverEnabled: true; cursorShape: tile.usable ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: if (tile.usable) page.pick("style", tile.id_) }
    }

    component TryZone: Rectangle {
        id: zone
        property string label: ""
        property string glyph: ""
        property int shape: Qt.ArrowCursor
        Layout.fillWidth: true
        implicitHeight: 78
        radius: 12
        color: Theme.Shizuku.alpha(Theme.Shizuku.surface, zma.containsMouse ? 0.62 : 0.3)
        border.width: 1
        border.color: Theme.Shizuku.alpha(Theme.Shizuku.fg, zma.containsMouse ? 0.12 : 0.05)
        Column {
            anchors.centerIn: parent
            spacing: 4
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: zone.glyph; color: Theme.Shizuku.peach; font.family: Theme.Fonts.mono; font.pixelSize: 20 }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: zone.label; color: Theme.Shizuku.fgDim; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm }
        }
        MouseArea { id: zma; anchors.fill: parent; hoverEnabled: true; cursorShape: zone.shape }
    }
}
