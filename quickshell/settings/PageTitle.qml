import QtQuick
import QtQuick.Layouts
import "../" as Theme

// Page heading: a big rounded title, a slanted peach dash under it (the
// picker's lean), and one line of explanation.
ColumnLayout {
    id: root
    property string title: ""
    property string subtitle: ""
    spacing: 4
    Text {
        text: root.title
        color: Theme.Shizuku.fg
        font.family: Theme.Fonts.family
        font.pixelSize: 28
        font.weight: Font.Black
        font.letterSpacing: -0.3
    }
    Row {
        spacing: 4
        Layout.topMargin: 1
        Layout.bottomMargin: 2
        Repeater {
            model: [{ w: 30, c: Theme.Shizuku.peach }, { w: 10, c: Theme.Shizuku.cream }, { w: 6, c: Theme.Shizuku.slateBlue }]
            Rectangle {
                required property var modelData
                width: modelData.w; height: 4
                color: modelData.c
                antialiasing: true
                transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -0.6, 0, 1.2, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
            }
        }
    }
    Text {
        Layout.fillWidth: true
        visible: text !== ""
        text: root.subtitle
        color: Theme.Shizuku.fgDim
        font.family: Theme.Fonts.family
        font.pixelSize: Theme.Fonts.sizeSm + 1
        wrapMode: Text.WordWrap
    }
}
