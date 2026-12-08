import QtQuick
import QtQuick.Layouts
import "../" as Theme

// A glass row: icon in a soft tile, title (+ hint), then whatever control is put inside.
Rectangle {
    id: root
    property string icon: ""
    property string title: ""
    property string hint: ""
    default property alias control: slot.data

    Layout.fillWidth: true
    implicitHeight: hint !== "" ? 62 : 54
    radius: 14
    color: Theme.Shizuku.alpha(Theme.Shizuku.surface, hov.hovered ? 0.62 : 0.42)
    border.width: 1
    border.color: Theme.Shizuku.alpha(Theme.Shizuku.fg, hov.hovered ? 0.10 : 0.05)
    Behavior on color { ColorAnimation { duration: 140 } }
    HoverHandler { id: hov }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12; anchors.rightMargin: 14
        spacing: 12
        Rectangle {
            visible: root.icon !== ""
            implicitWidth: 34; implicitHeight: 34; radius: 10
            color: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.13)
            Text { anchors.centerIn: parent; text: root.icon; color: Theme.Shizuku.peach; font.family: Theme.Fonts.mono; font.pixelSize: 17 }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Text { Layout.fillWidth: true; text: root.title; color: Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd; font.weight: Font.Bold; elide: Text.ElideRight }
            Text { Layout.fillWidth: true; visible: text !== ""; text: root.hint; color: Theme.Shizuku.fgDim; opacity: 0.8; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm; elide: Text.ElideRight }
        }
        RowLayout { id: slot; spacing: 6 }
    }
}
