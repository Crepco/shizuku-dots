pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Which Linux this is, from /etc/os-release: its name for the lock screen and
// its Nerd Font logo for the bar (Tux when it isn't one we know).
Singleton {
    id: root
    property string id: ""
    property string name: "Linux"

    readonly property string logo: ({
        "arch": "\u{F303}", "ubuntu": "\u{F31B}", "debian": "\u{F306}", "fedora": "\u{F30A}",
        "linuxmint": "\u{F30E}", "pop": "\u{F32A}", "manjaro": "\u{F312}", "endeavouros": "\u{F322}",
        "opensuse": "\u{F314}", "opensuse-tumbleweed": "\u{F314}", "nixos": "\u{F313}", "gentoo": "\u{F30D}",
        "void": "\u{F32E}", "kali": "\u{F327}", "zorin": "\u{F32F}"
    })[id] ?? "\u{F31A}"

    FileView {
        path: "/etc/os-release"
        blockLoading: true
        printErrors: false
        onLoaded: {
            const get = k => { const m = text().match(new RegExp("^" + k + "=\"?([^\"\\n]*)\"?", "m")); return m ? m[1] : "" }
            root.id = get("ID").toLowerCase()
            root.name = get("NAME") || "Linux"
        }
    }
}
