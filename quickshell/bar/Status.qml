import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import "../" as Theme

// Status cluster (wifi · bluetooth · volume · battery). One hover pill —
// click opens the control center; scroll changes volume.
Rectangle {
    id: root
    Layout.preferredHeight: 26
    implicitWidth: row.implicitWidth + 20
    radius: 13
    color: ma.containsMouse || Theme.Controls.open === "cc"
         ? Theme.Yoake.alpha(Theme.Yoake.peach, 0.16) : Theme.Yoake.alpha(Theme.Yoake.surface, 0.55)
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
            color: Theme.Net.netState === "disconnected" ? Theme.Yoake.muted : Theme.Yoake.fg
        }
        Glyph {
            text: !root.btOn ? "󰂲" : root.btConn ? "󰂱" : "󰂯"
            color: root.btConn ? Theme.Yoake.slateBlue : root.btOn ? Theme.Yoake.fg : Theme.Yoake.muted
        }
        Glyph {
            text: root.muted || root.vol === 0 ? "󰝟" : root.vol < 35 ? "󰕿" : root.vol < 70 ? "󰖀" : "󰕾"
            color: root.muted ? Theme.Yoake.muted : Theme.Yoake.fg
        }
        RowLayout {
            visible: root.hasBat
            spacing: 4
            Glyph {
                text: root.batIcon()
                color: root.charging ? Theme.Yoake.sage : root.pct <= 15 ? Theme.Yoake.rose : Theme.Yoake.fg
            }
            Text {
                text: Math.round(root.pct) + "%"
                color: Theme.Yoake.fgDim
                font.family: Theme.Fonts.family
                font.pixelSize: Theme.Fonts.sizeSm
            }
        }
        Glyph {
            visible: Theme.Controls.dnd
            text: "󰂛"
            color: Theme.Yoake.mauve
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
