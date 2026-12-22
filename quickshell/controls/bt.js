.pragma library

// icon for a Bluetooth device, from the type BlueZ reports
function glyph(d) {
    const i = d.icon || ""
    if (i.includes("headset") || i.includes("headphone")) return "\u{F02CB}"
    if (i.includes("audio") || i.includes("speaker"))     return "\u{F04C3}"
    if (i.includes("mouse"))    return "\u{F037D}"
    if (i.includes("keyboard")) return "\u{F030C}"
    if (i.includes("gaming"))   return "\u{F02B4}"
    if (i.includes("phone"))    return "\u{F03F2}"
    if (i.includes("computer")) return "\u{F07C0}"
    if (i.includes("video") || i.includes("display")) return "\u{F0502}"
    if (i.includes("watch"))    return "\u{F0589}"
    return "\u{F00AF}"
}
