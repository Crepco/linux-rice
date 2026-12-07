// Draws the wallpaper on the Background layer of every screen and cross-fades
// (with a slight settle-in zoom) whenever Theme.Yoake.wallpaper changes.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../" as Theme

Variants {
    model: Quickshell.screens

    PanelWindow {
        id: win
        required property var modelData
        screen: modelData
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.namespace: "quickshell-wallpaper"
        color: "black"

        property Item current: null

        // live wallpapers only play while they can be seen: paused under a
        // fullscreen window on this monitor and behind the lock screen
        readonly property bool live: !(Hyprland.monitorFor(win.screen)?.activeWorkspace?.hasFullscreen ?? false)
                                     && !Theme.Yoake.locked

        Component { id: layerComp; WallLayer {} }

        function show() {
            const y = Theme.Yoake
            if (current && current.path === y.wallpaper) return
            const next = layerComp.createObject(stage, { path: y.wallpaper, kind: y.wallKind, still: y.wallStill, opacity: 0, scale: 1.06 })
            next.playing = Qt.binding(() => win.live)
            const prev = current
            current = next
            next.ready.connect(() => {
                if (next.opacity > 0) return
                fadeIn.createObject(win, { target: next, prev: prev }).start()
            })
        }

        Component {
            id: fadeIn
            ParallelAnimation {
                id: anim
                property Item target
                property Item prev
                NumberAnimation { target: anim.target; property: "opacity"; to: 1; duration: 750; easing.type: Easing.InOutCubic }
                NumberAnimation { target: anim.target; property: "scale"; to: 1; duration: 1100; easing.type: Easing.OutCubic }
                onFinished: { if (anim.prev && anim.prev !== win.current) anim.prev.destroy(); anim.destroy() }
            }
        }

        Item { id: stage; anchors.fill: parent }

        Connections {
            target: Theme.Yoake
            function onWallpaperChanged() { Qt.callLater(win.show) }   // let wallKind/wallStill update first
        }
        Component.onCompleted: Qt.callLater(show)
    }
}
