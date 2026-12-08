import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import "../" as Theme

Page {
    id: page
    title: "Battery"
    subtitle: "Charge, health and battery saver."
    readonly property var p: Theme.Prefs

    readonly property var bat: UPower.devices.values.find(d => d.isLaptopBattery) ?? UPower.displayDevice
    readonly property real pct: Math.round((bat?.percentage ?? 0) * 100)
    readonly property bool charging: bat?.state === UPowerDeviceState.Charging
    readonly property bool full: bat?.state === UPowerDeviceState.FullyCharged

    function span(s) { const h = Math.floor(s / 3600), m = Math.round(s % 3600 / 60); return (h ? h + " h " : "") + m + " min" }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 92
        radius: 14
        color: Theme.Shizuku.alpha(Theme.Shizuku.surfaceAlt, 0.8)
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 10
            RowLayout {
                Text { text: page.pct + "%"; color: Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: 28; font.weight: Font.Bold }
                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignRight
                    text: page.full ? "Fully charged"
                        : page.charging ? "Charging" + (page.bat.timeToFull > 0 ? ", full in " + page.span(page.bat.timeToFull) : "")
                        : UPower.onBattery ? "On battery" + (page.bat.timeToEmpty > 0 ? ", " + page.span(page.bat.timeToEmpty) + " left" : "")
                        : "Plugged in"
                    color: Theme.Shizuku.muted; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd
                }
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 10; radius: 5
                color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.1)
                Rectangle { width: parent.width * page.pct / 100; height: 10; radius: 5; color: page.pct <= 15 ? Theme.Shizuku.rose : page.charging || page.full ? Theme.Shizuku.sage : Theme.Shizuku.peach }
            }
        }
    }
    Card {
        visible: page.bat?.healthSupported ?? false
        icon: "\u{F05F6}"; title: "Battery health"; hint: "Capacity left compared with when it was new"
        Text { text: Math.round(page.bat?.healthPercentage ?? 0) + "%"; color: Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd }
    }
    Card {
        visible: Math.abs(page.bat?.changeRate ?? 0) > 0.1
        icon: "\u{F0241}"; title: page.charging ? "Charging at" : "Using"
        Text { text: Math.abs(page.bat?.changeRate ?? 0).toFixed(1) + " W"; color: Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd }
    }

    Section { text: "SAVER" }
    Card {
        icon: "\u{F032A}"; title: "Battery saver"; hint: "60 Hz, still wallpaper, no blur or animations"
        Toggle { on: page.p.saver; onFlipped: v => page.p.setSaver(v) }
    }
    Card {
        icon: "\u{F06A6}"; title: "Turn on by itself when unplugged"
        Toggle { on: page.p.saverAuto; onFlipped: v => page.p.set("", "saverAuto", v, false) }
    }
}
