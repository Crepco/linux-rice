import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import "../" as Theme

// Status cluster (wifi · bluetooth · battery). One hover pill — click opens
// the Controls tab of the middle island; scroll changes volume.
Rectangle {
    id: root
    Layout.preferredHeight: 26
    implicitWidth: row.implicitWidth + 20
    radius: 6
    color: ma.containsMouse || (Theme.Controls.open === "clock" && Theme.Controls.dashTab === 3)
         ? Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.16) : Theme.Shizuku.alpha(Theme.Shizuku.surface, 0.55)
    Behavior on color { ColorAnimation { duration: 150 } }

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real vol: (sink?.audio?.volume ?? 0) * 100
    readonly property bool muted: sink?.audio?.muted ?? false
    PwObjectTracker { objects: root.sink ? [root.sink] : [] }

    readonly property var bt: Bluetooth.defaultAdapter
    readonly property bool btOn: bt?.enabled ?? false
    readonly property bool btConn: (bt?.devices?.values ?? []).some(d => d.connected)

    readonly property var bat: UPower.displayDevice
    readonly property bool hasBat: bat?.isLaptopBattery ?? false
    readonly property real pct: (bat?.percentage ?? 0) * 100
    readonly property bool charging: bat?.state === UPowerDeviceState.Charging
                                  || bat?.state === UPowerDeviceState.FullyCharged

    function batIcon() {
        if (charging) return "󰂄"
        const i = ["󰂎","󰁺","󰁻","󰁼","󰁽","󰁾","󰁿","󰂀","󰂁","󰂂","󰁹"]
        return i[Math.min(10, Math.floor(pct / 10))]
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 10

        Glyph {
            text: !Theme.Net.radioOn ? "󰤮"
                : Theme.Net.netState === "wifi" ? Theme.Net.signalIcon(Theme.Net.signal)
                : Theme.Net.netState === "ethernet" ? "󰈀" : "󰤯"
            color: Theme.Net.netState === "disconnected" ? Theme.Shizuku.muted : Theme.Shizuku.fg
        }
        Glyph {
            text: !root.btOn ? "󰂲" : root.btConn ? "󰂱" : "󰂯"
            color: root.btConn ? Theme.Shizuku.slateBlue : root.btOn ? Theme.Shizuku.fg : Theme.Shizuku.muted
        }
        RowLayout {
            visible: root.hasBat
            spacing: 4
            Glyph {
                text: root.batIcon()
                color: root.charging ? Theme.Shizuku.sage : root.pct <= 15 ? Theme.Shizuku.rose : Theme.Shizuku.fg
            }
            Text {
                text: Math.round(root.pct) + "%"
                color: Theme.Shizuku.fgDim
                font.family: Theme.Fonts.family
                font.pixelSize: Theme.Fonts.sizeSm
            }
        }
    }

    component Glyph: Text {
        font.family: Theme.Fonts.family
        font.pixelSize: Theme.Fonts.sizeMd + 1
        Behavior on color { ColorAnimation { duration: 200 } }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Theme.Controls.toggle("cc")
        onWheel: wheel => {
            if (!root.sink) return
            const v = Math.min(1, Math.max(0, root.sink.audio.volume + (wheel.angleDelta.y > 0 ? 0.05 : -0.05)))
            root.sink.audio.volume = v
        }
    }
}
