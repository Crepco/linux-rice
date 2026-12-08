import QtQuick
import QtQuick.Shapes
import "../" as Theme

// Lock-press intro: a padlock tile spins up into the centre, its shackle snaps
// shut, then the tile swells and dissolves into the lock screen.
// Emits reveal() when the lock screen should start fading in.
Item {
    id: root
    anchors.fill: parent
    signal reveal()

    property real shackle: -14      // open → 0 closed

    // dim the wallpaper while the tile is on stage
    Rectangle {
        id: scrim
        anchors.fill: parent
        color: "#000000"
        opacity: 0.45
    }

    Rectangle {
        id: tile
        anchors.centerIn: parent
        width: 168; height: 168
        radius: 46
        antialiasing: true
        color: Theme.Shizuku.fg
        scale: 0.2
        rotation: -260
        opacity: 0
        layer.enabled: true
        layer.smooth: true
        layer.samples: 4

        Item {
            id: icon
            anchors.centerIn: parent
            width: 100; height: 100

            // shackle
            Shape {
                anchors.fill: parent
                y: root.shackle
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    fillColor: "transparent"
                    strokeColor: Theme.Shizuku.bg
                    strokeWidth: 9
                    capStyle: ShapePath.RoundCap
                    PathSvg { path: "M33 48 V33 A17 17 0 0 1 67 33 V48" }
                }
            }
            // body
            Rectangle {
                x: 20; y: 45; width: 60; height: 44
                radius: 11
                color: "transparent"
                border.width: 9
                border.color: Theme.Shizuku.bg
                antialiasing: true
            }
            // keyhole
            Rectangle {
                x: 50 - 6.5; y: 67 - 6.5; width: 13; height: 13; radius: 6.5
                color: Theme.Shizuku.bg
            }
        }
    }

    Component.onCompleted: seq.start()

    SequentialAnimation {
        id: seq
        // spin up
        ParallelAnimation {
            NumberAnimation { target: tile; property: "opacity"; to: 1; duration: 110 }
            NumberAnimation { target: tile; property: "scale"; to: 1; duration: 340; easing.type: Easing.OutBack; easing.overshoot: 1.4 }
            NumberAnimation { target: tile; property: "rotation"; to: -22; duration: 380; easing.type: Easing.OutCubic }
        }
        // settle upright, shackle snaps shut with a little squash
        ParallelAnimation {
            NumberAnimation { target: tile; property: "rotation"; to: 0; duration: 180; easing.type: Easing.OutBack; easing.overshoot: 2 }
            SequentialAnimation {
                PauseAnimation { duration: 40 }
                NumberAnimation { target: root; property: "shackle"; to: 0; duration: 100; easing.type: Easing.InQuad }
                NumberAnimation { target: tile; property: "scale"; to: 0.9; duration: 50; easing.type: Easing.OutQuad }
                NumberAnimation { target: tile; property: "scale"; to: 1; duration: 130; easing.type: Easing.OutBack; easing.overshoot: 2.2 }
            }
        }
        PauseAnimation { duration: 80 }
        ScriptAction { script: root.reveal() }
        // swell into the lock screen
        ParallelAnimation {
            NumberAnimation { target: icon; property: "opacity"; to: 0; duration: 110 }
            NumberAnimation { target: tile; property: "scale"; to: 7; duration: 370; easing.type: Easing.InCubic }
            NumberAnimation { target: tile; property: "radius"; to: 84; duration: 370 }
            NumberAnimation { target: tile; property: "opacity"; to: 0; duration: 310; easing.type: Easing.InQuad }
            NumberAnimation { target: scrim; property: "opacity"; to: 0; duration: 310; easing.type: Easing.OutCubic }
        }
        ScriptAction { script: root.visible = false }
    }
}
