import QtQuick
import QtQuick.Layouts
import "../" as Theme

// Horizontal slider with its value. `picked` fires once, on release, so
// settings that reload Hyprland aren't spammed while dragging.
RowLayout {
    id: root
    property real from: 0
    property real to: 100
    property real step: 1
    property real value: 0
    property var format: v => String(v)
    signal picked(real v)
    spacing: 10

    property real _v: value
    onValueChanged: _v = value

    Item {
        id: track
        implicitWidth: 220; implicitHeight: 22
        readonly property real frac: Math.max(0, Math.min(1, (root._v - root.from) / (root.to - root.from)))
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width; height: 6; radius: 3
            color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.12)
            Rectangle { width: parent.width * track.frac; height: 6; radius: 3; color: Theme.Shizuku.peach }
        }
        Rectangle {
            x: parent.width * track.frac - 7
            anchors.verticalCenter: parent.verticalCenter
            width: 14; height: 14; radius: 7
            color: Theme.Shizuku.fg
            border.width: 2; border.color: Theme.Shizuku.peach
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            preventStealing: true
            function move(x) {
                const raw = root.from + Math.max(0, Math.min(1, x / width)) * (root.to - root.from)
                root._v = Math.round(Math.round(raw / root.step) * root.step * 100) / 100
            }
            onPressed: m => move(m.x)
            onPositionChanged: m => { if (pressed) move(m.x) }
            onReleased: root.picked(root._v)
        }
    }
    Text {
        Layout.preferredWidth: 52
        horizontalAlignment: Text.AlignRight
        text: root.format(root._v)
        color: Theme.Shizuku.fgDim
        font.family: Theme.Fonts.family
        font.pixelSize: Theme.Fonts.sizeSm
    }
}
