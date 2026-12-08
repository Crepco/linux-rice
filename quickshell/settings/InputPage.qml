import QtQuick
import "../" as Theme

Page {
    title: "Mouse & keyboard"
    subtitle: "Pointer, touchpad and key repeat."
    readonly property var p: Theme.Prefs

    Section { text: "POINTER" }
    Card {
        title: "Pointer speed"; hint: "Mouse and touchpad"
        Slide { from: -1; to: 1; step: 0.1; value: p.get("input", "sensitivity", 0); format: v => (v > 0 ? "+" : "") + v.toFixed(1); onPicked: v => p.set("input", "sensitivity", v) }
    }
    Section { text: "TOUCHPAD" }
    Card {
        title: "Natural scrolling"; hint: "Content follows your fingers"
        Toggle { on: p.get("input", "natural_scroll", true); onFlipped: v => p.set("input", "natural_scroll", v) }
    }
    Card {
        title: "Tap to click"
        Toggle { on: p.get("input", "tap_to_click", true); onFlipped: v => p.set("input", "tap_to_click", v) }
    }
    Card {
        title: "Ignore touchpad while typing"
        Toggle { on: p.get("input", "disable_while_typing", true); onFlipped: v => p.set("input", "disable_while_typing", v) }
    }
    Section { text: "KEYBOARD" }
    Card {
        title: "Repeat speed"; hint: "Characters per second when a key is held"
        Slide { from: 10; to: 60; value: p.get("input", "repeat_rate", 25); onPicked: v => p.set("input", "repeat_rate", v) }
    }
    Card {
        title: "Delay before repeating"
        Slide { from: 150; to: 1000; step: 50; value: p.get("input", "repeat_delay", 600); format: v => v + " ms"; onPicked: v => p.set("input", "repeat_delay", v) }
    }
    Chip { text: "Reset to defaults"; onTapped: p.reset("input") }
}
