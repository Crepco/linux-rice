import QtQuick
import Quickshell
import Quickshell.Io

// Live spectrum from cava (0..100 per bar). Runs while this object exists.
Item {
    id: root
    property var bars: []
    visible: false
    Process {
        running: true
        command: ["cava", "-p", Quickshell.env("HOME") + "/.config/quickshell/dashboard/cava.conf"]
        stdout: SplitParser {
            onRead: line => { const v = line.split(";"); v.pop(); root.bars = v.map(Number) }
        }
    }
}
