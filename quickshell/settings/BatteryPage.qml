import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import "../" as Theme

Page {
    id: page
    title: "Battery"
    subtitle: "Charge, the last day of it, health and battery saver."
    readonly property var p: Theme.Prefs

    readonly property var bat: UPower.devices.values.find(d => d.isLaptopBattery) ?? UPower.displayDevice
    readonly property real pct: Math.round((bat?.percentage ?? 0) * 100)
    readonly property bool charging: bat?.state === UPowerDeviceState.Charging
    readonly property bool full: bat?.state === UPowerDeviceState.FullyCharged
    readonly property color tone: pct <= 15 && !charging ? Theme.Shizuku.rose : charging || full ? Theme.Shizuku.sage : Theme.Shizuku.peach

    function span(s) { const h = Math.floor(s / 3600), m = Math.round(s % 3600 / 60); return (h ? h + " h " : "") + m + " min" }

    // ── charge, big: number on the left, slanted segments filling up ──
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 128
        radius: 16
        color: Theme.Shizuku.alpha(Theme.Shizuku.surface, 0.42)
        border.width: 1
        border.color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.05)

        RowLayout {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 26

            Row {
                Layout.alignment: Qt.AlignVCenter
                Text { text: page.pct; color: Theme.Shizuku.fg; font.family: Theme.Fonts.mono; font.pixelSize: 60; font.weight: Font.Bold }
                Text { text: "%"; color: page.tone; font.family: Theme.Fonts.mono; font.pixelSize: 24; font.weight: Font.Bold; anchors.baseline: parent.children[0].baseline }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 12
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: page.full ? "Fully charged" : page.charging ? "Charging" : UPower.onBattery ? "On battery" : "Plugged in"
                        color: page.tone
                        font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeLg; font.weight: Font.ExtraBold
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: page.charging && page.bat.timeToFull > 0 ? "full in " + page.span(page.bat.timeToFull)
                            : UPower.onBattery && page.bat.timeToEmpty > 0 ? page.span(page.bat.timeToEmpty) + " left" : ""
                        color: Theme.Shizuku.fgDim
                        font.family: Theme.Fonts.mono; font.pixelSize: Theme.Fonts.sizeSm
                    }
                }
                // 20 slanted cells, the picker's lean
                Row {
                    id: cells
                    Layout.fillWidth: true
                    spacing: 4
                    readonly property real cw: (width - 19 * spacing) / 20
                    Repeater {
                        model: 20
                        Rectangle {
                            required property int index
                            readonly property bool lit: (index + 1) * 5 <= page.pct + 2
                            width: cells.cw; height: 22
                            radius: 3
                            antialiasing: true
                            color: lit ? page.tone : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.08)
                            opacity: lit ? 0.55 + 0.45 * (index / 19) : 1
                            transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -0.32, 0, 0.32 * 11, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
                            Behavior on color { ColorAnimation { duration: 300 } }
                        }
                    }
                }
            }
        }
    }

    // ── the last 24 hours, from UPower's own log ──
    Section { text: "Recent charge" }
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 150
        radius: 16
        color: Theme.Shizuku.alpha(Theme.Shizuku.surface, 0.42)
        border.width: 1
        border.color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.05)

        property var pts: []       // [{t, v, c}] t: 0..1 across the span, v: 0..1 charge, c: charging
        property int spanH: 24
        Process {
            running: true
            // newest charge log for the laptop battery
            command: ["sh", "-c", "f=$(ls -t /var/lib/upower/history-charge-*.dat 2>/dev/null | grep -iv -e mx_ -e logitech -e generic | head -1); [ -n \"$f\" ] && cat \"$f\""]
            stdout: StdioCollector {
                onStreamFinished: {
                    const now = Date.now() / 1000
                    const raw = []
                    for (const line of text.split("\n")) {
                        const [t, v, s] = line.split("\t")
                        if (!t || +t < now - 86400 || s === "unknown") continue
                        raw.push({ t: +t, v: +v / 100, c: s !== "discharging" })
                    }
                    // span what UPower actually logged (2 h at least, a day at most)
                    const span = Math.min(86400, Math.max(7200, now - (raw[0]?.t ?? now)))
                    const out = raw.map(p => ({ t: (p.t - (now - span)) / span, v: p.v, c: p.c }))
                    out.push({ t: 1, v: page.pct / 100, c: page.charging || page.full })
                    graph.parent.spanH = Math.round(span / 3600)
                    graph.parent.pts = out
                    graph.requestPaint()
                }
            }
        }

        Canvas {
            id: graph
            anchors { fill: parent; leftMargin: 16; rightMargin: 16; topMargin: 16; bottomMargin: 30 }
            onWidthChanged: requestPaint()
            onPaint: {
                const g = getContext("2d"), w = width, h = height, pts = parent.pts
                g.reset()
                // quarter lines
                g.strokeStyle = Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.06)
                g.lineWidth = 1
                for (const q of [0.25, 0.5, 0.75]) { g.beginPath(); g.moveTo(0, h * q); g.lineTo(w, h * q); g.stroke() }
                if (pts.length < 2) return
                const X = p => p.t * w, Y = p => h - p.v * h
                // soft area under the line
                const grad = g.createLinearGradient(0, 0, 0, h)
                grad.addColorStop(0, Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.32))
                grad.addColorStop(1, Theme.Shizuku.alpha(Theme.Shizuku.peach, 0))
                g.beginPath(); g.moveTo(X(pts[0]), h)
                for (const p of pts) g.lineTo(X(p), Y(p))
                g.lineTo(X(pts[pts.length - 1]), h); g.closePath()
                g.fillStyle = grad; g.fill()
                // the line: sage while charging, peach while draining
                g.lineWidth = 2.5; g.lineJoin = "round"; g.lineCap = "round"
                for (let i = 1; i < pts.length; i++) {
                    g.beginPath(); g.moveTo(X(pts[i - 1]), Y(pts[i - 1])); g.lineTo(X(pts[i]), Y(pts[i]))
                    g.strokeStyle = pts[i].c ? Theme.Shizuku.sage : Theme.Shizuku.peach
                    g.stroke()
                }
                // now
                const last = pts[pts.length - 1]
                g.beginPath(); g.arc(X(last), Y(last), 4.5, 0, Math.PI * 2)
                g.fillStyle = Theme.Shizuku.fg; g.fill()
            }
        }
        Text {
            anchors { left: parent.left; bottom: parent.bottom; leftMargin: 16; bottomMargin: 9 }
            text: parent.spanH + " h ago"; color: Theme.Shizuku.muted; font.family: Theme.Fonts.mono; font.pixelSize: Theme.Fonts.sizeSm - 1
        }
        Row {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 9 }
            spacing: 14
            Repeater {
                model: [{ c: Theme.Shizuku.sage, t: "charging" }, { c: Theme.Shizuku.peach, t: "on battery" }]
                Row {
                    required property var modelData
                    spacing: 5
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 10; height: 3; radius: 1.5; color: modelData.c }
                    Text { text: modelData.t; color: Theme.Shizuku.muted; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm - 1 }
                }
            }
        }
        Text {
            anchors { right: parent.right; bottom: parent.bottom; rightMargin: 16; bottomMargin: 9 }
            text: "now"; color: Theme.Shizuku.muted; font.family: Theme.Fonts.mono; font.pixelSize: Theme.Fonts.sizeSm - 1
        }
    }

    Section { text: "Health" }
    Card {
        visible: page.bat?.healthSupported ?? false
        icon: "\u{F05F6}"; title: "Battery health"; hint: "Capacity left compared with when it was new"
        Text { text: Math.round(page.bat?.healthPercentage ?? 0) + "%"; color: Theme.Shizuku.fg; font.family: Theme.Fonts.mono; font.pixelSize: Theme.Fonts.sizeMd; font.weight: Font.Bold }
    }
    Card {
        visible: Math.abs(page.bat?.changeRate ?? 0) > 0.1
        icon: "\u{F0241}"; title: page.charging ? "Charging at" : "Using"
        Text { text: Math.abs(page.bat?.changeRate ?? 0).toFixed(1) + " W"; color: Theme.Shizuku.fg; font.family: Theme.Fonts.mono; font.pixelSize: Theme.Fonts.sizeMd; font.weight: Font.Bold }
    }

    Section { text: "Saver" }
    Card {
        icon: "\u{F032A}"; title: "Battery saver"; hint: "60 Hz, still wallpaper, no blur or animations"
        Toggle { on: page.p.saver; onFlipped: v => page.p.setSaver(v) }
    }
    Card {
        icon: "\u{F06A6}"; title: "Turn on by itself when unplugged"; hint: "Switches back off when you plug in"
        Toggle { on: page.p.saverAuto; onFlipped: v => page.p.set("", "saverAuto", v, false) }
    }
}
