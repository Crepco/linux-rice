import QtQuick
import QtQuick.Layouts
import Quickshell
import "../" as Theme

// Left-side Arch button — opens the app launcher. Right-click: control center.
Rectangle {
    id: root
    Layout.preferredHeight: 26
    implicitWidth: 32
    radius: 6
    color: ma.containsMouse || Theme.Controls.open === "launcher"
         ? Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.18) : "transparent"

    Text {
        anchors.centerIn: parent
        text: ""  // Arch Linux logo (Nerd Font)
        color: Theme.Shizuku.peach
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
