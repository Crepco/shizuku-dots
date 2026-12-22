import QtQuick
import "../../" as Theme

// The time the way you would say it.
Face {
    id: root
    readonly property var small: ["", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "thirteen",
                                  "fourteen", "quarter", "sixteen", "seventeen", "eighteen", "nineteen", "twenty"]
    function count(n) { return n <= 20 ? small[n] : "twenty-" + small[n - 20] }
    readonly property int m: now.getMinutes()
    readonly property string hour: small[m > 30 ? h12 % 12 + 1 : h12]
    readonly property string lead: m === 0 ? hour : m === 30 ? "half" : count(m < 30 ? m : 60 - m)
    readonly property string tail: m === 0 ? "o'clock" : (m <= 30 ? "past " : "to ") + hour

    Column {
        anchors { left: parent.left; bottom: parent.bottom; leftMargin: 56; bottomMargin: 62 }
        spacing: -38
        Text { text: root.lead; color: Theme.Shizuku.peach; font.family: Theme.Fonts.family; font.pixelSize: 128; font.weight: Font.Black; font.letterSpacing: -5 }
        Text { text: root.tail; color: Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: 128; font.weight: Font.Black; font.letterSpacing: -5 }
        Text {
            topPadding: 44
            text: Qt.formatDate(root.now, "dddd, d MMMM") + (root.outside ? "   " + root.outside : "")
            color: Theme.Shizuku.fgDim
            font.family: Theme.Fonts.family; font.pixelSize: 20; font.weight: Font.Bold
        }
    }
}
