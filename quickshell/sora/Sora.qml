import QtQuick
import Quickshell
import "../osd"

// The second rice: one frame per screen that everything grows out of (Frame.qml).
// The shared parts (settings, overview, capture…) come from the other folders and
// take this rice's shapes, type and colours through Theme.
Scope {
    Variants {
        model: Quickshell.screens
        Frame {}
    }
    Osd {}      // only while the frame is out of sight: focus mode or a fullscreen window
}
