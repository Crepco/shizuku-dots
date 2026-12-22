import QtQuick
import QtQuick.Layouts
import "../" as Theme

// Top of a Controls page: back, a heavy title with the slanted dashes from
// Settings, one line of status, then whatever the page puts on the right.
RowLayout {
    id: root
    property string title: ""
    property string subtitle: ""
    property bool showBack: true
    default property alias extra: tail.data
    Layout.fillWidth: true
    spacing: 12

    IconButton { visible: root.showBack; icon: "\u{F004D}"; onTapped: Theme.Controls.go("main") }
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 0
        RowLayout {
            spacing: 10
            Text {
                text: root.title
                color: Theme.Shizuku.fg
                font.family: Theme.Fonts.family
                font.pixelSize: 21
                font.weight: Font.Black
            }
            Row {
                visible: Theme.Shizuku.lean > 0      // the cut belongs to the Shizuku rice
                Layout.alignment: Qt.AlignVCenter
                Layout.topMargin: 4
                spacing: 4
                Repeater {
                    model: [18, 8, 4]
                    Rectangle {
                        required property int modelData
                        required property int index
                        width: modelData; height: 4
                        antialiasing: true
                        color: [Theme.Shizuku.peach, Theme.Shizuku.cream, Theme.Shizuku.slateBlue][index]
                        transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -0.6 * Theme.Shizuku.cut, 0, 1.2 * Theme.Shizuku.cut, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
                    }
                }
            }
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
    RowLayout { id: tail; spacing: 10 }
}
