import QtQuick
import "../" as Theme

// Tall pill slider that fills from the bottom. Icon sits at the foot (click it
// for iconClicked, e.g. mute), value on top. Drag or scroll to set.
Item {
    id: root
    property real value: 0          // 0..100
    property real from: 0
    property string icon: ""
    property bool dimmed: false
    property color accent: Theme.Shizuku.peach
    signal moved(real v)
    signal iconClicked()

    implicitWidth: 44

    property real _val: value
    onValueChanged: if (!ma.pressed) _val = value
    readonly property real frac: Math.min(1, Math.max(0, (_val - from) / (100 - from)))

    function setFromY(py) {
        const f = Math.min(1, Math.max(0, 1 - py / height))
        _val = from + f * (100 - from)
        root.moved(_val)
    }

    Rectangle {
        anchors.fill: parent
        radius: 14
        color: Theme.Shizuku.surfaceAlt
        border.width: 1
        border.color: Theme.Shizuku.alpha(Theme.Shizuku.border, 0.6)
        clip: true

        Rectangle {
            id: fill
            anchors.bottom: parent.bottom
            width: parent.width
            height: Math.max(parent.width, parent.height * root.frac)
            radius: 14
            color: root.dimmed ? Theme.Shizuku.borderMid : root.accent
            Behavior on height { enabled: !ma.pressed; NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 160 } }

            // knob notch
            Rectangle {
                anchors.top: parent.top
                anchors.topMargin: 8
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width * 0.42; height: 4; radius: 2
                color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.45)
                visible: fill.height > root.width + 14 && root.frac < 0.88
            }
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        anchors.bottomMargin: iconArea.height
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => root.setFromY(mouse.y)
        onPositionChanged: mouse => { if (pressed) root.setFromY(mouse.y) }
        onWheel: wheel => root.moved(Math.min(100, Math.max(root.from, root.value + (wheel.angleDelta.y > 0 ? 5 : -5))))
    }

    // value on top (dark when the fill reaches it)
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 12
        text: Math.round(root._val)
        color: root.frac > 0.9 ? Theme.Shizuku.bg : Theme.Shizuku.fgDim
        font.family: Theme.Fonts.family
        font.pixelSize: Theme.Fonts.sizeSm
        font.weight: Font.DemiBold
    }

    Item {
        id: iconArea
        anchors.bottom: parent.bottom
        width: parent.width; height: width
        Text {
            anchors.centerIn: parent
            text: root.icon
            color: Theme.Shizuku.bg
            font.family: Theme.Fonts.family
            font.pixelSize: 18
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.iconClicked()
            onWheel: wheel => root.moved(Math.min(100, Math.max(root.from, root.value + (wheel.angleDelta.y > 0 ? 5 : -5))))
        }
    }
}
