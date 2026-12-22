.pragma library

// one line-icon per kind of app, for the bar
const known = [
    [/brave|firefox|chrom|zen|librewolf|vivaldi|browser/, "\u{F059F}"],
    [/kitty|foot|alacritty|ghostty|wezterm|terminal|konsole/, "\u{F018D}"],
    [/code|codium|jetbrains|idea|zed|neovide|nvim|emacs/, "\u{F0169}"],
    [/claude/, "\u{F0E0F}"],
    [/spotify|music|tidal|cider|lollypop|rhythm/, "\u{F075A}"],
    [/discord|vesktop|telegram|signal|whatsapp|slack|element/, "\u{F0B79}"],
    [/nautilus|thunar|dolphin|files|nemo|pcmanfm/, "\u{F024B}"],
    [/mpv|vlc|celluloid|totem|video/, "\u{F0567}"],
    [/gimp|inkscape|krita|figma|photo|loupe|eog|image/, "\u{F02E9}"],
    [/steam|lutris|heroic|game|minecraft/, "\u{F0297}"],
    [/obs/, "\u{F044B}"],
    [/zathura|evince|papers|okular|pdf|libreoffice|office/, "\u{F0219}"],
    [/thunderbird|mail|geary/, "\u{F01EE}"],
    [/settings|control|pavucontrol|blueman/, "\u{F0493}"]
]
function of(cls) {
    const c = (cls || "").toLowerCase()
    for (const [re, g] of known) if (re.test(c)) return g
    return "\u{F08C6}"
}
