import QtQuick
import "../" as Theme

// Chunky pill slider with the icon living inside the fill (macOS/GNOME style).
// Click the icon to trigger iconClicked (e.g. mute). Drag anywhere else to set.
Item {
    id: root
    property real value: 0          // 0..100
    property real from: 0
    property string icon: ""
    property string label: ""
    property bool dimmed: false
    property color accent: Theme.Shizuku.peach
    signal moved(real v)
    signal iconClicked()

    implicitHeight: 44

    property real _val: value
    onValueChanged: if (!ma.pressed) _val = value
    readonly property real frac: Math.min(1, Math.max(0, (_val - from) / (100 - from)))

    function setFromX(px) {
        const f = Math.min(1, Math.max(0, px / width))
        _val = from + f * (100 - from)
        root.moved(_val)
    }

    Rectangle {
        id: track
        anchors.fill: parent
        radius: 10
        color: Theme.Shizuku.surfaceAlt
        border.width: 1
        border.color: Theme.Shizuku.alpha(Theme.Shizuku.border, 0.6)
        clip: true

        Rectangle {
            id: fill
            height: parent.height
            width: Math.max(parent.height, parent.width * root.frac)
            radius: 10
            color: root.dimmed ? Theme.Shizuku.borderMid : root.accent
            Behavior on width { enabled: !ma.pressed; NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 160 } }

            // knob notch
            Rectangle {
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                width: 4; height: parent.height * 0.42; radius: 2
                color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.45)
                visible: fill.width > parent.height + 8 && root.frac < 0.8
            }
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        anchors.leftMargin: iconArea.width
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => root.setFromX(mouse.x + iconArea.width)
        onPositionChanged: mouse => { if (pressed) root.setFromX(mouse.x + iconArea.width) }
        onWheel: wheel => root.moved(Math.min(100, Math.max(root.from, root.value + (wheel.angleDelta.y > 0 ? 5 : -5))))
    }

    Item {
        id: iconArea
        width: height; height: parent.height
        Text {
            anchors.centerIn: parent
            text: root.icon
            color: Theme.Shizuku.bg
            font.family: Theme.Fonts.family
            font.pixelSize: 17
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.iconClicked()
        }
    }

    // value label — light copy on the track, dark copy clipped inside the fill
    Text {
        id: lbl
        x: root.width - 16 - implicitWidth
        anchors.verticalCenter: parent.verticalCenter
        text: root.label
        color: Theme.Shizuku.fgDim
        font.family: Theme.Fonts.family
        font.pixelSize: Theme.Fonts.sizeSm
        font.weight: Font.DemiBold
    }
    Item {
        width: fill.width; height: parent.height
        clip: true
        Text {
            x: lbl.x; y: lbl.y
            text: root.label
            color: Theme.Shizuku.bg
            font: lbl.font
        }
    }
}
