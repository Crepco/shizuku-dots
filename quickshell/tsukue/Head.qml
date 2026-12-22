import QtQuick
import Quickshell
import "../" as Theme
import "../sora"

// The time, the day and the sky. Press it for the month. While the screen is being
// recorded it says so here, and a press stops that instead.
Item {
    id: root
    required property var desk
    height: 58
    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property var time: Qt.formatTime(clock.date, "h:mm ap").split(" ")
    readonly property bool rec: Theme.Shots.recording
    // one short line: the temperature, and rain if any is coming
    readonly property string sky: {
        const w = Theme.Weather
        if (!w.ready) return ""
        const t = Math.round(w.temp) + "°, ", wet = w.hours.findIndex(h => h.rain >= 50)
        return t + (w.code < 51 && wet > 0 ? "rain by " + w.hourName(w.hours[wet].date) : w.label.toLowerCase())
    }

    Tap {
        x: root.desk.mix(4, 14); width: root.width - x * 2; height: parent.height
        radius: 10
        onTapped: root.rec ? Theme.Shots.stop() : Theme.Controls.toggle("dashboard")
        scale: 1
    }
    component Num: Say { font.features: ({ tnum: 1 }) }

    Item {
        width: root.desk.wide_; height: parent.height
        opacity: Math.max(0, root.desk.o * 2 - 1)
        Num { id: big; x: 21; y: -1; size: 46; font.weight: Font.Medium; font.letterSpacing: -1.2; text: root.time[0] }
        Say { anchors { left: big.right; leftMargin: 6; baseline: big.baseline } size: 15; color: Theme.Shizuku.muted; text: root.time[1] ?? "" }
        Column {
            anchors { right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter; verticalCenterOffset: 1 }
            spacing: 1
            Say { anchors.right: parent.right; size: 14; color: Theme.Shizuku.fgDim; text: Qt.formatDate(clock.date, "ddd d MMMM") }
            Say { anchors.right: parent.right; visible: !root.rec && text !== ""; size: 14; color: Theme.Shizuku.fgDim; text: root.sky }
            Row {
                anchors.right: parent.right
                visible: root.rec
                spacing: 7
                Dot { anchors.verticalCenter: parent.verticalCenter }
                Num { size: 14; text: Theme.Shots.clock + ", stop" }
            }
        }
    }
    Column {
        anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter }
        opacity: Math.max(0, 1 - root.desk.o * 2)
        visible: opacity > 0
        spacing: -2
        Num { anchors.horizontalCenter: parent.horizontalCenter; size: 18; font.weight: Font.DemiBold; text: root.time[0].split(":")[0] }
        Num { anchors.horizontalCenter: parent.horizontalCenter; size: 18; color: Theme.Shizuku.fgDim; text: root.time[0].split(":")[1] ?? "" }
        Dot { visible: root.rec; anchors.horizontalCenter: parent.horizontalCenter }
    }
    component Dot: Rectangle {
        width: 8; height: 8; radius: 4; color: Theme.Shizuku.rose
        SequentialAnimation on opacity { running: root.rec; loops: Animation.Infinite; NumberAnimation { to: 0.35; duration: 700 } NumberAnimation { to: 1; duration: 700 } }
    }
}
