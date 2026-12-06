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
    color: big ? Theme.Yoake.peach : (mba.containsMouse ? Theme.Yoake.alpha(Theme.Yoake.fg, 0.18) : Theme.Yoake.alpha(Theme.Yoake.fg, 0.1))
    scale: mba.pressed ? 0.92 : 1
    Behavior on scale { NumberAnimation { duration: 110 } }
    Text { anchors.centerIn: parent; text: parent.glyph; color: parent.big ? Theme.Yoake.bg : Theme.Yoake.fg; font.family: Theme.Fonts.family; font.pixelSize: parent.big ? 22 : 17 }
    MouseArea { id: mba; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.tapped() }
}
