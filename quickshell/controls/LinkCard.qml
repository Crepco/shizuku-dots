import QtQuick
import QtQuick.Layouts
import "../" as Theme

// Wi-Fi / Bluetooth card. The round chip switches the radio; the rest of the
// card opens its page. `extra` sits top right (signal bars, device batteries).
Rectangle {
    id: root
    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property bool active: false
    property color accent: Theme.Shizuku.peach
    default property alias extra: slot.data
    signal toggled()
    signal opened()

    implicitHeight: 112
    radius: 12
    readonly property bool hot: ma.containsMouse || chipMa.containsMouse
    color: active ? Theme.Shizuku.alpha(accent, hot ? 0.17 : 0.11)
                  : Theme.Shizuku.alpha(Theme.Shizuku.surface, hot ? 0.7 : 0.45)
    border.width: 1
    border.color: active ? Theme.Shizuku.alpha(accent, hot ? 0.5 : 0.28) : Theme.Shizuku.alpha(Theme.Shizuku.border, 0.55)
    Behavior on color { ColorAnimation { duration: 160 } }
    Behavior on border.color { ColorAnimation { duration: 160 } }
    scale: ma.pressed ? 0.98 : 1
    Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.opened()
    }

    Rectangle {
        id: chip
        x: 12; y: 12
        width: 40; height: 40; radius: 20
        color: root.active ? root.accent : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.07)
        Behavior on color { ColorAnimation { duration: 180 } }
        scale: chipMa.pressed ? 0.9 : chipMa.containsMouse ? 1.06 : 1
        Behavior on scale { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
        Text {
            anchors.centerIn: parent
            text: root.icon
            color: root.active ? Theme.Shizuku.bg : Theme.Shizuku.muted
            font.family: Theme.Fonts.mono
            font.pixelSize: 19
        }
        MouseArea {
            id: chipMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggled()
        }
    }

    Item {
        id: slot
        anchors { right: parent.right; rightMargin: 14; verticalCenter: chip.verticalCenter }
        width: childrenRect.width; height: childrenRect.height
    }

    Column {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 14; rightMargin: 14; bottomMargin: 11 }
        Text {
            width: parent.width - 18
            text: root.title
            color: root.active ? Theme.Shizuku.fg : Theme.Shizuku.fgDim
            font.family: Theme.Fonts.family
            font.pixelSize: Theme.Fonts.sizeLg
            font.weight: Font.ExtraBold
            elide: Text.ElideRight
        }
        Text {
            width: parent.width - 18
            text: root.subtitle
            color: Theme.Shizuku.muted
            font.family: Theme.Fonts.family
            font.pixelSize: Theme.Fonts.sizeSm
            elide: Text.ElideRight
        }
    }
    Text {   // nudges along on hover: there is a page behind this
        anchors { right: parent.right; bottom: parent.bottom; rightMargin: ma.containsMouse ? 9 : 12; bottomMargin: 18 }
        Behavior on anchors.rightMargin { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        text: "\u{F0142}"
        color: ma.containsMouse ? Theme.Shizuku.fg : Theme.Shizuku.muted
        font.family: Theme.Fonts.mono
        font.pixelSize: 16
    }
}
