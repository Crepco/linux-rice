// Draws the wallpaper on the Background layer of every screen; a new one wipes
// in as a slanted band from the middle whenever Theme.Shizuku.wallpaper changes.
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
        readonly property real slant: 0.32      // same lean as the picker cards

        // live wallpapers only play while they can be seen: paused under a
        // fullscreen window on this monitor and behind the lock screen
        readonly property bool live: !(Hyprland.monitorFor(win.screen)?.activeWorkspace?.hasFullscreen ?? false)
                                     && !Theme.Shizuku.locked
                                     && !Theme.Prefs.saver

        // A wallpaper inside a slanted window: `reveal` (0→1) opens it from the
        // middle outwards, while the picture itself stays upright and full screen.
        Component {
            id: layerComp
            Item {
                id: wipe
                property alias path: layer.path
                property alias kind: layer.kind
                property alias still: layer.still
                property alias playing: layer.playing
                property real reveal: 0
                signal ready()
                visible: reveal > 0
                height: stage.height
                width: (stage.width + win.slant * stage.height) * reveal
                x: (stage.width - width) / 2
                clip: reveal < 1
                transform: Matrix4x4 {
                    matrix: Qt.matrix4x4(1, -win.slant, 0, win.slant * stage.height / 2,
                                         0, 1, 0, 0,  0, 0, 1, 0,  0, 0, 0, 1)
                }
                Item {
                    x: -wipe.x
                    width: stage.width; height: stage.height
                    transform: Matrix4x4 {
                        matrix: Qt.matrix4x4(1, win.slant, 0, -win.slant * stage.height / 2,
                                             0, 1, 0, 0,  0, 0, 1, 0,  0, 0, 0, 1)
                    }
                    WallLayer { id: layer; onReady: wipe.ready() }
                }
            }
        }

        function show() {
            const y = Theme.Shizuku
            if (current && current.path === y.wallpaper) return
            const prev = current
            const next = layerComp.createObject(stage, { path: y.wallpaper, kind: y.wallKind, still: y.wallStill })
            next.playing = Qt.binding(() => win.live)
            current = next
            let started = false
            next.ready.connect(() => {
                if (started) return
                started = true
                // the very first wallpaper just appears
                if (!prev) next.reveal = 1
                else wipeIn.createObject(win, { target: next }).start()
            })
        }

        Component {
            id: wipeIn
            NumberAnimation {
                id: anim
                property: "reveal"; from: 0; to: 1
                duration: 900; easing.type: Easing.InOutCubic
                onFinished: {
                    // drop everything underneath the newest, fully revealed layer
                    if (anim.target === win.current)
                        for (const child of Array.from(stage.children))
                            if (child !== win.current) child.destroy()
                    anim.destroy()
                }
            }
        }

        Item {
            id: stage
            anchors.fill: parent
            // login entrance: settle from a slight zoom while the black lifts
            scale: 1 + 0.06 * (1 - Theme.Shizuku.outCubic(Theme.Shizuku.stage(0, 0.75)))
        }

        Connections {
            target: Theme.Shizuku
            function onWallpaperChanged() { Qt.callLater(win.show) }   // let wallKind/wallStill update first
        }
        Component.onCompleted: Qt.callLater(show)
    }
}
