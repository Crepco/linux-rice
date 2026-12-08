import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import "../" as Theme

// Bluetooth detail page — native BlueZ via Quickshell.Bluetooth (live, no polling).
//  • My devices: click to connect/disconnect, right-click to show "Forget"
//  • Available: click to pair → trust → connect
ColumnLayout {
    id: root
    property bool showBack: true
    spacing: 12

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool on: adapter?.enabled ?? false
    readonly property var all: adapter?.devices?.values ?? []

    // Some devices (e.g. Logitech MX) leave several stale pairings with rotating
    // addresses — collapse same-name entries, keeping the connected one.
    readonly property var myDevices: {
        const sorted = all.filter(d => d.paired || d.connected)
            .sort((a, b) => (b.connected - a.connected) || a.name.localeCompare(b.name))
        const seen = {}
        return sorted.filter(d => seen[d.name] ? false : (seen[d.name] = true))
    }
    readonly property var available: all.filter(d => !d.paired && !d.connected && d.deviceName && d.deviceName.length > 0)
        .sort((a, b) => a.name.localeCompare(b.name))

    property string expanded: ""     // address with the "Forget" row open
    property string pairingAddr: ""

    Component.onCompleted: if (on) adapter.discovering = true
    Component.onDestruction: if (adapter && adapter.discovering) adapter.discovering = false

    function glyph(d) {
        const i = d.icon || ""
        if (i.includes("headset") || i.includes("headphone")) return "󰋋"
        if (i.includes("audio") || i.includes("speaker"))     return "󰓃"
        if (i.includes("mouse"))    return "󰍽"
        if (i.includes("keyboard")) return "󰌌"
        if (i.includes("gaming"))   return "󰊴"
        if (i.includes("phone"))    return "󰏲"
        if (i.includes("computer")) return "󰟀"
        if (i.includes("video") || i.includes("display")) return "󰔂"
        if (i.includes("watch"))    return "󰖉"
        return "󰂯"
    }

    function status(d) {
        if (d.pairing || root.pairingAddr === d.address) return "Pairing…"
        if (d.state === BluetoothDeviceState.Connecting)    return "Connecting…"
        if (d.state === BluetoothDeviceState.Disconnecting) return "Disconnecting…"
        if (d.connected) return "Connected" + (d.batteryAvailable ? " · 󰁹 " + Math.round(d.battery * 100) + "%" : "")
        if (d.paired)    return "Paired"
        return ""
    }

    function clicked(d) {
        root.expanded = ""
        if (d.connected) d.disconnect()
        else if (d.paired) d.connect()
        else { root.pairingAddr = d.address; d.pair() }
    }

    // Finish pairing: trust + connect once BlueZ reports the bond.
    Item { visible: false; Repeater {
        model: root.available.concat(root.myDevices)
        delegate: Item {
            required property var modelData
            Connections {
                target: modelData
                function onPairedChanged() {
                    if (modelData.paired && root.pairingAddr === modelData.address) {
                        modelData.trusted = true
                        modelData.connect()
                        root.pairingAddr = ""
                    }
                }
                function onPairingChanged() {
                    if (!modelData.pairing && !modelData.paired && root.pairingAddr === modelData.address)
                        root.pairingAddr = ""
                }
            }
        }
    } }

    // ── Header ──
    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        IconButton { visible: root.showBack; icon: "󰁍"; onTapped: Theme.Controls.go("main") }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Text {
                text: "Bluetooth"
                color: Theme.Shizuku.fg
                font.family: Theme.Fonts.family
                font.pixelSize: Theme.Fonts.sizeLg
                font.weight: Font.Bold
            }
            Text {
                text: !root.adapter ? "No adapter found"
                    : !root.on ? "Off"
                    : root.adapter.discovering ? "Discoverable as " + root.adapter.name : root.adapter.name
                color: Theme.Shizuku.muted
                font.family: Theme.Fonts.family
                font.pixelSize: Theme.Fonts.sizeSm - 1
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
        }
        IconButton {
            visible: root.on
            icon: "󰑐"
            spinning: root.adapter?.discovering ?? false
            accent: spinning ? Theme.Shizuku.peach : Theme.Shizuku.fg
            onTapped: root.adapter.discovering = !root.adapter.discovering
        }
        Switch {
            checked: root.on
            onToggled: if (root.adapter) {
                root.adapter.enabled = !root.on
                if (root.adapter.enabled) discoverLater.start()
            }
        }
        Timer { id: discoverLater; interval: 800; onTriggered: if (root.on) root.adapter.discovering = true }
    }

    // ── Off / empty ──
    ColumnLayout {
        Layout.fillWidth: true
        Layout.topMargin: 18
        Layout.bottomMargin: 18
        visible: !root.on || (root.myDevices.length === 0 && root.available.length === 0)
        spacing: 6
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: root.on ? "󰂰" : "󰂲"
            color: Theme.Shizuku.borderMid
            font.family: Theme.Fonts.family
            font.pixelSize: 40
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: root.on ? "Searching for devices…" : "Bluetooth is turned off"
            color: Theme.Shizuku.muted
            font.family: Theme.Fonts.family
            font.pixelSize: Theme.Fonts.sizeSm
        }
    }

    Flickable {
        id: flick
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(lists.implicitHeight, 380)
        visible: root.on && (root.myDevices.length + root.available.length) > 0
        contentHeight: lists.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: lists
            width: flick.width
            spacing: 4

            SectionLabel { text: "My devices"; visible: root.myDevices.length > 0 }
            Repeater { model: root.myDevices; delegate: deviceRow }

            SectionLabel {
                text: "Available"
                visible: root.available.length > 0
                Layout.topMargin: root.myDevices.length > 0 ? 8 : 0
            }
            Repeater { model: root.available; delegate: deviceRow }
        }
    }

    component SectionLabel: Text {
        Layout.leftMargin: 6
        Layout.bottomMargin: 2
        color: Theme.Shizuku.muted
        font.family: Theme.Fonts.family
        font.pixelSize: Theme.Fonts.sizeSm - 1
        font.weight: Font.DemiBold
        font.capitalization: Font.AllUppercase
        font.letterSpacing: 1.2
    }

    Component {
        id: deviceRow
        Rectangle {
            id: row
            required property var modelData
            readonly property bool busy: modelData.pairing || root.pairingAddr === modelData.address
                || modelData.state === BluetoothDeviceState.Connecting
                || modelData.state === BluetoothDeviceState.Disconnecting
            readonly property bool open: root.expanded === modelData.address
            Layout.fillWidth: true
            implicitHeight: col.implicitHeight + 12
            radius: Theme.Shizuku.radiusMd
            color: modelData.connected ? Theme.Shizuku.alpha(Theme.Shizuku.slateBlue, 0.22)
                 : open || ma.containsMouse ? Theme.Shizuku.surfaceAlt : "transparent"
            Behavior on color { ColorAnimation { duration: 140 } }
            Behavior on implicitHeight { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
            clip: true

            MouseArea {
                id: ma
                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                height: 50
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    if (mouse.button === Qt.RightButton && row.modelData.paired)
                        root.expanded = row.open ? "" : row.modelData.address
                    else if (!row.busy) root.clicked(row.modelData)
                }
            }

            ColumnLayout {
                id: col
                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                anchors.margins: 6
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 38
                    spacing: 10
                    Rectangle {
                        Layout.preferredWidth: 36; Layout.preferredHeight: 36
                        radius: 10
                        color: row.modelData.connected ? Theme.Shizuku.slateBlue : Theme.Shizuku.surface
                        Text {
                            anchors.centerIn: parent
                            text: root.glyph(row.modelData)
                            color: row.modelData.connected ? Theme.Shizuku.bg : Theme.Shizuku.fgDim
                            font.family: Theme.Fonts.family
                            font.pixelSize: 17
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        Text {
                            Layout.fillWidth: true
                            text: row.modelData.name
                            color: Theme.Shizuku.fg
                            font.family: Theme.Fonts.family
                            font.pixelSize: Theme.Fonts.sizeMd
                            font.weight: row.modelData.connected ? Font.DemiBold : Font.Normal
                            elide: Text.ElideRight
                        }
                        Text {
                            Layout.fillWidth: true
                            visible: text !== ""
                            text: root.status(row.modelData)
                            color: row.modelData.connected ? Theme.Shizuku.slateBlue : Theme.Shizuku.muted
                            font.family: Theme.Fonts.family
                            font.pixelSize: Theme.Fonts.sizeSm - 1
                            elide: Text.ElideRight
                        }
                    }
                    Text {
                        visible: row.busy
                        text: "󰑓"
                        color: Theme.Shizuku.peach
                        font.family: Theme.Fonts.family
                        font.pixelSize: Theme.Fonts.sizeMd
                        RotationAnimator on rotation { running: row.busy; from: 0; to: 360; duration: 800; loops: Animation.Infinite }
                    }
                    Text {
                        visible: !row.busy && !row.modelData.paired
                        text: "Pair"
                        color: Theme.Shizuku.peach
                        font.family: Theme.Fonts.family
                        font.pixelSize: Theme.Fonts.sizeSm
                        font.weight: Font.DemiBold
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.bottomMargin: 2
                    visible: row.open
                    spacing: 6
                    ActionButton {
                        Layout.fillWidth: true
                        text: row.modelData.connected ? "Disconnect" : "Connect"
                        primary: !row.modelData.connected
                        onTapped: { root.clicked(row.modelData) }
                    }
                    ActionButton {
                        Layout.fillWidth: true
                        text: "Forget"
                        danger: true
                        onTapped: { root.expanded = ""; row.modelData.forget() }
                    }
                }
            }
        }
    }
}
