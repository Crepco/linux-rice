pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Shizuku palette. Colours follow the wallpaper: scripts/wallpaper.py
// writes ~/.cache/shizuku/theme.json and every colour here eases to the new value.
// The literals below are the original palette, used until a theme exists.
Singleton {
    id: root

    readonly property string themePath: Quickshell.env("HOME") + "/.cache/shizuku/theme.json"
    property var theme: null
    readonly property var c: theme?.colors ?? ({})

    // current wallpaper (for the background, lock screen, picker)
    readonly property string wallpaper: theme?.wallpaper ?? (Quickshell.env("HOME") + "/Pictures/wallpapers/wallpaper.png")
    readonly property string wallKind: theme?.kind ?? "image"
    readonly property string wallStill: theme?.still ?? wallpaper
    readonly property bool light: theme?.mode === "light"

    FileView {
        path: root.themePath
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { root.theme = JSON.parse(text()) } catch (e) { console.warn("theme.json:", e) } }
    }

    property color bg:         c.bg         ?? "#20202F"
    property color surface:    c.surface    ?? "#363849"
    property color surfaceAlt: c.surfaceAlt ?? "#2A2A3C"
    property color border:     c.border     ?? "#4D4F63"
    property color borderMid:  c.borderMid  ?? "#6F7288"

    property color fg:         c.fg         ?? "#E9CDB0"
    property color fgDim:      c.fgDim      ?? "#C5B8AB"
    property color muted:      c.muted      ?? "#9E8C9C"

    // Accents
    property color peach:      c.peach      ?? "#E2AAA1"  // primary
    property color peachHi:    c.peachHi    ?? "#EBBDA5"
    property color cream:      c.cream      ?? "#E9CDB0"  // secondary
    property color mauve:      c.mauve      ?? "#9E8C9C"  // tertiary
    property color slateBlue:  c.slateBlue  ?? "#7A8CA8"
    property color sage:       c.sage       ?? "#90A89C"
    property color teal:       c.teal       ?? "#8AA0A0"
    property color purple:     c.purple     ?? "#9E8C9C"
    property color rose:       c.rose       ?? "#C08080"  // error / critical

    // ease every colour when the wallpaper changes
    Behavior on bg         { ColorAnimation { duration: 600; easing.type: Easing.InOutQuad } }
    Behavior on surface    { ColorAnimation { duration: 600; easing.type: Easing.InOutQuad } }
    Behavior on surfaceAlt { ColorAnimation { duration: 600; easing.type: Easing.InOutQuad } }
    Behavior on border     { ColorAnimation { duration: 600; easing.type: Easing.InOutQuad } }
    Behavior on borderMid  { ColorAnimation { duration: 600; easing.type: Easing.InOutQuad } }
    Behavior on fg         { ColorAnimation { duration: 600; easing.type: Easing.InOutQuad } }
    Behavior on fgDim      { ColorAnimation { duration: 600; easing.type: Easing.InOutQuad } }
    Behavior on muted      { ColorAnimation { duration: 600; easing.type: Easing.InOutQuad } }
    Behavior on peach      { ColorAnimation { duration: 600; easing.type: Easing.InOutQuad } }
    Behavior on peachHi    { ColorAnimation { duration: 600; easing.type: Easing.InOutQuad } }
    Behavior on cream      { ColorAnimation { duration: 600; easing.type: Easing.InOutQuad } }
    Behavior on mauve      { ColorAnimation { duration: 600; easing.type: Easing.InOutQuad } }
    Behavior on slateBlue  { ColorAnimation { duration: 600; easing.type: Easing.InOutQuad } }
    Behavior on sage       { ColorAnimation { duration: 600; easing.type: Easing.InOutQuad } }
    Behavior on teal       { ColorAnimation { duration: 600; easing.type: Easing.InOutQuad } }
    Behavior on purple     { ColorAnimation { duration: 600; easing.type: Easing.InOutQuad } }
    Behavior on rose       { ColorAnimation { duration: 600; easing.type: Easing.InOutQuad } }

    // Shape tokens
    readonly property int radiusSm: 8
    readonly property int radiusMd: 12
    readonly property int radiusLg: 18
    readonly property int radiusXl: 24

    function alpha(color, a) { return Qt.rgba(color.r, color.g, color.b, a); }

    // login entrance timeline, 0 → 1 (modes/Entrance.qml); 1 = settled
    property real entrance: 1
    // ease helpers for it
    function stage(from, len) { return Math.max(0, Math.min(1, (entrance - from) / len)) }
    function outBack(t) { const k = 1.6; t -= 1; return 1 + (k + 1) * t * t * t + k * t * t }
    function outCubic(t) { return 1 - Math.pow(1 - t, 3) }

    // set by lock/LockScreen.qml — the live wallpaper pauses while locked
    property bool locked: false

    // ── wallpaper switching ──
    property bool switching: false
    function setWallpaper(path) {
        if (switching) return
        switching = true
        setProc.command = [Quickshell.env("HOME") + "/.config/quickshell/scripts/wallpaper.py", "set", path]
        setProc.running = true
    }
    Process {
        id: setProc
        onExited: root.switching = false
    }

    // light / dark: same wallpaper colours on a flipped lightness ramp
    // modes/ModeTransition.qml sets hasTransition and listens for modeRequested:
    // it freezes the screen, calls applyMode(), then reveals the new look
    property bool hasTransition: false
    signal modeRequested(string mode)
    function setMode(mode) {      // "dark" | "light" | "toggle"
        if (switching) return
        const target = mode === "toggle" ? (light ? "dark" : "light") : mode
        if (target === (light ? "light" : "dark")) return
        if (hasTransition) modeRequested(target)
        else applyMode(target)
    }
    function applyMode(mode) {
        switching = true
        setProc.command = [Quickshell.env("HOME") + "/.config/quickshell/scripts/wallpaper.py", "mode", mode]
        setProc.running = true
    }
}
