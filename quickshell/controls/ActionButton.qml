import QtQuick
import "../" as Theme

// Rounded text button. `primary` = filled accent, `danger` = rose tint.
Rectangle {
    id: root
    property string text: ""
    property bool primary: false
    property bool danger: false
    property bool enabled: true
    signal tapped()

    readonly property color tint: danger ? Theme.Yoake.rose : Theme.Yoake.peach

    implicitHeight: 36
    implicitWidth: label.implicitWidth + 28
    radius: Theme.Yoake.radiusSm + 2
    opacity: enabled ? 1 : 0.45
    color: primary ? (ma.containsMouse ? Qt.lighter(tint, 1.08) : tint)
         : danger ? Theme.Yoake.alpha(tint, ma.containsMouse ? 0.26 : 0.14)
         : ma.containsMouse ? Theme.Yoake.surface : Theme.Yoake.surfaceAlt
    border.width: primary ? 0 : 1
    border.color: Theme.Yoake.alpha(Theme.Yoake.border, 0.6)
    Behavior on color { ColorAnimation { duration: 130 } }
    scale: ma.pressed ? 0.97 : 1
    Behavior on scale { NumberAnimation { duration: 110 } }

    Text {
        id: label
        anchors.centerIn: parent
        text: root.text
        color: root.primary ? Theme.Yoake.bg : root.danger ? Theme.Yoake.rose : Theme.Yoake.fgDim
        font.family: Theme.Fonts.family
        font.pixelSize: Theme.Fonts.sizeSm
        font.weight: Font.DemiBold
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: if (root.enabled) root.tapped()
    }
}
