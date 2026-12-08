import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import "../" as Theme
import "../dashboard"

// Control center — settings only: quick tiles, with Wi-Fi / Bluetooth / Displays sub pages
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
                       : root.shownPage === "bluetooth" ? btC
                       : root.shownPage === "monitors" ? monC : mainC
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
        id: monC
        MonitorsPanel { showBack: true }
    }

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
                        GradientStop { position: 0; color: Theme.Shizuku.peach }
                        GradientStop { position: 1; color: Theme.Shizuku.cream }
                    }
                    Text {
                        anchors.centerIn: parent
                        text: "\uF303"
                        color: Theme.Shizuku.bg
                        font.family: Theme.Fonts.family
                        font.pixelSize: 20
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Text {
                        text: Quickshell.env("USER") || "user"
                        color: Theme.Shizuku.fg
                        font.family: Theme.Fonts.family
                        font.pixelSize: Theme.Fonts.sizeLg
                        font.weight: Font.Bold
                    }
                    RowLayout {
                        spacing: 8
                        Text {
                            text: main.uptime
                            color: Theme.Shizuku.muted
                            font.family: Theme.Fonts.family
                            font.pixelSize: Theme.Fonts.sizeSm - 1
                        }
                        Text {
                            visible: main.hasBat
                            text: (main.charging ? "󰂄 " : "󰁹 ") + Math.round(main.batPct) + "%"
                            color: main.charging ? Theme.Shizuku.sage
                                 : main.batPct <= 15 ? Theme.Shizuku.rose : Theme.Shizuku.fgDim
                            font.family: Theme.Fonts.family
                            font.pixelSize: Theme.Fonts.sizeSm - 1
                        }
                    }
                }
                Item { Layout.fillWidth: true }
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
                    accent: Theme.Shizuku.rose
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
                    accent: Theme.Shizuku.slateBlue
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
                    accent: Theme.Shizuku.mauve
                    onToggled: Theme.Controls.dnd = !Theme.Controls.dnd
                }
                QuickTile {
                    Layout.fillWidth: true
                    icon: "󰖔"
                    title: "Night Light"
                    subtitle: Theme.Controls.nightLight ? "4500K" : "Off"
                    active: Theme.Controls.nightLight
                    accent: Theme.Shizuku.cream
                    onToggled: {
                        const on = !Theme.Controls.nightLight
                        Quickshell.execDetached(on ? ["hyprsunset", "-t", "4500"] : ["pkill", "-x", "hyprsunset"])
                        Theme.Controls.nightLight = on
                    }
                }
                QuickTile {
                    Layout.fillWidth: true
                    icon: Theme.Shizuku.light ? "\u{F05A8}" : "\u{F0594}"
                    title: Theme.Shizuku.light ? "Light mode" : "Dark mode"
                    subtitle: "From wallpaper"
                    active: true
                    accent: Theme.Shizuku.light ? Theme.Shizuku.mauve : Theme.Shizuku.slateBlue
                    onToggled: Theme.Shizuku.setMode("toggle")
                }
                QuickTile {
                    Layout.fillWidth: true
                    icon: "\u{F020A}"
                    title: "Pick colour"
                    subtitle: "Copies the hex"
                    accent: Theme.Shizuku.peach
                    onToggled: {
                        Theme.Controls.close()
                        Quickshell.execDetached(["bash", "-c", "sleep 0.4; c=$(hyprpicker -a) && [ -n \"$c\" ] && notify-send 'Colour copied' \"$c\""])
                    }
                }
            }

            // ── Footer ──
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                ActionButton {
                    Layout.fillWidth: true
                    text: "󰍹  Displays"
                    onTapped: Theme.Controls.go("monitors")
                }
                ActionButton {
                    Layout.fillWidth: true
                    text: "\u{F0493}  Settings"
                    onTapped: { Theme.Controls.close(); Quickshell.execDetached(["qs", "ipc", "call", "settings", "open", "wallpapers"]) }
                }
                ActionButton {
                    Layout.fillWidth: true
                    text: "\u{F024B}  Dotfiles"
                    onTapped: { Theme.Controls.close(); Quickshell.execDetached(["code", Quickshell.env("HOME") + "/.config"]) }
                }
            }
        }
    }
}
