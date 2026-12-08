import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Widgets
import "../" as Theme

Rectangle {
    property string glyph: ""
    property bool big: false
    signal tapped()
    implicitWidth: big ? 60 : 38; implicitHeight: 38
    radius: 13
    color: big ? Theme.Shizuku.peach : (mba.containsMouse ? Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.18) : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.1))
    scale: mba.pressed ? 0.92 : 1
    Behavior on scale { NumberAnimation { duration: 110 } }
    Text { anchors.centerIn: parent; text: parent.glyph; color: parent.big ? Theme.Shizuku.bg : Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: parent.big ? 22 : 17 }
    MouseArea { id: mba; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.tapped() }
}
