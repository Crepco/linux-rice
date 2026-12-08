import QtQuick
import "../" as Theme

Page {
    title: "Windows"
    subtitle: "How your windows look and move. Changes apply when you let go."
    readonly property var p: Theme.Prefs

    Section { text: "SPACING AND SHAPE" }
    Card {
        title: "Gap between windows"
        Slide { to: 20; value: p.get("look", "gaps_in", 5); format: v => v + " px"; onPicked: v => p.set("look", "gaps_in", v) }
    }
    Card {
        title: "Gap from screen edges"
        Slide { to: 40; value: p.get("look", "gaps_out", 12); format: v => v + " px"; onPicked: v => p.set("look", "gaps_out", v) }
    }
    Card {
        title: "Corner rounding"
        Slide { to: 28; value: p.get("look", "rounding", 12); format: v => v + " px"; onPicked: v => p.set("look", "rounding", v) }
    }
    Card {
        title: "Border thickness"
        Slide { to: 6; value: p.get("look", "border_size", 2); format: v => v + " px"; onPicked: v => p.set("look", "border_size", v) }
    }

    Section { text: "EFFECTS" }
    Card {
        title: "Blur"; hint: "Frosted glass behind see-through windows"
        Toggle { on: p.get("look", "blur", true); onFlipped: v => p.set("look", "blur", v) }
    }
    Card {
        title: "Blur strength"
        Slide { from: 1; to: 16; value: p.get("look", "blur_size", 8); onPicked: v => p.set("look", "blur_size", v) }
    }
    Card {
        title: "Unfocused windows"; hint: "100% is solid"
        Slide { from: 0.5; to: 1; step: 0.02; value: p.get("look", "inactive_opacity", 0.92); format: v => Math.round(v * 100) + "%"; onPicked: v => p.set("look", "inactive_opacity", v) }
    }
    Card {
        title: "Animations"
        Toggle { on: p.get("look", "animations", true); onFlipped: v => p.set("look", "animations", v) }
    }
    Card {
        title: "Animation speed"
        Repeater {
            model: [{ n: "Fast", v: 0.6 }, { n: "Normal", v: 1 }, { n: "Relaxed", v: 1.7 }]
            Chip {
                required property var modelData
                text: modelData.n
                current: p.get("look", "animSpeed", 1) === modelData.v
                onTapped: p.set("look", "animSpeed", modelData.v)
            }
        }
    }
    Chip { text: "Reset to defaults"; onTapped: p.reset("look") }
}
