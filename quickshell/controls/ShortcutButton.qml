import QtQuick
import QtQuick.Layouts
import "../" as Theme

// Flat shortcut under the quick tiles: same surface as the tiles, no border;
// the icon picks up the accent on hover.
Rectangle {
    id: root
    property string icon: ""
    property string text: ""
    signal tapped()

    implicitHeight: 40
    radius: 10
    color: ma.containsMouse ? Theme.Shizuku.surface : Theme.Shizuku.surfaceAlt
    Behavior on color { ColorAnimation { duration: 160 } }
    scale: ma.pressed ? 0.97 : 1
    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

    Row {
        anchors.centerIn: parent
        spacing: 8
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.icon
            color: ma.containsMouse ? Theme.Shizuku.peach : Theme.Shizuku.muted
            font.family: Theme.Fonts.mono
            font.pixelSize: 15
            Behavior on color { ColorAnimation { duration: 160 } }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            color: ma.containsMouse ? Theme.Shizuku.fg : Theme.Shizuku.fgDim
            font.family: Theme.Fonts.family
            font.pixelSize: Theme.Fonts.sizeSm
            font.weight: Font.Bold
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.tapped()
    }
}
