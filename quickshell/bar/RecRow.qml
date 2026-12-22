import QtQuick
import QtQuick.Layouts
import "../" as Theme

// The island while the screen is being recorded.
RowLayout {
    id: root
    height: 26
    spacing: 9
    Rectangle {
        implicitWidth: 10; implicitHeight: 10; radius: 5
        color: Theme.Shizuku.rose
        // breathes once a second, in step with the counter
        opacity: Theme.Shots.seconds % 2 ? 0.35 : 1
        Behavior on opacity { enabled: root.visible; NumberAnimation { duration: 400; easing.type: Easing.InOutQuad } }
    }
    Text {
        text: Theme.Shots.clock
        color: Theme.Shizuku.fg
        font.family: Theme.Fonts.mono; font.pixelSize: Theme.Fonts.sizeMd; font.weight: Font.Bold
    }
    Rectangle {
        implicitWidth: stopRow.implicitWidth + 18; implicitHeight: 24; radius: 8
        color: ma.containsMouse ? Theme.Shizuku.rose : Theme.Shizuku.alpha(Theme.Shizuku.rose, 0.20)
        Behavior on color { ColorAnimation { duration: 120 } }
        Row {
            id: stopRow
            anchors.centerIn: parent
            spacing: 6
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 9; height: 9; radius: 2; color: ma.containsMouse ? Theme.Shizuku.bg : Theme.Shizuku.rose }
            Text { text: "Stop"; color: ma.containsMouse ? Theme.Shizuku.bg : Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm; font.weight: Font.Bold }
        }
        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Theme.Shots.stop() }
    }
    Text {
        text: Qt.formatTime(tick.now, "h:mm AP").split(" ")[0]
        color: Theme.Shizuku.cream
        font.family: Theme.Fonts.mono; font.pixelSize: Theme.Fonts.sizeMd; font.weight: Font.DemiBold
        Timer { id: tick; property date now: new Date(); running: root.visible; repeat: true; interval: 5000; triggeredOnStart: true; onTriggered: now = new Date() }
    }
}
