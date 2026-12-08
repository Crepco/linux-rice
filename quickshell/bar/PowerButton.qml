import QtQuick
import QtQuick.Layouts
import "../" as Theme

// Right-side power button — opens the power menu (lock/logout/suspend/reboot/shutdown).
Rectangle {
    id: root
    Layout.preferredHeight: 26
    implicitWidth: 26
    radius: 6
    color: ma.containsMouse || Theme.Controls.open === "power"
         ? Theme.Shizuku.alpha(Theme.Shizuku.rose, 0.22) : "transparent"

    Text {
        anchors.centerIn: parent
        text: ""  // power
        color: Theme.Shizuku.rose
        font.family: Theme.Fonts.family
        font.pixelSize: Theme.Fonts.sizeMd
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Theme.Controls.toggle("power")
    }
}
