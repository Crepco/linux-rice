import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import "../" as Theme

// Control center — quick tiles + sliders, with Wi-Fi / Bluetooth sub pages
// that slide in. Page comes from Theme.Controls.page.
Item {
    id: root
    implicitHeight: pager.item ? pager.item.implicitHeight : 0
    Behavior on implicitHeight { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

    property string shownPage: Theme.Controls.page
    property int dir: 1

    Connections {
        target: Theme.Controls
        function onPageChanged() {
            root.dir = Theme.Controls.page === "main" ? -1 : 1
            root.shownPage = Theme.Controls.page
        }
    }

    Loader {
        id: pager
        width: parent.width
        sourceComponent: root.shownPage === "wifi" ? wifiC
                       : root.shownPage === "bluetooth" ? btC : mainC
        onLoaded: { item.width = Qt.binding(() => pager.width); enter.restart() }

        ParallelAnimation {
            id: enter
            NumberAnimation { target: pager; property: "x"; from: 28 * root.dir; to: 0; duration: 260; easing.type: Easing.OutCubic }
            NumberAnimation { target: pager; property: "opacity"; from: 0; to: 1; duration: 200 }
        }
    }

    Component { id: wifiC; WifiPage {} }
    Component { id: btC;   BluetoothPage {} }

    Component {
        id: mainC
        ColumnLayout {
            id: main
            spacing: 14

            // ── state ──
            readonly property var sink: Pipewire.defaultAudioSink
            readonly property real vol: (sink?.audio?.volume ?? 0) * 100
            readonly property bool muted: sink?.audio?.muted ?? false
            PwObjectTracker { objects: main.sink ? [main.sink] : [] }

            readonly property var bt: Bluetooth.defaultAdapter
            readonly property var btConnected: (bt?.devices?.values ?? []).filter(d => d.connected)

            readonly property var bat: UPower.displayDevice
            readonly property bool hasBat: bat?.isLaptopBattery ?? false
            readonly property real batPct: (bat?.percentage ?? 0) * 100
            readonly property bool charging: bat?.state === UPowerDeviceState.Charging
                                          || bat?.state === UPowerDeviceState.FullyCharged

            property string uptime: ""
            FileView {
                id: upFile
                path: "/proc/uptime"
                onLoaded: {
                    const s = parseFloat(text().split(" ")[0])
                    const h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60)
                    main.uptime = "up " + (h > 0 ? h + "h " : "") + m + "m"
                }
            }
            Timer { interval: 60000; running: true; repeat: true; onTriggered: upFile.reload() }

            Process {
                running: true
                command: ["pgrep", "-x", "hyprsunset"]
                onExited: code => Theme.Controls.nightLight = code === 0
            }

            // ── Header ──
            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Rectangle {
                    Layout.preferredWidth: 44; Layout.preferredHeight: 44
                    radius: 22
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: Theme.Yoake.peach }
                        GradientStop { position: 1; color: Theme.Yoake.cream }
                    }
                    Text {
                        anchors.centerIn: parent
                        text: "\uF303"
                        color: Theme.Yoake.bg
                        font.family: Theme.Fonts.family
                        font.pixelSize: 20
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Text {
                        text: Quickshell.env("USER") || "user"
                        color: Theme.Yoake.fg
                        font.family: Theme.Fonts.family
                        font.pixelSize: Theme.Fonts.sizeLg
                        font.weight: Font.Bold
                    }
                    RowLayout {
                        spacing: 8
                        Text {
                            text: main.uptime
                            color: Theme.Yoake.muted
                            font.family: Theme.Fonts.family
                            font.pixelSize: Theme.Fonts.sizeSm - 1
                        }
                        Text {
                            visible: main.hasBat
                            text: (main.charging ? "󰂄 " : "󰁹 ") + Math.round(main.batPct) + "%"
                            color: main.charging ? Theme.Yoake.sage
                                 : main.batPct <= 15 ? Theme.Yoake.rose : Theme.Yoake.fgDim
                            font.family: Theme.Fonts.family
                            font.pixelSize: Theme.Fonts.sizeSm - 1
                        }
                    }
                }
                IconButton {
                    icon: "󰹑"
                    onTapped: {
                        Theme.Controls.close()
                        Quickshell.execDetached(["bash", "-c", "sleep 0.4; mkdir -p ~/Pictures/Screenshots; grim - | tee ~/Pictures/Screenshots/$(date +%Y%m%d_%H%M%S).png | wl-copy"])
                    }
                }
                IconButton {
                    icon: "󰌾"
                    onTapped: { Theme.Controls.close(); Quickshell.execDetached(["qs", "ipc", "call", "lock", "activate"]) }
                }
                IconButton {
                    icon: "󰐥"
                    accent: Theme.Yoake.rose
                    filled: true
                    onTapped: Theme.Controls.show("power")
                }
            }

            // ── Quick tiles ──
            GridLayout {
                Layout.fillWidth: true
                columns: 2
                rowSpacing: 8
                columnSpacing: 8

                QuickTile {
                    Layout.fillWidth: true
                    icon: !Theme.Net.radioOn ? "󰤮" : Theme.Net.netState === "wifi" ? Theme.Net.signalIcon(Theme.Net.signal)
                        : Theme.Net.netState === "ethernet" ? "󰈀" : "󰤯"
                    title: "Wi-Fi"
                    subtitle: !Theme.Net.radioOn ? "Off"
                            : Theme.Net.netState === "wifi" ? Theme.Net.ssid
                            : Theme.Net.netState === "ethernet" ? "Wired" : "Not connected"
                    active: Theme.Net.radioOn
                    hasPage: true
                    onToggled: Theme.Net.setRadio(!Theme.Net.radioOn)
                    onOpened: Theme.Controls.go("wifi")
                }
                QuickTile {
                    Layout.fillWidth: true
                    icon: !(main.bt?.enabled) ? "󰂲" : main.btConnected.length > 0 ? "󰂱" : "󰂯"
                    title: "Bluetooth"
                    subtitle: !main.bt ? "Unavailable"
                            : !main.bt.enabled ? "Off"
                            : main.btConnected.length === 1 ? main.btConnected[0].name
                            : main.btConnected.length > 1 ? main.btConnected.length + " devices"
                            : "On"
                    active: main.bt?.enabled ?? false
                    accent: Theme.Yoake.slateBlue
                    hasPage: true
                    onToggled: if (main.bt) main.bt.enabled = !main.bt.enabled
                    onOpened: Theme.Controls.go("bluetooth")
                }
                QuickTile {
                    Layout.fillWidth: true
                    icon: Theme.Controls.dnd ? "󰂛" : "󰂚"
                    title: "Silent"
                    subtitle: Theme.Controls.dnd ? "Popups hidden" : "Off"
                    active: Theme.Controls.dnd
                    accent: Theme.Yoake.mauve
                    onToggled: Theme.Controls.dnd = !Theme.Controls.dnd
                }
                QuickTile {
                    Layout.fillWidth: true
                    icon: "󰖔"
                    title: "Night Light"
                    subtitle: Theme.Controls.nightLight ? "4500K" : "Off"
                    active: Theme.Controls.nightLight
                    accent: Theme.Yoake.cream
                    onToggled: {
                        const on = !Theme.Controls.nightLight
                        Quickshell.execDetached(on ? ["hyprsunset", "-t", "4500"] : ["pkill", "-x", "hyprsunset"])
                        Theme.Controls.nightLight = on
                    }
                }
            }

            // ── Sliders ──
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8
                BigSlider {
                    Layout.fillWidth: true
                    icon: main.muted || main.vol === 0 ? "󰝟" : main.vol < 35 ? "󰕿" : main.vol < 70 ? "󰖀" : "󰕾"
                    label: main.muted ? "Muted" : Math.round(main.vol) + "%"
                    dimmed: main.muted
                    accent: Theme.Yoake.peach
                    value: main.vol
                    onMoved: v => { if (main.sink) { main.sink.audio.volume = v / 100; if (main.muted && v > 0) main.sink.audio.muted = false } }
                    onIconClicked: if (main.sink) main.sink.audio.muted = !main.muted
                }
                BigSlider {
                    Layout.fillWidth: true
                    icon: Theme.Brightness.percent < 35 ? "󰃞" : Theme.Brightness.percent < 70 ? "󰃟" : "󰃠"
                    label: Theme.Brightness.percent + "%"
                    from: 1
                    accent: Theme.Yoake.cream
                    value: Theme.Brightness.percent
                    onMoved: v => Theme.Brightness.setPercent(v)
                }
            }

            // ── Now playing (only when something is playing) ──
            Rectangle {
                Layout.fillWidth: true
                visible: media.player !== null
                implicitHeight: media.implicitHeight + 24
                radius: Theme.Yoake.radiusLg
                color: Theme.Yoake.surfaceAlt
                border.width: 1
                border.color: Theme.Yoake.alpha(Theme.Yoake.border, 0.6)
                MediaCard {
                    id: media
                    anchors.left: parent.left; anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins: 12
                }
            }

            // ── Footer ──
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                ActionButton {
                    Layout.fillWidth: true
                    text: "󰍹  Displays"
                    onTapped: Theme.Controls.show("monitors")
                }
                ActionButton {
                    Layout.fillWidth: true
                    text: "󰒓  Dotfiles"
                    onTapped: { Theme.Controls.close(); Quickshell.execDetached(["code", Quickshell.env("HOME") + "/.config"]) }
                }
            }
        }
    }
}
