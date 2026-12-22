import QtQuick
import "../../" as Theme

// The usual one: date, big time, weather, in the lower left corner.
Face {
    id: root

    Column {
        anchors { left: parent.left; bottom: parent.bottom; leftMargin: 56; bottomMargin: 74 }
        spacing: -26
        Text {
            text: Qt.formatDate(root.now, "dddd, d MMMM")
            color: Theme.Shizuku.fg
            font.family: Theme.Fonts.family
            font.pixelSize: 24
            font.weight: Font.Bold
        }
        Row {
            spacing: 0
            Text {
                id: hh
                text: (root.now.getHours() % 12 || 12) + ":"
                color: Theme.Shizuku.fg
                font.family: Theme.Fonts.family
                font.pixelSize: 168
                font.weight: Font.Black
                font.letterSpacing: -6
            }
            Text {
                id: mm
                text: String(root.now.getMinutes()).padStart(2, "0")
                onTextChanged: if (root.visible) roll.restart()
                transform: Translate { id: rollLift }
                ParallelAnimation {      // the new minute rises into place
                    id: roll
                    NumberAnimation { target: rollLift; property: "y"; from: 34; to: 0; duration: 420; easing.type: Easing.OutBack; easing.overshoot: 1.1 }
                    NumberAnimation { target: mm; property: "opacity"; from: 0; to: 1; duration: 260 }
                }
                color: Theme.Shizuku.peach
                font.family: Theme.Fonts.family
                font.pixelSize: 168
                font.weight: Font.Black
                font.letterSpacing: -6
            }
            Text {
                anchors.baseline: hh.baseline
                leftPadding: 12
                text: root.now.getHours() >= 12 ? "PM" : "AM"
                color: Theme.Shizuku.fgDim
                font.family: Theme.Fonts.family
                font.pixelSize: 24
                font.weight: Font.Bold
            }
        }
        Row {
            spacing: 10
            visible: Theme.Weather.ready
            Text { text: Theme.Weather.icon; color: Theme.Shizuku.cream; font.family: Theme.Fonts.mono; font.pixelSize: 22; anchors.verticalCenter: parent.verticalCenter }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Math.round(Theme.Weather.temp) + "°  " + Theme.Weather.label + " in " + Theme.Weather.city
                color: Theme.Shizuku.fg
                font.family: Theme.Fonts.family
                font.pixelSize: 17
                font.weight: Font.DemiBold
            }
        }
    }
}
