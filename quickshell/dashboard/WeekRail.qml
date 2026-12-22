import QtQuick
import "../" as Theme

// This week, seven slats wide. Scroll for the weeks around it, double-click to
// come back.
Item {
    id: root
    implicitHeight: 62
    property date today: new Date()
    property int shift: 0
    readonly property date monday: new Date(today.getFullYear(), today.getMonth(), today.getDate() - (today.getDay() + 6) % 7 + shift * 7)
    readonly property real gap: 6
    readonly property real lean: Theme.Shizuku.lean * height
    readonly property real slat: (width - lean - 6 * gap) / 7

    Repeater {
        model: 7
        Theme.Slab {
            id: day
            required property int index
            readonly property date date: new Date(root.monday.getFullYear(), root.monday.getMonth(), root.monday.getDate() + index)
            readonly property bool now: date.toDateString() === root.today.toDateString()
            // the month is only worth saying when it is not the one we are in
            readonly property bool away: date.getMonth() !== root.today.getMonth()
            x: index * (root.slat + root.gap)
            width: root.slat + root.lean; height: root.height
            radius: 6
            color: now ? Theme.Shizuku.peach : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.05)
            Column {
                anchors.centerIn: parent
                spacing: -3
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.horizontalCenterOffset: 5
                    text: Qt.formatDate(day.date, day.away ? "MMM" : "ddd")
                    color: day.now ? Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.75) : Theme.Shizuku.muted
                    font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm; font.weight: Font.Bold
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.horizontalCenterOffset: -3
                    text: day.date.getDate()
                    color: day.now ? Theme.Shizuku.bg : Theme.Shizuku.fg
                    font.family: Theme.Fonts.family; font.pixelSize: 21; font.weight: day.now ? Font.Black : Font.Bold
                }
            }
        }
    }
    Theme.WheelSteps { id: notch }
    WheelHandler { acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad; onWheel: e => { const n = notch.take(e); if (n) root.shift -= Math.sign(n) } }
    TapHandler { onDoubleTapped: root.shift = 0 }
}
