import QtQuick
import "../" as Theme

// iOS-ish toggle switch.
Rectangle {
    id: root
    property bool checked: false
    property color accent: Theme.Shizuku.peach
    signal toggled()

    implicitWidth: 44; implicitHeight: 24
    radius: height / 2
    color: checked ? accent : Theme.Shizuku.surface
    border.width: 1
    border.color: checked ? accent : Theme.Shizuku.border
    Behavior on color { ColorAnimation { duration: 160 } }

    Rectangle {
        width: 18; height: 18; radius: 9
        anchors.verticalCenter: parent.verticalCenter
        x: root.checked ? parent.width - width - 3 : 3
        color: root.checked ? Theme.Shizuku.bg : Theme.Shizuku.fgDim
        Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}
