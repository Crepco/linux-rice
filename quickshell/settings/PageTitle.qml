import QtQuick
import QtQuick.Layouts
import "../" as Theme

// Heading + one line of explanation at the top of a settings page.
ColumnLayout {
    id: root
    property string title: ""
    property string subtitle: ""
    spacing: 2
    Text {
        text: root.title
        color: Theme.Shizuku.fg
        font.family: Theme.Fonts.family
        font.pixelSize: 20
        font.weight: Font.Bold
    }
    Text {
        Layout.fillWidth: true
        text: root.subtitle
        color: Theme.Shizuku.muted
        font.family: Theme.Fonts.family
        font.pixelSize: Theme.Fonts.sizeSm
        elide: Text.ElideRight
    }
}
