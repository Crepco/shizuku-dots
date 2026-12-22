import QtQuick
import QtQuick.Layouts
import "../" as Theme

// Quick switch: a card with a round icon chip that fills with the accent when
// on. `reserve` keeps the text clear of anything placed on the right.
Rectangle {
    id: root
    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property bool active: false
    property real reserve: 0
    property color accent: Theme.Shizuku.peach
    signal toggled()

    implicitHeight: 60
    radius: 12
    color: active ? Theme.Shizuku.alpha(accent, mainMa.containsMouse ? 0.17 : 0.11)
                  : Theme.Shizuku.alpha(Theme.Shizuku.surface, mainMa.containsMouse ? 0.7 : 0.45)
    border.width: 1
    border.color: active ? Theme.Shizuku.alpha(accent, 0.3) : Theme.Shizuku.alpha(Theme.Shizuku.border, 0.55)
    Behavior on color { ColorAnimation { duration: 160 } }
    Behavior on border.color { ColorAnimation { duration: 160 } }

    scale: mainMa.pressed ? 0.98 : 1
    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

    MouseArea {
        id: mainMa
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12 + root.reserve
        spacing: 12

        // the round chip
        Item {
            Layout.preferredWidth: 36; Layout.preferredHeight: 36
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                antialiasing: true
                color: root.active ? root.accent : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.06)
                Behavior on color { ColorAnimation { duration: 180 } }
            }
            Text {
                anchors.centerIn: parent
                text: root.icon
                color: root.active ? Theme.Shizuku.bg : Theme.Shizuku.muted
                font.family: Theme.Fonts.mono
                font.pixelSize: 17
                Behavior on color { ColorAnimation { duration: 180 } }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Text {
                Layout.fillWidth: true
                text: root.title
                color: root.active ? Theme.Shizuku.fg : Theme.Shizuku.fgDim
                font.family: Theme.Fonts.family
                font.pixelSize: Theme.Fonts.sizeMd
                font.weight: Font.ExtraBold
                elide: Text.ElideRight
            }
            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: root.subtitle
                color: Theme.Shizuku.muted
                font.family: Theme.Fonts.family
                font.pixelSize: Theme.Fonts.sizeSm
                elide: Text.ElideRight
            }
        }
    }

}
