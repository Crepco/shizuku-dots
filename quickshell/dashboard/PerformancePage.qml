import QtQuick
import QtQuick.Layouts
import "../" as Theme

// Performance tab: one large live processor card, the apps behind it, and
// memory, storage and network underneath.
ColumnLayout {
    id: root
    spacing: 12
    readonly property var st: Theme.SysStats
    Component.onCompleted: st.watchApps = true
    Component.onDestruction: st.watchApps = false

    RowLayout {
        Layout.fillWidth: true
        spacing: 12

        Card {
            Layout.fillWidth: true
            implicitHeight: 232
            Spark {
                anchors { fill: parent; margins: 1; topMargin: 84 }
                values: root.st.cpuHistory
                line: Theme.Shizuku.peach
                thickness: 2.5
            }
            Column {
                x: 20; y: 12
                spacing: -8
                Text { text: "Processor"; color: Theme.Shizuku.fgDim; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd; font.weight: Font.Bold }
                Big { text: Math.round(root.st.cpu); unit: "%"; size: 68 }
            }
            Row {
                anchors { right: parent.right; top: parent.top; margins: 14 }
                spacing: 8
                Pip { visible: root.st.temp > 0; label: "󰔏 " + Math.round(root.st.temp) + "°C"; hot: root.st.temp >= 85 }
                Pip { label: "load " + root.st.load.split(/\s+/)[0] }
            }
            Text {
                anchors { right: parent.right; top: parent.top; rightMargin: 16; topMargin: 46 }
                text: "last 2 minutes"
                color: Theme.Shizuku.fgDim
                font.family: Theme.Fonts.family; font.pixelSize: 11
            }
        }

        // what is using it
        Card {
            Layout.preferredWidth: 320
            implicitHeight: 232
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 7
                RowLayout {
                    Layout.fillWidth: true
                    Text { Layout.fillWidth: true; text: "Busiest right now"; color: Theme.Shizuku.fgDim; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd; font.weight: Font.Bold }
                    Text { Layout.preferredWidth: 52; horizontalAlignment: Text.AlignRight; text: "cpu"; color: Theme.Shizuku.muted; font.family: Theme.Fonts.family; font.pixelSize: 11 }
                    Text { Layout.preferredWidth: 60; horizontalAlignment: Text.AlignRight; text: "memory"; color: Theme.Shizuku.muted; font.family: Theme.Fonts.family; font.pixelSize: 11 }
                }
                Text {
                    visible: root.st.apps.length === 0
                    Layout.fillHeight: true
                    text: "Measuring…"
                    color: Theme.Shizuku.muted
                    font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm
                }
                Repeater {
                    model: root.st.apps
                    Item {
                        id: app
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        RowLayout {
                            anchors { left: parent.left; right: parent.right; top: parent.top }
                            Text { Layout.fillWidth: true; text: app.modelData.name; color: Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm + 1; font.weight: Font.DemiBold; elide: Text.ElideRight }
                            Text { Layout.preferredWidth: 52; horizontalAlignment: Text.AlignRight; text: app.modelData.cpu.toFixed(app.modelData.cpu < 10 ? 1 : 0) + "%"; color: Theme.Shizuku.peach; font.family: Theme.Fonts.mono; font.pixelSize: Theme.Fonts.sizeSm; font.weight: Font.Bold }
                            Text { Layout.preferredWidth: 60; horizontalAlignment: Text.AlignRight; text: app.modelData.gib >= 1 ? app.modelData.gib.toFixed(1) + " G" : Math.round(app.modelData.gib * 1024) + " M"; color: Theme.Shizuku.fgDim; font.family: Theme.Fonts.mono; font.pixelSize: Theme.Fonts.sizeSm }
                        }
                        Rectangle {
                            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 3 }
                            height: 3; radius: 1.5
                            color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.08)
                            Rectangle {
                                // against the busiest, so small numbers still read
                                width: parent.width * Math.min(1, app.modelData.cpu / Math.max(1, root.st.apps[0]?.cpu ?? 1))
                                height: parent.height; radius: 1.5
                                color: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.75)
                            }
                        }
                    }
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 12
        Card {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            implicitHeight: 128
            Spark { anchors { fill: parent; margins: 1; topMargin: 44 } values: root.st.memHistory; line: Theme.Shizuku.cream; fillAlpha: 0.26 }
            Column {
                x: 16; y: 10; spacing: -5
                Label { text: "Memory" }
                Big { text: Math.round(root.st.mem); unit: "%"; size: 36 }
            }
            Note { text: root.st.memUsed.toFixed(1) + " of " + root.st.memTotal.toFixed(1) + " GiB" }
        }
        Card {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            implicitHeight: 128
            Column {
                x: 16; y: 10; spacing: -5
                Label { text: "Storage" }
                Big { text: Math.round(root.st.disk); unit: "%"; size: 36 }
            }
            Note { text: Math.max(0, Math.round(root.st.diskTotal - root.st.diskUsed)) + " GiB free" }
            Row {
                id: cells
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 16 }
                spacing: 3
                Repeater {
                    model: 24
                    Rectangle {
                        required property int index
                        width: (cells.width - 23 * cells.spacing) / 24; height: 22; radius: 3
                        color: index < Math.round(root.st.disk / 100 * 24) ? Theme.Shizuku.slateBlue : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.08)
                    }
                }
            }
        }
        Card {
            id: net
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            implicitHeight: 128
            // both lines share one scale, never finer than 64 KB/s so idle chatter stays flat
            readonly property real peak: Math.max(65536, ...root.st.rxHistory, ...root.st.txHistory) * 1.1
            Spark { anchors { fill: parent; margins: 1; topMargin: 66 } values: root.st.rxHistory; peak: net.peak; line: Theme.Shizuku.sage; fillAlpha: 0.30 }
            Spark { anchors { fill: parent; margins: 1; topMargin: 66 } values: root.st.txHistory; peak: net.peak; line: Theme.Shizuku.peach; fillAlpha: 0; thickness: 1.5 }
            Column {
                x: 16; y: 10; spacing: 4
                Label { text: "Network" }
                Row {
                    spacing: 18
                    Text { text: "󰇚 " + root.st.fmtRate(root.st.rx); color: Theme.Shizuku.sage; font.family: Theme.Fonts.mono; font.pixelSize: Theme.Fonts.sizeMd; font.weight: Font.Bold }
                    Text { text: "󰕒 " + root.st.fmtRate(root.st.tx); color: Theme.Shizuku.peach; font.family: Theme.Fonts.mono; font.pixelSize: Theme.Fonts.sizeMd; font.weight: Font.Bold }
                }
            }
        }
    }

    component Label: Text { color: Theme.Shizuku.fgDim; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd; font.weight: Font.Bold }
    component Note: Text {
        anchors { right: parent.right; top: parent.top; margins: 14; topMargin: 12 }
        color: Theme.Shizuku.fgDim; font.family: Theme.Fonts.mono; font.pixelSize: Theme.Fonts.sizeSm - 1
    }
    component Big: Row {
        id: big
        property alias text: num.text
        property string unit: ""
        property int size: 40
        spacing: 3
        Text { id: num; color: Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: big.size; font.weight: Font.Black }
        Text { anchors.baseline: num.baseline; text: big.unit; color: Theme.Shizuku.fgDim; font.family: Theme.Fonts.family; font.pixelSize: big.size * 0.42; font.weight: Font.Bold }
    }
    component Pip: Rectangle {
        id: pip
        property string label: ""
        property bool hot: false
        implicitWidth: pipText.implicitWidth + 18; implicitHeight: 26; radius: 8
        color: hot ? Theme.Shizuku.rose : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.08)
        Text { id: pipText; anchors.centerIn: parent; text: pip.label; color: pip.hot ? Theme.Shizuku.bg : Theme.Shizuku.fgDim; font.family: Theme.Fonts.mono; font.pixelSize: Theme.Fonts.sizeSm }
    }
}
