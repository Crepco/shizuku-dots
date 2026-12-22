import QtQuick
import QtQuick.Layouts
import "../" as Theme

// The dashboard, hanging from the top of the frame. Four tabs; the panel (and the
// frame around it) takes the size of the one in view.
Item {
    id: root
    readonly property var tabs: [
        { id: 0, name: "Dashboard",   glyph: "\u{F056E}" },
        { id: 1, name: "Media",       glyph: "\u{F0387}" },
        { id: 3, name: "Performance", glyph: "\u{F04C5}" },
        { id: 2, name: "Weather",     glyph: "\u{F0590}" }
    ]
    readonly property int at: Math.max(0, tabs.findIndex(t => t.id === Theme.Controls.dashTab))
    property int was: 0
    property int dir: 1
    onAtChanged: { dir = at > was ? 1 : -1; was = at }
    function go(d) { Theme.Controls.dashTab = tabs[(at + d + tabs.length) % tabs.length].id }

    implicitWidth: page.item ? page.item.implicitWidth + 32 : 700
    implicitHeight: 64 + (page.item ? page.item.implicitHeight : 300) + 18

    Item {
        id: strip
        x: 16; y: 2
        width: root.width > 0 ? root.width - 32 : root.implicitWidth - 32
        height: 54
        readonly property real step: width / root.tabs.length
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.Shizuku.border }
        Rectangle {
            anchors.bottom: parent.bottom
            x: root.at * strip.step + (strip.step - width) / 2
            width: 76; height: 3; topLeftRadius: 3; topRightRadius: 3
            color: Theme.Shizuku.peach
            Behavior on x { Glide { duration: 300 } }
        }
        Repeater {
            model: root.tabs
            Item {
                id: tab
                required property var modelData
                required property int index
                readonly property bool on: index === root.at
                x: index * strip.step; width: strip.step; height: strip.height
                Rectangle { anchors { fill: parent; margins: 4; bottomMargin: 7 } radius: 12; color: Theme.Shizuku.fg; opacity: ma.containsMouse ? 0.06 : 0; Behavior on opacity { NumberAnimation { duration: 120 } } }
                Column {
                    anchors.centerIn: parent; anchors.verticalCenterOffset: -2
                    Sym { anchors.horizontalCenter: parent.horizontalCenter; text: tab.modelData.glyph; size: 19; color: tab.on ? Theme.Shizuku.peach : Theme.Shizuku.fgDim }
                    Say { anchors.horizontalCenter: parent.horizontalCenter; text: tab.modelData.name; size: 12; color: tab.on ? Theme.Shizuku.peach : Theme.Shizuku.fgDim; font.weight: tab.on ? Font.DemiBold : Font.Medium }
                }
                MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Theme.Controls.dashTab = tab.modelData.id }
            }
        }
        Theme.WheelSteps { id: notch }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.NoButton; onWheel: e => { const n = notch.take(e); if (n) root.go(-n) } }
    }

    Loader {
        id: page
        y: 68
        x: 16
        sourceComponent: [homeC, mediaC, perfC, skyC][root.at]
        onLoaded: enter.restart()
        ParallelAnimation {
            id: enter
            NumberAnimation { target: slide; property: "x"; from: 40 * root.dir; to: 0; duration: 300; easing.type: Easing.OutCubic }
            NumberAnimation { target: page; property: "opacity"; from: 0; to: 1; duration: 220 }
        }
        transform: Translate { id: slide }
    }
    Component { id: homeC; DashHome {} }
    Component { id: mediaC; DashMedia {} }
    Component { id: perfC; DashPerf {} }
    Component { id: skyC; DashSky {} }
}
