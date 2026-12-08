import QtQuick
import QtQuick.Layouts
import Quickshell
import "../" as Theme

// Wi-Fi detail page for the control center.
//  • click a saved/open network → connect
//  • click a new secured network → inline password prompt
//  • click the connected network → disconnect / forget
//  • right-click any saved network → forget
ColumnLayout {
    id: root
    property bool showBack: true
    spacing: 12

    property string expanded: ""   // ssid whose row is open

    Component.onCompleted: { Theme.Net.listNetworks(); if (Theme.Net.radioOn) Theme.Net.rescan() }

    function subtitle(n) {
        if (Theme.Net.connecting === n.ssid) return "Connecting…"
        if (Theme.Net.failed === n.ssid)     return n.secured ? "Couldn't connect — check password" : "Couldn't connect"
        if (n.active) return "Connected" + (n.secured ? " · secured" : "")
        if (n.known)  return "Saved"
        return n.secured ? (n.security.replace(/ /g, " · ")) : "Open network"
    }

    function clicked(n) {
        if (Theme.Net.connecting) return
        if (n.active || (n.secured && !n.known)) {
            root.expanded = root.expanded === n.ssid ? "" : n.ssid
        } else {
            root.expanded = ""
            Theme.Net.connect(n)
        }
    }

    // ── Header ──
    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        IconButton { visible: root.showBack; icon: "󰁍"; onTapped: Theme.Controls.go("main") }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Text {
                text: "Wi-Fi"
                color: Theme.Shizuku.fg
                font.family: Theme.Fonts.family
                font.pixelSize: Theme.Fonts.sizeLg
                font.weight: Font.Bold
            }
            Text {
                text: !Theme.Net.radioOn ? "Off"
                    : Theme.Net.netState === "wifi" ? Theme.Net.ssid
                    : Theme.Net.netState === "ethernet" ? "Using wired connection"
                    : "Not connected"
                color: Theme.Shizuku.muted
                font.family: Theme.Fonts.family
                font.pixelSize: Theme.Fonts.sizeSm - 1
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
        }
        IconButton {
            visible: Theme.Net.radioOn
            icon: "󰑐"
            accent: Theme.Net.scanning ? Theme.Shizuku.peach : Theme.Shizuku.fg
            spinning: Theme.Net.scanning
            onTapped: Theme.Net.rescan()
        }
        Switch {
            checked: Theme.Net.radioOn
            onToggled: Theme.Net.setRadio(!Theme.Net.radioOn)
        }
    }

    // ── Off / empty states ──
    ColumnLayout {
        Layout.fillWidth: true
        Layout.topMargin: 18
        Layout.bottomMargin: 18
        visible: !Theme.Net.radioOn || Theme.Net.networks.length === 0
        spacing: 6
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: Theme.Net.radioOn ? "󰤩" : "󰤮"
            color: Theme.Shizuku.borderMid
            font.family: Theme.Fonts.family
            font.pixelSize: 40
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: !Theme.Net.radioOn ? "Wi-Fi is turned off"
                : Theme.Net.scanning ? "Looking for networks…" : "No networks found"
            color: Theme.Shizuku.muted
            font.family: Theme.Fonts.family
            font.pixelSize: Theme.Fonts.sizeSm
        }
    }

    // ── Network list ──
    Flickable {
        id: flick
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(list.implicitHeight, 360)
        visible: Theme.Net.radioOn && Theme.Net.networks.length > 0
        contentHeight: list.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: list
            width: flick.width
            spacing: 4

            Repeater {
                model: Theme.Net.networks
                delegate: Rectangle {
                    id: row
                    required property var modelData
                    readonly property bool open: root.expanded === modelData.ssid
                    readonly property bool busy: Theme.Net.connecting === modelData.ssid
                    Layout.fillWidth: true
                    implicitHeight: col.implicitHeight + 12
                    radius: Theme.Shizuku.radiusMd
                    color: modelData.active ? Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.14)
                         : open || rowMa.containsMouse ? Theme.Shizuku.surfaceAlt
                         : "transparent"
                    border.width: open ? 1 : 0
                    border.color: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.35)
                    Behavior on color { ColorAnimation { duration: 140 } }
                    Behavior on implicitHeight { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    clip: true

                    MouseArea {
                        id: rowMa
                        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                        height: 50
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton && row.modelData.known)
                                root.expanded = root.open ? "" : row.modelData.ssid
                            else root.clicked(row.modelData)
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
                                color: row.modelData.active ? Theme.Shizuku.peach : Theme.Shizuku.surface
                                Text {
                                    anchors.centerIn: parent
                                    text: Theme.Net.signalIcon(row.modelData.signal)
                                    color: row.modelData.active ? Theme.Shizuku.bg : Theme.Shizuku.fgDim
                                    font.family: Theme.Fonts.family
                                    font.pixelSize: 16
                                }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                Text {
                                    Layout.fillWidth: true
                                    text: row.modelData.ssid
                                    color: Theme.Shizuku.fg
                                    font.family: Theme.Fonts.family
                                    font.pixelSize: Theme.Fonts.sizeMd
                                    font.weight: row.modelData.active ? Font.DemiBold : Font.Normal
                                    elide: Text.ElideRight
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: root.subtitle(row.modelData)
                                    color: Theme.Net.failed === row.modelData.ssid ? Theme.Shizuku.rose
                                         : row.modelData.active ? Theme.Shizuku.peach : Theme.Shizuku.muted
                                    font.family: Theme.Fonts.family
                                    font.pixelSize: Theme.Fonts.sizeSm - 1
                                    elide: Text.ElideRight
                                }
                            }
                            Text {
                                visible: row.modelData.secured && !row.busy
                                text: "󰌾"
                                color: Theme.Shizuku.muted
                                font.family: Theme.Fonts.family
                                font.pixelSize: Theme.Fonts.sizeSm
                            }
                            Text {   // spinner while connecting
                                visible: row.busy
                                text: "󰑓"
                                color: Theme.Shizuku.peach
                                font.family: Theme.Fonts.family
                                font.pixelSize: Theme.Fonts.sizeMd
                                RotationAnimator on rotation { running: row.busy; from: 0; to: 360; duration: 800; loops: Animation.Infinite }
                            }
                            Text {
                                visible: row.modelData.active
                                text: "󰄬"
                                color: Theme.Shizuku.peach
                                font.family: Theme.Fonts.family
                                font.pixelSize: Theme.Fonts.sizeMd
                            }
                        }

                        // ── Expanded: password prompt for a new secured network ──
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.bottomMargin: 2
                            visible: row.open && !row.modelData.known && row.modelData.secured
                            spacing: 6

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 36
                                radius: Theme.Shizuku.radiusSm + 2
                                color: Theme.Shizuku.bg
                                border.width: 1
                                border.color: pw.activeFocus ? Theme.Shizuku.peach : Theme.Shizuku.border

                                TextInput {
                                    id: pw
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 34
                                    verticalAlignment: TextInput.AlignVCenter
                                    color: Theme.Shizuku.fg
                                    font.family: Theme.Fonts.family
                                    font.pixelSize: Theme.Fonts.sizeSm
                                    echoMode: showPw.shown ? TextInput.Normal : TextInput.Password
                                    passwordCharacter: "•"
                                    clip: true
                                    selectByMouse: true
                                    onVisibleChanged: if (visible) { text = ""; Qt.callLater(forceActiveFocus) }
                                    Keys.onReturnPressed: connectBtn.go()
                                    Keys.onEnterPressed: connectBtn.go()
                                    Keys.onEscapePressed: root.expanded = ""
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "Password"
                                        color: Theme.Shizuku.muted
                                        font: parent.font
                                        visible: parent.text === ""
                                    }
                                }
                                Text {
                                    id: showPw
                                    property bool shown: false
                                    anchors.right: parent.right
                                    anchors.rightMargin: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: shown ? "󰈈" : "󰈉"
                                    color: Theme.Shizuku.muted
                                    font.family: Theme.Fonts.family
                                    font.pixelSize: Theme.Fonts.sizeMd
                                    MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: showPw.shown = !showPw.shown }
                                }
                            }
                            ActionButton {
                                id: connectBtn
                                text: "Connect"
                                primary: true
                                enabled: pw.text.length >= 8
                                function go() { if (enabled) { Theme.Net.connect(row.modelData, pw.text); root.expanded = "" } }
                                onTapped: go()
                            }
                        }

                        // ── Expanded: actions for saved / connected network ──
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.bottomMargin: 2
                            visible: row.open && (row.modelData.known || row.modelData.active)
                            spacing: 6
                            ActionButton {
                                Layout.fillWidth: true
                                text: row.modelData.active ? "Disconnect" : "Connect"
                                primary: !row.modelData.active
                                onTapped: {
                                    if (row.modelData.active) Theme.Net.disconnect(row.modelData.ssid)
                                    else Theme.Net.connect(row.modelData)
                                    root.expanded = ""
                                }
                            }
                            ActionButton {
                                Layout.fillWidth: true
                                visible: row.modelData.known
                                text: "Forget"
                                danger: true
                                onTapped: { Theme.Net.forget(row.modelData.ssid); root.expanded = "" }
                            }
                        }
                    }
                }
            }
        }
    }

    // ── Footer ──
    ActionButton {
        Layout.fillWidth: true
        text: "󰒓  Network settings"
        onTapped: { Quickshell.execDetached(["nm-connection-editor"]); Theme.Controls.close() }
    }
}
