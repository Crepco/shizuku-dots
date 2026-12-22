import QtQuick
import Quickshell
import Quickshell.Io
import "../" as Theme
import "../osd"

// The Tsukue rice (机, a desk): one column on the right holds the time, search, the
// open windows by name, today's list, the music and every control. At rest it is a
// strip of icons; the pointer opens it, and one key keeps it open.
Scope {
    id: root
    Osd {}      // volume and brightness over a fullscreen app, where the column is out of sight
    Variants {
        model: Quickshell.screens
        Desk { hub: root }
    }

    // qs ipc call column fold | add
    signal adding()
    IpcHandler {
        target: "column"
        function fold(): void { Theme.Prefs.set("desk", "folded", !Theme.Prefs.get("desk", "folded", true), false) }
        function add(): void { root.adding() }
    }
}
