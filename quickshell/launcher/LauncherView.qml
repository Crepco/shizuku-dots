import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Widgets
import "../" as Theme
import "answers.js" as Answers

// Launcher body, hosted in the left bar island. One box for everything:
//   empty          → every app as an icon, the ones you use most first
//   words          → apps, open windows and shell actions (dark mode, lock…), then the web
//   12*4.5         → the answer, Enter copies it; so do "5 km in miles" and "#e3a4ae"
//   10m tea        → a timer, "5:30pm call mom" a reminder
//   > command      → runs it in a terminal
//   / name         → files, : word → emoji (or their tabs; Ctrl+Tab goes round)
// Arrows or Tab to move, Enter to open, Esc to close.
Engine {
    id: root
    implicitHeight: 596
    field: queryInput

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        // ── the wallpaper with the search box on it ──
        ClippingRectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 128
            radius: 12
            color: Theme.Shizuku.surface
            Image {
                anchors.fill: parent
                source: "file://" + Theme.Shizuku.wallStill
                sourceSize.width: 960
                fillMode: Image.PreserveAspectCrop
                verticalAlignment: Image.AlignVCenter
                asynchronous: true
            }
            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop { position: 0; color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.05) }
                    GradientStop { position: 1; color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.75) }
                }
            }
            Row {     // standing on the search box
                anchors { right: parent.right; rightMargin: 26; bottom: parent.bottom; bottomMargin: 61 }
                spacing: 4
                Repeater {
                    model: 2
                    Theme.Dancer { required property int index; anchors.bottom: parent?.bottom; who: Theme.Crew.walker(index + 1); size: 60; band: 1 + index * 3; hop: 6 }
                }
            }
            Rectangle {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 12 }
                height: 50
                radius: 10
                color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.88)
                border.width: 1
                border.color: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.45)
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16; anchors.rightMargin: 16
                    spacing: 12
                    Text {
                        text: root.query.startsWith(">") ? "\u{F018D}" : root.tab ? root.tabs[root.tab].glyph : "󰍉"
                        color: Theme.Shizuku.peach
                        font.family: Theme.Fonts.mono
                        font.pixelSize: 21
                    }
                    TextInput {
                        id: queryInput
                        Layout.fillWidth: true
                        color: Theme.Shizuku.fg
                        font.family: Theme.Fonts.family
                        font.pixelSize: Theme.Fonts.sizeXl
                        font.weight: Font.DemiBold
                        selectionColor: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.4)
                        focus: true
                        clip: true
                        Component.onCompleted: Qt.callLater(forceActiveFocus)
                        onTextChanged: {
                            // "/" and ":" are the short way to their tabs
                            if (root.tab === 0 && (text === "/" || text === ":")) { root.setTab(text === "/" ? 2 : 3); return }
                            root.query = text; root.refresh()
                        }
                        Keys.onPressed: e => {
                            const grid = root.gridding
                            const it = root.items[root.activeIndex]
                            if (e.modifiers & Qt.ControlModifier) {
                                if (e.key === Qt.Key_Tab) root.setTab(root.tab + 1)
                                else if (e.key === Qt.Key_Backtab) root.setTab(root.tab - 1)
                                else if (it?.path && (e.key === Qt.Key_Return || e.key === Qt.Key_Enter)) { root.hide(); Quickshell.execDetached(["xdg-open", it.dir]) }
                                else if (it?.path && e.key === Qt.Key_C && selectedText === "") { root.hide(); Quickshell.execDetached(["wl-copy", "--", it.path]) }
                                else return
                                e.accepted = true
                                return
                            }
                            if (e.key === Qt.Key_Backspace && text === "" && root.tab > 0) { root.setTab(0); e.accepted = true; return }
                            switch (e.key) {
                            case Qt.Key_Escape: root.hide(); break
                            case Qt.Key_Tab: root.cycle(1); break
                            case Qt.Key_Backtab: root.cycle(-1); break
                            case Qt.Key_Down: grid ? root.move(root.cols) : root.cycle(1); break
                            case Qt.Key_Up: grid ? root.move(-root.cols) : root.cycle(-1); break
                            case Qt.Key_Right: if (!grid) return; root.move(1); break
                            case Qt.Key_Left: if (!grid) return; root.move(-1); break
                            case Qt.Key_Return: case Qt.Key_Enter: root.launchAt(root.activeIndex); break
                            default: return
                            }
                            e.accepted = true
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.tabs[root.tab].ask
                            color: Theme.Shizuku.muted
                            font: parent.font
                            visible: parent.text === ""
                        }
                    }
                }
            }
        }

        // ── what to look through ──
        Item {
            id: strip
            Layout.fillWidth: true
            Layout.preferredHeight: 32
            readonly property real lean: Theme.Shizuku.lean * height
            readonly property real step: (width - lean + 4) / root.tabs.length
            Theme.Slab {
                x: root.tab * strip.step; width: strip.step + strip.lean - 4; height: parent.height; radius: 6
                color: Theme.Shizuku.peach
                Behavior on x { NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 0.9 } }
            }
            Repeater {
                model: root.tabs
                Theme.Slab {
                    id: chip
                    required property var modelData
                    required property int index
                    readonly property bool on: index === root.tab
                    readonly property color ink: on ? Theme.Shizuku.bg : chipMa.containsMouse ? Theme.Shizuku.fg : Theme.Shizuku.fgDim
                    x: index * strip.step; width: strip.step + strip.lean - 4; height: strip.height; radius: 6
                    color: on ? "transparent" : Theme.Shizuku.alpha(Theme.Shizuku.fg, chipMa.containsMouse ? 0.12 : 0.05)
                    Row {
                        anchors.centerIn: parent
                        spacing: 7
                        Text { anchors.verticalCenter: parent.verticalCenter; text: chip.modelData.glyph; color: chip.ink; font.family: Theme.Fonts.mono; font.pixelSize: 15 }
                        Text { anchors.verticalCenter: parent.verticalCenter; text: chip.modelData.name; color: chip.ink; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm; font.weight: chip.on ? Font.ExtraBold : Font.DemiBold }
                    }
                    MouseArea { id: chipMa; anchors.fill: parent; anchors.leftMargin: strip.lean / 2; anchors.rightMargin: strip.lean / 2; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.setTab(chip.index) }
                }
            }
        }

        // ── every app, most used first; emoji and faces ──
        GridView {
            id: grid
            visible: root.gridding
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: root.gridding ? root.items.length : 0
            cellWidth: Math.floor(width / root.cols); cellHeight: root.tab === 3 ? 58 : root.tab === 4 ? 62 : 112
            currentIndex: root.activeIndex
            onCurrentIndexChanged: positionViewAtIndex(currentIndex, GridView.Contain)
            boundsBehavior: Flickable.StopAtBounds
            highlightMoveDuration: 130
            highlight: Item {
                Rectangle {
                    anchors.fill: parent; anchors.margins: 3
                    radius: 12
                    color: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.16)
                    border.width: 1
                    border.color: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.34)
                }
            }
            delegate: Item {
                id: cell
                required property int index
                readonly property var item: root.items[index]
                readonly property bool current: index === root.activeIndex
                width: grid.cellWidth; height: grid.cellHeight
                Text {
                    anchors.centerIn: parent
                    visible: cell.item?.kind === "symbol"
                    width: parent.width - 14
                    horizontalAlignment: Text.AlignHCenter
                    text: cell.item?.symbol ?? ""
                    textFormat: Text.PlainText
                    color: cell.current ? Theme.Shizuku.fg : Theme.Shizuku.fgDim
                    font.family: root.tab === 3 ? "Noto Color Emoji" : Theme.Fonts.family
                    font.pixelSize: root.tab === 3 ? 29 : 17
                    fontSizeMode: Text.HorizontalFit; minimumPixelSize: 9
                    scale: cell.current ? 1.12 : 1
                    Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }
                }
                Image {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: cell.item?.kind === "app"
                    y: 16
                    width: 50; height: 50
                    source: cell.item?.icon ?? ""
                    sourceSize: Qt.size(100, 100)
                    asynchronous: true
                    scale: cell.current ? 1.1 : 1
                    Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
                }
                Text {
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 8; bottomMargin: 13 }
                    horizontalAlignment: Text.AlignHCenter
                    visible: cell.item?.kind === "app"
                    text: cell.item?.name ?? ""
                    color: cell.current ? Theme.Shizuku.fg : Theme.Shizuku.fgDim
                    font.family: Theme.Fonts.family
                    font.pixelSize: Theme.Fonts.sizeSm
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPositionChanged: root.activeIndex = cell.index
                    onClicked: root.launchAt(cell.index)
                }
            }
        }

        // ── results; the best one is larger ──
        ListView {
            id: list
            visible: !root.gridding
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: root.gridding ? 0 : root.items.length
            currentIndex: root.activeIndex
            onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)
            spacing: 3
            boundsBehavior: Flickable.StopAtBounds
            highlightMoveDuration: 130
            highlightResizeDuration: 130
            highlight: Rectangle {
                radius: 12
                color: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.16)
                border.width: 1
                border.color: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.34)
            }
            delegate: Item {
                id: rowItem
                required property int index
                readonly property var item: root.items[index]
                readonly property bool current: index === root.activeIndex
                readonly property bool best: index === 0 && root.tab === 0
                width: ListView.view.width
                height: best ? 82 : 54
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16; anchors.rightMargin: 16
                    spacing: 16
                    Item {
                        readonly property bool wideOne: rowItem.item?.kind === "window" || rowItem.item?.pic === true
                        Layout.preferredWidth: wideOne ? Layout.preferredHeight * 1.6 : Layout.preferredHeight
                        Layout.preferredHeight: rowItem.best ? 52 : 36
                        Image {
                            anchors.fill: parent
                            visible: rowItem.item?.kind === "app"
                            source: visible ? rowItem.item.icon : ""
                            sourceSize: Qt.size(104, 104)
                        }
                        Loader {       // the window or the picture itself
                            anchors.fill: parent
                            active: parent.wideOne
                            sourceComponent: Thumb { item: rowItem.item }
                        }
                        Rectangle {
                            anchors.fill: parent
                            visible: rowItem.item?.kind !== "app" && !parent.wideOne
                            radius: width / 2
                            color: rowItem.item?.swatch ? rowItem.item.swatch : rowItem.current ? Theme.Shizuku.peach : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.09)
                            Behavior on color { ColorAnimation { duration: 130 } }
                            Text {
                                anchors.centerIn: parent
                                text: rowItem.item?.swatch ? "" : rowItem.item?.glyph ?? ""
                                color: rowItem.current ? Theme.Shizuku.bg : Theme.Shizuku.fgDim
                                font.family: Theme.Fonts.mono
                                font.pixelSize: parent.width * 0.48
                            }
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        Text {
                            Layout.fillWidth: true
                            text: rowItem.item?.name ?? ""
                            color: Theme.Shizuku.fg
                            font.family: Theme.Fonts.family
                            font.pixelSize: rowItem.best ? (["calc", "colour"].includes(rowItem.item?.kind) ? 28 : 21) : Theme.Fonts.sizeMd + 1
                            font.weight: rowItem.best ? Font.ExtraBold : Font.DemiBold
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                        }
                        Text {
                            Layout.fillWidth: true
                            text: rowItem.item?.sub ?? ""
                            color: rowItem.current ? Theme.Shizuku.fgDim : Theme.Shizuku.muted
                            font.family: Theme.Fonts.family
                            font.pixelSize: Theme.Fonts.sizeSm
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                        }
                    }
                    Text {
                        visible: rowItem.current
                        text: "\u{F0311}"
                        color: Theme.Shizuku.peach
                        font.family: Theme.Fonts.mono
                        font.pixelSize: 18
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPositionChanged: root.activeIndex = rowItem.index
                    onClicked: root.launchAt(rowItem.index)
                }
            }
        }

        // ── what the keys do here ──
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: -4
            Text {
                Layout.fillWidth: true
                text: root.items.length === 0 ? (root.tab === 2 && finder.running ? "Looking…" : "Nothing matches")
                    : root.items[root.activeIndex]?.kind === "symbol" ? root.items[root.activeIndex].name.split(" ").slice(0, 6).join(" ") : ""
                color: Theme.Shizuku.fgDim
                font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm; font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            Text {
                text: root.tab === 2 ? "enter  open     ctrl+enter  its folder     ctrl+c  copy path"
                    : root.tab >= 3 ? "enter  copy     ctrl+tab  next tab" : root.tab === 1 ? "enter  go there     ctrl+tab  next tab" : "enter  open     ctrl+tab  next tab"
                color: Theme.Shizuku.muted
                font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm
            }
        }
    }
}
