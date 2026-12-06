import QtQuick
import QtQuick.Layouts
import Quickshell
import "../" as Theme

// Left-side Arch button — opens the app launcher. Right-click: control center.
Rectangle {
    id: root
    Layout.preferredHeight: 26
    implicitWidth: 34
    radius: 13
    color: ma.containsMouse || Theme.Controls.open === "launcher"
         ? Theme.Yoake.alpha(Theme.Yoake.peach, 0.18) : "transparent"

    Text {
        anchors.centerIn: parent
        text: ""  // Arch Linux logo (Nerd Font)
        color: Theme.Yoake.peach
        font.family: Theme.Fonts.family
        font.pixelSize: Theme.Fonts.sizeLg
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => mouse.button === Qt.RightButton
            ? Theme.Controls.toggle("cc")
            : Theme.Controls.toggle("launcher")
    }
}
