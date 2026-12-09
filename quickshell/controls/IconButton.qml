import QtQuick
import "../" as Theme

// Flat round icon button: tile surface, no border, like the quick tiles' chips.
Rectangle {
    id: root
    property string icon: ""
    property color accent: Theme.Shizuku.fg
    property bool filled: false
    property int size: 34
    property bool spinning: false
    signal tapped()

    implicitWidth: size; implicitHeight: size
    radius: size / 2
    color: filled ? Theme.Shizuku.alpha(accent, ma.containsMouse ? 0.30 : 0.18)
         : ma.containsMouse ? Theme.Shizuku.surface : Theme.Shizuku.surfaceAlt
    Behavior on color { ColorAnimation { duration: 140 } }
    scale: ma.pressed ? 0.92 : 1
    Behavior on scale { NumberAnimation { duration: 110 } }

    Text {
        id: glyph
        anchors.centerIn: parent
        text: root.icon
        RotationAnimator on rotation {
            running: root.spinning
            from: 0; to: 360; duration: 900; loops: Animation.Infinite
            onRunningChanged: if (!running) glyph.rotation = 0
        }
        color: root.filled || ma.containsMouse ? root.accent : Theme.Shizuku.alpha(root.accent, 0.72)
        Behavior on color { ColorAnimation { duration: 140 } }
        font.family: Theme.Fonts.mono
        font.pixelSize: Math.round(root.size * 0.45)
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.tapped()
    }
}
