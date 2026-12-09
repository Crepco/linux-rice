import QtQuick
import QtQuick.Layouts
import Quickshell
import "../" as Theme

// 12-hour clock pill — click opens the clock panel (media + calendar).
Rectangle {
    id: root
    height: 26
    implicitWidth: row.implicitWidth + 24
    radius: 6
    color: ma.containsMouse || Theme.Controls.open === "clock"
         ? Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.18) : "transparent"

    property string currentTime: ""
    property string meridiem: ""
    property string dateStr: ""

    function updateTime() {
        const now = new Date();
        let h = now.getHours();
        meridiem = h >= 12 ? "PM" : "AM";
        h = h % 12 || 12;
        currentTime = h + ":" + String(now.getMinutes()).padStart(2, '0');
        dateStr = Qt.formatDate(now, "ddd d MMM");
    }

    Component.onCompleted: updateTime()

    // login entrance: slot-machine digits until the centre island has landed
    readonly property bool spinning: Theme.Shizuku.entrance < 0.78
    property string spin: ""
    Timer {
        interval: 55; repeat: true
        running: root.spinning
        onTriggered: {
            const d = () => Math.floor(Math.random() * 10)
            root.spin = (1 + Math.floor(Math.random() * 12)) + ":" + Math.floor(Math.random() * 6) + d()
        }
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.updateTime()
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 3

        Text {
            text: root.dateStr
            color: Theme.Shizuku.fgDim
            font.family: Theme.Fonts.family
            font.pixelSize: Theme.Fonts.sizeSm
            Layout.rightMargin: 8
        }
        Text {
            text: root.spinning && root.spin ? root.spin : root.currentTime
            color: Theme.Shizuku.cream
            font.family: Theme.Fonts.mono
            font.pixelSize: Theme.Fonts.sizeMd
            font.weight: Font.DemiBold
        }
        Text {
            text: root.meridiem
            color: Theme.Shizuku.muted
            font.family: Theme.Fonts.family
            font.pixelSize: Theme.Fonts.sizeSm - 2
            Layout.alignment: Qt.AlignBottom
            Layout.bottomMargin: 2
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Theme.Controls.toggle("clock")
    }
}
