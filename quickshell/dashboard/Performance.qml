import QtQuick
import QtQuick.Layouts
import Quickshell
import "../" as Theme

// Performance tab: big gauges + cpu history graph + network / load / temp.
ColumnLayout {
    id: root
    spacing: 12

    RowLayout {
        Layout.fillWidth: true
        spacing: 12
        BigGauge {
            glyph: "󰻠"; title: "CPU"
            value: Theme.SysStats.cpu / 100
            big: Math.round(Theme.SysStats.cpu) + "%"
            detail: Theme.SysStats.temp > 0 ? "󰔏 " + Math.round(Theme.SysStats.temp) + "°C" : ""
            accent: Theme.Shizuku.peach
        }
        BigGauge {
            glyph: "󰍛"; title: "Memory"
            value: Theme.SysStats.mem / 100
            big: Math.round(Theme.SysStats.mem) + "%"
            detail: Theme.SysStats.memUsed.toFixed(1) + " / " + Theme.SysStats.memTotal.toFixed(1) + " GiB"
            accent: Theme.Shizuku.cream
        }
        BigGauge {
            glyph: "󰋊"; title: "Disk"
            value: Theme.SysStats.disk / 100
            big: Math.round(Theme.SysStats.disk) + "%"
            detail: Math.round(Theme.SysStats.diskUsed) + " / " + Math.round(Theme.SysStats.diskTotal) + " GiB"
            accent: Theme.Shizuku.slateBlue
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 12

        // cpu history
        Card {
            Layout.fillWidth: true
            implicitHeight: 150
            Text {
                x: 14; y: 10
                text: "CPU · last 2 min"
                color: Theme.Shizuku.muted
                font.family: Theme.Fonts.family
                font.pixelSize: Theme.Fonts.sizeSm - 1
            }
            Canvas {
                id: graph
                anchors.fill: parent
                anchors.margins: 14
                anchors.topMargin: 32
                readonly property var data: Theme.SysStats.cpuHistory
                onDataChanged: requestPaint()
                onPaint: {
                    const ctx = getContext("2d")
                    ctx.reset()
                    const w = width, h = height, n = 60
                    // grid
                    ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.06)
                    ctx.lineWidth = 1
                    for (let g = 1; g < 4; g++) { ctx.beginPath(); ctx.moveTo(0, h * g / 4); ctx.lineTo(w, h * g / 4); ctx.stroke() }
                    if (data.length < 2) return
                    const step = w / (n - 1), off = n - data.length
                    const pt = i => [(i + off) * step, h - (data[i] / 100) * h]
                    ctx.beginPath()
                    for (let i = 0; i < data.length; i++) { const [x, y] = pt(i); i ? ctx.lineTo(x, y) : ctx.moveTo(x, y) }
                    ctx.strokeStyle = Theme.Shizuku.peach
                    ctx.lineWidth = 2
                    ctx.lineJoin = "round"
                    ctx.stroke()
                    ctx.lineTo(pt(data.length - 1)[0], h); ctx.lineTo(pt(0)[0], h); ctx.closePath()
                    const grad = ctx.createLinearGradient(0, 0, 0, h)
                    grad.addColorStop(0, Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.35))
                    grad.addColorStop(1, Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.0))
                    ctx.fillStyle = grad
                    ctx.fill()
                }
            }
        }

        // stats list
        Card {
            Layout.preferredWidth: 230
            implicitHeight: 150
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 6
                Stat { glyph: "󰇚"; name: "Down"; value: Theme.SysStats.fmtRate(Theme.SysStats.rx); tint: Theme.Shizuku.sage }
                Stat { glyph: "󰕒"; name: "Up"; value: Theme.SysStats.fmtRate(Theme.SysStats.tx); tint: Theme.Shizuku.peach }
                Stat { glyph: "󰓅"; name: "Load"; value: Theme.SysStats.load; tint: Theme.Shizuku.cream }
                Stat { glyph: "󰔟"; name: "Uptime"; value: Theme.SysStats.uptime; tint: Theme.Shizuku.slateBlue }
            }
        }
    }

    component BigGauge: Card {
        id: bg
        property string glyph: ""
        property string title: ""
        property real value: 0
        property string big: ""
        property string detail: ""
        property color accent: Theme.Shizuku.peach
        Layout.fillWidth: true
        implicitHeight: 150
        RowLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 14
            Ring {
                implicitWidth: 104; implicitHeight: 104
                thickness: 9
                startAngle: 135; sweep: 270
                value: bg.value
                accent: bg.accent
                Column {
                    anchors.centerIn: parent
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: bg.glyph; color: bg.accent; font.family: Theme.Fonts.family; font.pixelSize: 20 }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: bg.big; color: Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: 18; font.weight: Font.Bold }
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4
                Text { text: bg.title; color: Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd; font.weight: Font.DemiBold }
                Text { Layout.fillWidth: true; text: bg.detail; visible: text !== ""; color: Theme.Shizuku.muted; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm - 1; wrapMode: Text.WordWrap }
            }
        }
    }

    component Stat: RowLayout {
        property string glyph: ""
        property string name: ""
        property string value: ""
        property color tint: Theme.Shizuku.fg
        Layout.fillWidth: true
        spacing: 8
        Text { text: parent.glyph; color: parent.tint; font.family: Theme.Fonts.family; font.pixelSize: 15 }
        Text { text: parent.name; color: Theme.Shizuku.muted; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm }
        Item { Layout.fillWidth: true }
        Text { text: parent.value; color: Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm; font.weight: Font.DemiBold }
    }
}
