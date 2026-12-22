import QtQuick
import QtQuick.Layouts
import "../" as Theme
import "../controls"

// Clock-island dashboard: tabs for Dashboard / Media / Weather / Performance / Controls.
ColumnLayout {
    id: root
    spacing: 14

    readonly property int tab: Theme.Controls.dashTab
    readonly property var tabs: [["󰕮", "Dashboard"], ["󰝚", "Media"], [Theme.Weather.icon, "Weather"], ["󰓅", "Performance"], ["󰒓", "Controls"]]
    readonly property bool tight: width < 600       // the Controls sheet: icons, and a name for the open one

    // ── Tabs: one run of slats; the open one is filled and wider ──
    Item {
        Layout.fillWidth: true
        implicitHeight: 34
        readonly property real lean: Theme.Shizuku.lean * height
        readonly property real wide: root.tight ? 150 : (width - lean + 4) / root.tabs.length
        readonly property real slim: (width - lean + 4 - wide) / (root.tabs.length - 1)
        id: strip

        Theme.Slab {        // the filled one slides
            x: root.tab * strip.slim; width: strip.wide + strip.lean - 4; height: parent.height
            radius: 6
            color: Theme.Shizuku.peach
            Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 0.9 } }
        }
        Repeater {
            model: root.tabs
            Theme.Slab {
                id: tabItem
                required property var modelData
                required property int index
                readonly property bool active: root.tab === index
                x: index * strip.slim + (index > root.tab ? strip.wide - strip.slim : 0)
                width: (active ? strip.wide : strip.slim) + strip.lean - 4
                height: strip.height
                radius: 6
                color: active ? "transparent" : Theme.Shizuku.alpha(Theme.Shizuku.fg, tma.containsMouse ? 0.12 : 0.05)
                Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                Row {
                    anchors.centerIn: parent
                    spacing: 8
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: tabItem.modelData[0]
                        color: tabItem.active ? Theme.Shizuku.bg : tma.containsMouse ? Theme.Shizuku.fg : Theme.Shizuku.fgDim
                        font.family: Theme.Fonts.mono; font.pixelSize: 17
                        Behavior on color { ColorAnimation { duration: 160 } }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !root.tight || tabItem.active
                        text: tabItem.modelData[1]
                        color: tabItem.active ? Theme.Shizuku.bg : tma.containsMouse ? Theme.Shizuku.fg : Theme.Shizuku.fgDim
                        font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm + 1
                        font.weight: tabItem.active ? Font.ExtraBold : Font.DemiBold
                        Behavior on color { ColorAnimation { duration: 160 } }
                    }
                }
                MouseArea {
                    id: tma
                    anchors.fill: parent
                    anchors.leftMargin: strip.lean / 2; anchors.rightMargin: strip.lean / 2
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { Theme.Controls.go("main"); Theme.Controls.dashTab = tabItem.index }
                }
            }
        }
    }

    // ── Pages ──
    Loader {
        id: page
        Layout.fillWidth: true
        sourceComponent: [homeC, mediaC, skyC, perfC, ccC][root.tab] ?? homeC
        onLoaded: enter.restart()
        ParallelAnimation {
            id: enter
            NumberAnimation { target: page.item; property: "opacity"; from: 0; to: 1; duration: 200 }
            NumberAnimation { target: page.item; property: "y"; from: 8; to: 0; duration: 240; easing.type: Easing.OutCubic }
        }
    }
    Component { id: homeC; Home {} }
    Component { id: mediaC; MediaPage {} }
    Component { id: skyC; WeatherPage {} }
    Component { id: perfC; PerformancePage {} }
    Component { id: ccC; ControlCenter {} }
}
