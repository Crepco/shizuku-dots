// Shizuku Quickshell — entry point.
// The parts at the top are shared; the two blocks at the bottom are the rices
// (Rice.qml), and only the one in use is loaded.

import QtQuick
import Quickshell
import "bar"
import "notif"
import "launcher"
import "lock"
import "osd"
import "controls"
import "wallpaper"
import "clipboard"
import "settings"
import "overview"
import "polkit"
import "modes"
import "keys"
import "notes"
import "capture"
import "switcher"
import "stage"
import "sora"
import "." as Theme

ShellRoot {
    Background {}
    Picker {}
    Overview {}
    PolkitDialog {}
    ModeTransition {}
    Entrance {}
    Focus {}
    Cheatsheet {}
    Clipboard {}
    Notes {}
    Settings {}
    Hush {}
    Capture {}
    Print {}
    Pins {}
    RecFrame {}
    Switcher {}
    Stage {}
    Launcher {}
    LockScreen {}
    ControlPanels {}
    OsdKeys {}
    RiceTransition {}
    RicePicker {}

    LazyLoader {
        active: !Theme.Rice.sora
        component: Scope {
            Bar {}
            PopupList {}
            Osd {}
        }
    }
    LazyLoader {
        active: Theme.Rice.sora
        component: Sora {}
    }
}
