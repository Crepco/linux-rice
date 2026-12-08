pragma Singleton
import QtQuick

// Two voices: Nunito (rounded sans) for words, JetBrains Mono for numbers,
// clocks, keycaps and hex codes. Icons are Nerd Font glyphs; Qt falls back to
// the Nerd font for them when the text font is Nunito.
QtObject {
    readonly property string family: "Nunito"
    readonly property string mono: "JetBrainsMono Nerd Font"
    readonly property int sizeSm: 12
    readonly property int sizeMd: 14
    readonly property int sizeLg: 16
    readonly property int sizeXl: 19
}
