// The volume / brightness keys report here, whichever rice draws the answer.
import QtQuick
import Quickshell
import Quickshell.Io
import "../" as Theme

Scope {
    id: root
    readonly property var osd: Theme.OsdState
    IpcHandler {
        target: "osd"
        function volume(): void { root.osd.show("volume") }
        function brightness(): void { root.osd.show("brightness") }
        function power(): void { root.osd.show("power") }
    }
}
