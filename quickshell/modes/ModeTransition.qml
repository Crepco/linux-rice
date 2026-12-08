// Light ↔ dark transition. Freezes each screen (a grim snapshot laid over
// everything), switches the theme underneath so the shell, kitty, GTK and
// Spotify all recolour out of sight, then a circle grows from the cursor
// with a soft ring on its edge, revealing the new look.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../" as Theme

Scope {
    id: root
    Component.onCompleted: Theme.Shizuku.hasTransition = true
    Component.onDestruction: Theme.Shizuku.hasTransition = false

    readonly property string dir: Quickshell.env("XDG_RUNTIME_DIR") + "/shizuku-mode"
    property string target: ""
    property int stamp: 0                  // fresh file names, so images never come from cache
    property bool covering: false          // snapshots are up
    property real radius: 0                // the reveal circle
    property point origin: Qt.point(0, 0)  // global cursor position
    property bool revealing: false

    Connections {
        target: Theme.Shizuku
        function onModeRequested(mode) {
            if (root.covering) return
            root.target = mode
            root.stamp++
            snap.running = true
        }
        // the new palette landed: give apps a beat to repaint, then reveal
        function onLightChanged() { if (root.covering && !root.revealing) settle.restart() }
    }

    // cursor position + one snapshot per screen
    Process {
        id: snap
        command: ["sh", "-c",
            "mkdir -p '" + root.dir + "'; rm -f '" + root.dir + "'/*.png; hyprctl cursorpos; " +
            Quickshell.screens.map(s => "grim -l 0 -o '" + s.name + "' '" + root.dir + "/" + s.name + "-" + root.stamp + ".png' &").join(" ") + " wait"]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = text.match(/(-?\d+),\s*(-?\d+)/)
                root.origin = m ? Qt.point(+m[1], +m[2]) : Qt.point(0, 0)
            }
        }
        onExited: code => {
            if (code !== 0) { Theme.Shizuku.applyMode(root.target); return }   // no snapshot: just switch
            root.radius = 0
            root.revealing = false
            root.covering = true
            Qt.callLater(() => Theme.Shizuku.applyMode(root.target))
            bail.restart()
        }
    }

    Timer { id: settle; interval: 420; onTriggered: root.reveal() }
    Timer { id: bail; interval: 6000; onTriggered: if (root.covering && !root.revealing) root.reveal() }   // never get stuck frozen

    // just far enough to reach the farthest screen corner from the cursor
    function reveal() {
        let far = 0
        for (const sc of Quickshell.screens)
            for (const [x, y] of [[sc.x, sc.y], [sc.x + sc.width, sc.y], [sc.x, sc.y + sc.height], [sc.x + sc.width, sc.y + sc.height]])
                far = Math.max(far, Math.hypot(x - origin.x, y - origin.y))
        grow.to = far + 40
        revealing = true
        grow.restart()
    }
    NumberAnimation {
        id: grow
        target: root; property: "radius"
        from: 0; to: 2000
        duration: 900
        easing.type: Easing.InOutQuad
        onFinished: { root.covering = false; root.revealing = false }
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            visible: root.covering
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "quickshell-mode"
            color: "transparent"

            // cursor in this screen's coordinates
            readonly property real cx: root.origin.x - modelData.x
            readonly property real cy: root.origin.y - modelData.y

            Image {
                id: shot
                anchors.fill: parent
                source: root.covering ? "file://" + root.dir + "/" + win.modelData.name + "-" + root.stamp + ".png" : ""
                cache: false
                smooth: false
                visible: false
            }
            // the hole: everything inside the circle shows the new theme
            Item {
                id: hole
                anchors.fill: parent
                layer.enabled: true
                visible: false
                Rectangle {
                    x: win.cx - root.radius; y: win.cy - root.radius
                    width: root.radius * 2; height: width
                    radius: width / 2
                    color: "black"
                }
            }
            MultiEffect {
                anchors.fill: parent
                source: shot
                maskEnabled: true
                maskSource: hole
                maskInverted: true
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1.0
            }
            // the travelling edge: a soft accent ring
            Rectangle {
                visible: root.revealing && root.radius > 2
                x: win.cx - root.radius - 3; y: win.cy - root.radius - 3
                width: root.radius * 2 + 6; height: width
                radius: width / 2
                color: "transparent"
                border.width: 3
                border.color: Theme.Shizuku.alpha(Theme.Shizuku.peach, Math.max(0, 0.85 * (1 - root.radius / grow.to)))
            }
            Rectangle {
                visible: root.revealing && root.radius > 2
                x: win.cx - root.radius - 14; y: win.cy - root.radius - 14
                width: root.radius * 2 + 28; height: width
                radius: width / 2
                color: "transparent"
                border.width: 10
                border.color: Theme.Shizuku.alpha(Theme.Shizuku.peach, Math.max(0, 0.2 * (1 - root.radius / grow.to)))
            }
        }
    }
}
