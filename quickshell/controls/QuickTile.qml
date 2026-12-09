import QtQuick
import QtQuick.Layouts
import "../" as Theme

// Quick-settings tile in Shizuku's own language: a flat tile and a slanted
// chip (the picker / settings-marker lean) that fills with the accent when on.
// Left part toggles; optional chevron on the right opens a detail page.
Rectangle {
    id: root
    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property bool active: false
    property bool hasPage: false
    property color accent: Theme.Shizuku.peach
    signal toggled()
    signal opened()

    readonly property real slant: 0.32

    implicitHeight: 60
    radius: 10
    color: mainMa.containsMouse || chevMa.containsMouse ? Theme.Shizuku.surface : Theme.Shizuku.surfaceAlt
    Behavior on color { ColorAnimation { duration: 160 } }

    scale: mainMa.pressed || chevMa.pressed ? 0.97 : 1
    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: root.hasPage ? 6 : 12
        spacing: 12

        // the slanted chip
        Item {
            Layout.preferredWidth: 38; Layout.preferredHeight: 34
            Rectangle {
                anchors.fill: parent
                radius: 5
                antialiasing: true
                color: root.active ? root.accent : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.06)
                Behavior on color { ColorAnimation { duration: 180 } }
                transform: Matrix4x4 {
                    matrix: Qt.matrix4x4(1, -root.slant * 0.5, 0, root.slant * 0.5 * 17,
                                         0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)
                }
            }
            Text {
                anchors.centerIn: parent
                text: root.icon
                color: root.active ? Theme.Shizuku.bg : Theme.Shizuku.muted
                font.family: Theme.Fonts.mono
                font.pixelSize: 17
                Behavior on color { ColorAnimation { duration: 180 } }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Text {
                Layout.fillWidth: true
                text: root.title
                color: root.active ? Theme.Shizuku.fg : Theme.Shizuku.fgDim
                font.family: Theme.Fonts.family
                font.pixelSize: Theme.Fonts.sizeMd
                font.weight: Font.Bold
                elide: Text.ElideRight
            }
            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: root.subtitle
                color: Theme.Shizuku.muted
                font.family: Theme.Fonts.mono
                font.pixelSize: Theme.Fonts.sizeSm - 2
                elide: Text.ElideRight
            }
        }

        Rectangle {
            visible: root.hasPage
            Layout.preferredWidth: 26; Layout.preferredHeight: 26
            radius: 8
            color: chevMa.containsMouse ? Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.08) : "transparent"
            Text {
                anchors.centerIn: parent
                text: "󰅂"
                color: chevMa.containsMouse ? Theme.Shizuku.fg : Theme.Shizuku.muted
                font.family: Theme.Fonts.mono
                font.pixelSize: 16
            }
            MouseArea {
                id: chevMa
                anchors.fill: parent
                anchors.margins: -6
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.opened()
            }
        }
    }

    MouseArea {
        id: mainMa
        anchors.fill: parent
        anchors.rightMargin: root.hasPage ? 40 : 0
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}
