import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Widgets
import "../" as Theme

ClippingRectangle {
    id: wt
    property string glyph: ""
    property string label: ""
    property real value: 0
    property color accent: Theme.Shizuku.peach
    Layout.fillWidth: true
    Layout.fillHeight: true
    radius: 20
    color: Theme.Shizuku.alpha(accent, 0.12)

    property real shown: value
    Behavior on shown { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }
    property real phase: 0
    NumberAnimation on phase { from: 0; to: Math.PI * 2; duration: 2600; loops: Animation.Infinite }

    Canvas {
        id: wave
        anchors.fill: parent
        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            const w = width, h = height
            const level = h * (1 - Math.max(0.06, Math.min(1, wt.shown)))
            const amp = 4
            ctx.beginPath()
            ctx.moveTo(0, h)
            for (let x = 0; x <= w; x += 3)
                ctx.lineTo(x, level + Math.sin(x / w * Math.PI * 2 + wt.phase) * amp)
            ctx.lineTo(w, h)
            ctx.closePath()
            ctx.fillStyle = Qt.rgba(wt.accent.r, wt.accent.g, wt.accent.b, 0.55)
            ctx.fill()
        }
    }
    onPhaseChanged: wave.requestPaint()

    Text {
        anchors.top: parent.top; anchors.right: parent.right
        anchors.margins: 8
        visible: wt.label !== ""
        text: wt.label
        color: Theme.Shizuku.fgDim
        font.family: Theme.Fonts.family
        font.pixelSize: Theme.Fonts.sizeSm - 1
    }
    Column {
        anchors.centerIn: parent
        spacing: 2
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: wt.glyph; color: Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: 24 }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(wt.value * 100) + "%"; color: Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: 22; font.weight: Font.DemiBold; style: Text.Raised; styleColor: "#40000000" }
    }
}
