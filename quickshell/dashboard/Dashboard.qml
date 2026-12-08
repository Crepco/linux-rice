import QtQuick
import QtQuick.Layouts
import "../" as Theme
import "../controls"

// Clock-island dashboard: tabs for Dashboard / Media / Performance / Controls.
ColumnLayout {
    id: root
    spacing: 14

    readonly property int tab: Theme.Controls.dashTab
    readonly property var tabs: [["󰕮", "Dashboard"], ["󰝚", "Media"], ["󰓅", "Performance"], ["󰒓", "Controls"]]

    // ── Tab bar ──
    Item {
        Layout.fillWidth: true
        implicitHeight: 46

        Row {
            id: tabRow
            anchors.fill: parent
            Repeater {
                model: root.tabs
                Item {
                    id: tabItem
                    required property var modelData
                    required property int index
                    readonly property bool active: root.tab === index
                    width: tabRow.width / root.tabs.length
                    height: tabRow.height
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 2
                        anchors.bottomMargin: 6
                        radius: 8
                        color: tma.containsMouse && !tabItem.active ? Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.05) : "transparent"
                    }
                    Column {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -3
                        spacing: 2
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: tabItem.modelData[0]
                            color: tabItem.active ? Theme.Shizuku.peach : Theme.Shizuku.muted
                            font.family: Theme.Fonts.family
                            font.pixelSize: 17
                            Behavior on color { ColorAnimation { duration: 160 } }
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: tabItem.modelData[1]
                            color: tabItem.active ? Theme.Shizuku.fg : Theme.Shizuku.muted
                            font.family: Theme.Fonts.family
                            font.pixelSize: Theme.Fonts.sizeSm
                            font.weight: tabItem.active ? Font.DemiBold : Font.Normal
                            Behavior on color { ColorAnimation { duration: 160 } }
                        }
                    }
                    MouseArea {
                        id: tma
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Theme.Controls.dashTab = tabItem.index
                    }
                }
            }
        }
        // baseline + sliding indicator
        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width; height: 1
            color: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.14)
        }
        Rectangle {
            anchors.bottom: parent.bottom
            height: 3; radius: 1.5
            width: 72
            x: (root.tab + 0.5) * (parent.width / root.tabs.length) - width / 2
            color: Theme.Shizuku.peach
            Behavior on x { NumberAnimation { duration: 280; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
        }
    }

    // ── Pages ──
    Loader {
        id: page
        Layout.fillWidth: true
        sourceComponent: [homeC, mediaC, perfC, ccC][root.tab] ?? homeC
        onLoaded: enter.restart()
        ParallelAnimation {
            id: enter
            NumberAnimation { target: page.item; property: "opacity"; from: 0; to: 1; duration: 200 }
            NumberAnimation { target: page.item; property: "y"; from: 8; to: 0; duration: 240; easing.type: Easing.OutCubic }
        }
    }
    Component { id: homeC; Home {} }
    Component { id: mediaC; MediaPage {} }
    Component { id: perfC; Performance {} }
    Component { id: ccC; ControlCenter {} }
}
