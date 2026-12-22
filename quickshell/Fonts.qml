pragma Singleton
import QtQuick
import "." as Theme

// Two voices: Nunito (rounded sans) for words, JetBrains Mono for numbers,
// clocks, keycaps and hex codes. Icons are Nerd Font glyphs; Qt falls back to
// the Nerd font for them when the text font is Nunito.
QtObject {
    readonly property string family: Theme.Rice.shizuku ? "Nunito" : "Adwaita Sans"
    readonly property string display: Theme.Rice.sora ? "URW Gothic" : family      // large numerals
    readonly property string mono: "JetBrainsMono Nerd Font"
    readonly property int sizeSm: 12
    readonly property int sizeMd: 14
    readonly property int sizeLg: 16
    readonly property int sizeXl: 19
}
