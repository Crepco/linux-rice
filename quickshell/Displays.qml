pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Monitor settings. Hyprland runs a Lua config, so changes go through
// `hyprctl eval 'hl.monitor{…}'` (`hyprctl keyword` is rejected).
// Every change is on trial: it reverts by itself unless kept, and keeping it
// writes ~/.config/hypr/monitors.lua, which hyprland.lua loads at start.
// Lives outside the panel so the countdown survives the panel closing.
Singleton {
    id: root

    property var monitors: []
    property var previous: null      // layout to go back to while on trial
    property int countdown: 0
    property string error: ""

    function refresh() { list.running = true }

    Process {
        id: list
        command: ["hyprctl", "monitors", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.monitors = JSON.parse(text)
                        .map(m => ({ name: m.name, width: m.width, height: m.height, refresh: m.refreshRate,
                                     x: m.x, y: m.y, scale: m.scale, transform: m.transform,
                                     modes: m.availableModes }))
                        .sort((a, b) => (a.x - b.x) || (a.y - b.y))
                } catch (e) { console.warn("monitors:", e) }
            }
        }
    }

    // refresh rates offered at the current resolution, highest first
    function rates(m) {
        const res = m.width + "x" + m.height + "@"
        const all = m.modes.filter(s => s.startsWith(res)).map(s => parseFloat(s.slice(res.length)))
        return [...new Set(all.map(r => Math.round(r)))].sort((a, b) => b - a)
            .map(r => all.find(v => Math.round(v) === r))
    }

    // size on the desktop after scale and rotation
    function logicalW(m) { return Math.round((m.transform % 2 ? m.height : m.width) / m.scale) }
    function logicalH(m) { return Math.round((m.transform % 2 ? m.width : m.height) / m.scale) }

    function lua(layout) {
        return layout.map(m => 'hl.monitor({ output = ' + JSON.stringify(m.name)
            + ', mode = "' + m.width + 'x' + m.height + '@' + m.refresh.toFixed(2) + '"'
            + ', position = "' + m.x + 'x' + m.y + '", scale = ' + m.scale
            + ', transform = ' + m.transform + ' })').join("\n")
    }

    function send(layout) {
        run.command = ["hyprctl", "eval", lua(layout)]
        run.running = true
    }
    Process {
        id: run
        stdout: StdioCollector { onStreamFinished: root.error = text.trim() === "ok" ? "" : text.trim() }
        onExited: settle.restart()
    }
    Timer { id: settle; interval: 500; onTriggered: root.refresh() }

    // try a new layout; the origin is shifted back to 0x0
    function attempt(layout) {
        if (run.running) return
        const minX = Math.min(...layout.map(m => m.x)), minY = Math.min(...layout.map(m => m.y))
        if (!previous) previous = monitors
        countdown = 10
        send(layout.map(m => Object.assign({}, m, { x: m.x - minX, y: m.y - minY })))
    }

    function change(name, props) {
        attempt(monitors.map(m => m.name === name ? Object.assign({}, m, props) : m))
    }

    // put one monitor against the bounding box of the others
    function place(name, side) {
        const me = monitors.find(m => m.name === name)
        const others = monitors.filter(m => m.name !== name)
        if (!me || !others.length) return
        let x = Math.min(...others.map(m => m.x)), y = Math.min(...others.map(m => m.y))
        if (side === "left")  x -= logicalW(me)
        if (side === "right") x = Math.max(...others.map(m => m.x + logicalW(m)))
        if (side === "above") y -= logicalH(me)
        if (side === "below") y = Math.max(...others.map(m => m.y + logicalH(m)))
        attempt(others.concat([Object.assign({}, me, { x: x, y: y })]))
    }

    function keep() {
        if (!previous) return
        previous = null
        countdown = 0
        saved.setText("-- written by the Displays page (quickshell/Displays.qml)\n" + lua(monitors) + "\n")
    }

    function revert() {
        if (!previous) return
        const back = previous
        previous = null
        countdown = 0
        send(back)
    }

    FileView {
        id: saved
        path: Quickshell.env("HOME") + "/.config/hypr/monitors.lua"
        preload: false
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.previous !== null
        onTriggered: if (--root.countdown <= 0) root.revert()
    }
}
