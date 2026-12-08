import QtQuick
import "../" as Theme

Rectangle {
    id: root
    property string text: ""
    property bool current: false
    signal tapped()
    implicitWidth: Math.max(38, label.implicitWidth + 20); implicitHeight: 30; radius: 8
    color: current ? Theme.Shizuku.peach : ma.containsMouse ? Theme.Shizuku.surface : Theme.Shizuku.alpha(Theme.Shizuku.surface, 0.45)
    Text {
        id: label
        anchors.centerIn: parent
        text: root.text
        color: root.current ? Theme.Shizuku.bg : Theme.Shizuku.fg
        font.family: Theme.Fonts.family
        font.pixelSize: Theme.Fonts.sizeSm
    }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.tapped() }
}
