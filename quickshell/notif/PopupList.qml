// Stacked notification popups, anchored top-right
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications
import "../" as Theme

Scope {
    id: root

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData
            screen: modelData

            anchors { top: true; right: true }
            margins.top: 46
            margins.right: 12

            // Fixed-size, transparent area where popups stack
            implicitWidth: 380
            implicitHeight: 600
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            // Only the stacked cards accept clicks; everywhere else passes through.
            mask: Region { item: stack.visible ? stack : null }

            ColumnLayout {
                id: stack
                visible: !Theme.Controls.dnd && Theme.Controls.open !== "inbox"      // the inbox lists them already
                anchors.top: parent.top
                anchors.right: parent.right
                spacing: 8
                width: 360

                Repeater {
                    // the model itself, not .values: an array would rebuild every popup
                    // (and restart its countdown) each time one comes or goes
                    model: Theme.Notifs.live

                    delegate: Popup {
                        required property var modelData
                        notif: modelData
                    }
                }
            }
        }
    }
}
