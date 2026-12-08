import QtQuick
import QtQuick.Layouts
import "../" as Theme

// A rounded row: icon, title (+ hint), then whatever control is put inside.
Rectangle {
    id: root
    property string icon: ""
    property string title: ""
    property string hint: ""
    default property alias control: slot.data

    Layout.fillWidth: true
    implicitHeight: 58
    radius: 12
    color: Theme.Shizuku.alpha(Theme.Shizuku.surfaceAlt, 0.8)

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 16; anchors.rightMargin: 12
        spacing: 12
        Text { visible: root.icon !== ""; text: root.icon; color: Theme.Shizuku.peach; font.family: Theme.Fonts.family; font.pixelSize: 19 }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Text { Layout.fillWidth: true; text: root.title; color: Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd; elide: Text.ElideRight }
            Text { Layout.fillWidth: true; visible: text !== ""; text: root.hint; color: Theme.Shizuku.muted; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm - 2; elide: Text.ElideRight }
        }
        RowLayout { id: slot; spacing: 6 }
    }
}
