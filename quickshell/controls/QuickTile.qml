import QtQuick
import QtQuick.Layouts
import "../" as Theme

// GNOME/Android-style quick-settings tile. Left part toggles; optional chevron
// on the right opens a detail page.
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

    implicitHeight: 60
    radius: 12
    // on = a soft wash of the accent, not a solid block: easy on the eyes on any wallpaper
    color: active ? Qt.tint(mainMa.containsMouse ? Theme.Shizuku.surface : Theme.Shizuku.surfaceAlt, Theme.Shizuku.alpha(accent, 0.20))
                  : (mainMa.containsMouse ? Theme.Shizuku.surface : Theme.Shizuku.surfaceAlt)
    border.width: 1
    border.color: active ? Theme.Shizuku.alpha(accent, 0.45) : Theme.Shizuku.alpha(Theme.Shizuku.border, 0.6)
    Behavior on color { ColorAnimation { duration: 180 } }

    readonly property color ink: Theme.Shizuku.fg

    scale: mainMa.pressed || chevMa.pressed ? 0.97 : 1
    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: root.hasPage ? 4 : 12
        spacing: 9

        Rectangle {
            Layout.preferredWidth: 36; Layout.preferredHeight: 36
            radius: 10
            color: root.active ? Theme.Shizuku.alpha(root.accent, 0.85) : Theme.Shizuku.alpha(root.accent, 0.14)
            Text {
                anchors.centerIn: parent
                text: root.icon
                color: root.active ? Theme.Shizuku.bg : root.accent
                font.family: Theme.Fonts.mono
                font.pixelSize: 17
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Text {
                Layout.fillWidth: true
                text: root.title
                color: root.ink
                font.family: Theme.Fonts.family
                font.pixelSize: Theme.Fonts.sizeMd
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: root.subtitle
                color: root.active ? Theme.Shizuku.fgDim : Theme.Shizuku.muted
                font.family: Theme.Fonts.family
                font.pixelSize: Theme.Fonts.sizeSm - 1
                elide: Text.ElideRight
            }
        }

        Rectangle {
            visible: root.hasPage
            Layout.preferredWidth: 28; Layout.fillHeight: true
            Layout.topMargin: 6; Layout.bottomMargin: 6
            radius: 12
            color: chevMa.containsMouse
                 ? Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.08)
                 : "transparent"
            Rectangle {   // divider
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: 1; height: parent.height * 0.6
                color: root.active ? Theme.Shizuku.alpha(root.accent, 0.35) : Theme.Shizuku.border
            }
            Text {
                anchors.centerIn: parent
                text: "󰅂"
                color: root.ink
                font.family: Theme.Fonts.mono
                font.pixelSize: 16
            }
            MouseArea {
                id: chevMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.opened()
            }
        }
    }

    MouseArea {
        id: mainMa
        anchors.fill: parent
        anchors.rightMargin: root.hasPage ? 34 : 0
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}
