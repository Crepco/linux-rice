import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Widgets
import "../" as Theme

Rectangle {
    id: ng
    required property var modelData
    width: ListView.view.width
    implicitHeight: ngRow.implicitHeight + 20
    radius: 14
    color: ngm.containsMouse ? Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.05) : "transparent"
    MouseArea { id: ngm; anchors.fill: parent; hoverEnabled: true }

    RowLayout {
        id: ngRow
        anchors.left: parent.left; anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 10
        spacing: 12

        Rectangle {
            Layout.alignment: Qt.AlignTop
            implicitWidth: 40; implicitHeight: 40; radius: 20
            color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.08)
            IconImage {
                anchors.centerIn: parent
                implicitSize: 24
                source: ng.modelData.icon
                visible: ng.modelData.icon !== "" && status === Image.Ready
            }
            Text {
                anchors.centerIn: parent
                visible: ng.modelData.icon === ""
                text: "\u{F009A}"
                color: Theme.Shizuku.cream
                font.family: Theme.Fonts.family
                font.pixelSize: 18
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 3
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Text { Layout.fillWidth: true; text: ng.modelData.app; color: Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd; font.weight: Font.DemiBold; elide: Text.ElideRight }
                Text { text: Theme.Notifs.ago(ng.modelData.items[0].time); color: Theme.Shizuku.muted; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm - 1 }
                Rectangle {
                    visible: ng.modelData.items.length > 1
                    implicitWidth: cnt.implicitWidth + 12; implicitHeight: 18; radius: 6
                    color: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.2)
                    Text { id: cnt; anchors.centerIn: parent; text: ng.modelData.items.length; color: Theme.Shizuku.peach; font.family: Theme.Fonts.family; font.pixelSize: 10; font.weight: Font.Bold }
                }
            }
            Repeater {
                model: ng.modelData.items.slice(0, 3)
                Text {
                    required property var modelData
                    Layout.fillWidth: true
                    textFormat: Text.StyledText
                    text: "<font color='" + Theme.Shizuku.fgDim + "'>" + modelData.summary + "</font>"
                        + (modelData.body ? "  <font color='" + Theme.Shizuku.muted + "'>" + modelData.body.replace(/\n/g, " ") + "</font>" : "")
                    font.family: Theme.Fonts.family
                    font.pixelSize: Theme.Fonts.sizeSm
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }
            }
        }
    }
}
