// Login entrance, once per login: the screen fades up from black while the
// wallpaper settles from a slight zoom, the bar islands drop in one after
// another, and the clock spins its digits before landing on the time.
// It drives Theme.Shizuku.entrance (0 → 1); the bar, clock and wallpaper read
// that. A flag in $XDG_RUNTIME_DIR (cleared when you log out) keeps Quickshell
// restarts from replaying it. Watch it again: qs ipc call entrance play
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../" as Theme

Scope {
    id: root
    readonly property string flagPath: Quickshell.env("XDG_RUNTIME_DIR") + "/shizuku-entered"

    // read synchronously, so the black is up before the first frame on login
    FileView { id: flag; path: root.flagPath; blockLoading: true; printErrors: false }
    Component.onCompleted: if (!flag.loaded) play()

    IpcHandler {
        target: "entrance"
        function play(): void { root.play() }
    }

    // black first; the timeline starts once it's surely on screen
    property bool covering: false
    function play() {
        Theme.Shizuku.entrance = 0
        covering = true
        start.restart()
        Quickshell.execDetached(["sh", "-c", "echo 1 > '" + flagPath + "'"])
    }

    Timer { id: start; interval: 150; onTriggered: timeline.restart() }
    NumberAnimation {
        id: timeline
        target: Theme.Shizuku; property: "entrance"
        from: 0; to: 1
        duration: 1700
        onStopped: { Theme.Shizuku.entrance = 1; root.covering = false }   // never leave the shell half-entered
    }

    // the black that lifts
    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            visible: root.covering && Theme.Shizuku.entrance < 0.5
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "quickshell-entrance"
            mask: Region {}           // clicks go straight through
            color: Qt.rgba(0, 0, 0, 1 - Theme.Shizuku.outCubic(Theme.Shizuku.stage(0.04, 0.42)))
        }
    }
}
