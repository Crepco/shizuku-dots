import QtQuick
import QtQuick.Layouts
import "../" as Theme
import "../dashboard"

// Running timers, and a line to set another: a few usual lengths, or type
// "25m laundry" or "5:30pm call mom".
ColumnLayout {
    id: root
    spacing: 8

    Repeater {
        model: Theme.Timers.list
        Rectangle {
            id: row
            required property var modelData
            Layout.fillWidth: true
            implicitHeight: 58; radius: 12
            color: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.13)
            RowLayout {
                anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                spacing: 12
                Ring {
                    implicitWidth: 36; implicitHeight: 36; thickness: 4
                    value: Theme.Timers.part(row.modelData)
                    Text { anchors.centerIn: parent; text: "\u{F051B}"; color: Theme.Shizuku.peach; font.family: Theme.Fonts.mono; font.pixelSize: 15 }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: -1
                    Text { Layout.fillWidth: true; text: row.modelData.label || Theme.Timers.describe(row.modelData.total); textFormat: Text.PlainText; color: Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd; font.weight: Font.ExtraBold; elide: Text.ElideRight }
                    Text { text: "Rings at " + Theme.Timers.at(row.modelData); color: Theme.Shizuku.fgDim; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm }
                }
                Text { text: Theme.Timers.clock(Theme.Timers.left(row.modelData)); color: Theme.Shizuku.peach; font.family: Theme.Fonts.mono; font.pixelSize: 19; font.weight: Font.Bold }
                Text {
                    text: "\u{F0156}"
                    color: xma.containsMouse ? Theme.Shizuku.peach : Theme.Shizuku.muted
                    font.family: Theme.Fonts.mono; font.pixelSize: 16
                    MouseArea { id: xma; anchors.fill: parent; anchors.margins: -8; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Theme.Timers.remove(row.modelData.id) }
                }
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 40; radius: 10
        color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.055)
        border.width: 1
        border.color: input.activeFocus ? Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.5) : "transparent"
        RowLayout {
            anchors { fill: parent; leftMargin: 13; rightMargin: 6 }
            spacing: 6
            Text { text: "\u{F051B}"; color: Theme.Shizuku.peach; font.family: Theme.Fonts.mono; font.pixelSize: 16 }
            TextInput {
                id: input
                Layout.fillWidth: true; Layout.leftMargin: 4
                clip: true
                color: Theme.Shizuku.fg
                selectionColor: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.4)
                font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd; font.weight: Font.DemiBold
                readonly property var parsed: text.trim() ? Theme.Timers.parse(text) : null
                onAccepted: if (parsed) { Theme.Timers.add(parsed.ms, parsed.label); text = "" }
                Keys.onEscapePressed: Theme.Controls.close()
                Text { visible: parent.text === ""; text: "25m laundry"; color: Theme.Shizuku.muted; font: parent.font }
            }
            Text {
                visible: input.text !== ""
                Layout.rightMargin: 8
                text: input.parsed ? "enter to start" : "try 10m or 5:30pm"
                color: input.parsed ? Theme.Shizuku.peach : Theme.Shizuku.muted
                font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm; font.weight: Font.DemiBold
            }
            Repeater {
                model: input.text === "" ? [5, 10, 25, 60] : []
                Rectangle {
                    id: chip
                    required property int modelData
                    implicitWidth: 40; implicitHeight: 28; radius: 8
                    color: chma.containsMouse ? Theme.Shizuku.peach : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.08)
                    Behavior on color { ColorAnimation { duration: 120 } }
                    Text { anchors.centerIn: parent; text: chip.modelData + "m"; color: chma.containsMouse ? Theme.Shizuku.bg : Theme.Shizuku.fg; font.family: Theme.Fonts.mono; font.pixelSize: Theme.Fonts.sizeSm; font.weight: Font.Bold }
                    MouseArea { id: chma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Theme.Timers.add(chip.modelData * 60000, "") }
                }
            }
        }
    }
}
