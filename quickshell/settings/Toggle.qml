import QtQuick
import "../" as Theme

Rectangle {
    id: root
    property bool on: false
    signal flipped(bool value)
    implicitWidth: 46; implicitHeight: 26; radius: 13
    color: on ? Theme.Shizuku.peach : Theme.Shizuku.surface
    Behavior on color { ColorAnimation { duration: 140 } }
    Rectangle {
        width: 20; height: 20; radius: 10; y: 3
        x: root.on ? 23 : 3
        color: root.on ? Theme.Shizuku.bg : Theme.Shizuku.fgDim
        Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.flipped(!root.on) }
}
