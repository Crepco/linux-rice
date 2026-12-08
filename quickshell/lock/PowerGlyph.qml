import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Widgets
import "../" as Theme

Text {
    property string glyph: ""
    property string tip: ""
    property color hot: Theme.Shizuku.peach
    signal tapped()
    text: glyph
    color: pma.containsMouse ? hot : Theme.Shizuku.fgDim
    font.family: Theme.Fonts.family
    font.pixelSize: 20
    scale: pma.pressed ? 0.88 : pma.containsMouse ? 1.12 : 1
    Behavior on scale { NumberAnimation { duration: 120 } }
    Behavior on color { ColorAnimation { duration: 120 } }
    MouseArea { id: pma; anchors.fill: parent; anchors.margins: -8; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.tapped() }
}
