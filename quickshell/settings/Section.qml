import QtQuick
import QtQuick.Layouts
import "../" as Theme

// Group label inside a page: a slanted peach tick, then the name in spaced caps.
Item {
    id: root
    property string text: ""
    Layout.fillWidth: true
    Layout.topMargin: 8
    implicitHeight: 18
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: 4; height: 12
        color: Theme.Shizuku.peach
        antialiasing: true
        transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -0.32, 0, 1.9, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
    }
    Text {
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        text: root.text.toUpperCase()
        color: Theme.Shizuku.fgDim
        font.family: Theme.Fonts.family
        font.pixelSize: Theme.Fonts.sizeSm - 1
        font.weight: Font.Black
        font.letterSpacing: 1.8
    }
}
