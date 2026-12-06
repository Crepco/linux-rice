// Lock screen visuals. Pure UI — auth lives in LockScreen.qml and is reached
// through `ctx` (input_, status, authError, submit(), clearRequested()).
// Also used by the preview window (qs ipc call lock preview).
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import "../" as Theme
import "../controls" as C

Item {
    id: root
    required property var ctx
    property bool preview: false
    signal exitPreview()

    anchors.fill: parent

    // ── clock state ──
    property string hh: "00"
    property string mm: "00"
    property string dateStr: ""
    property string greeting: ""
    Timer {
        interval: 1000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            const now = new Date()
            const h = now.getHours()
            root.hh = String(h % 12 || 12).padStart(2, "0")
            root.mm = String(now.getMinutes()).padStart(2, "0")
            root.dateStr = Qt.formatDate(now, "dddd · d MMMM")
            root.greeting = h < 5 ? "Good night" : h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening"
        }
    }

    // intro: blur + content rise
    property real intro: 0
    Component.onCompleted: introAnim.start()
    NumberAnimation { id: introAnim; target: root; property: "intro"; from: 0; to: 1; duration: 700; easing.type: Easing.OutCubic }

    // ── Background: blurred, darkened wallpaper ──
    Rectangle { anchors.fill: parent; color: Theme.Yoake.bg }
    Image {
        id: wall
        anchors.fill: parent
        source: "file:///home/crepco/Pictures/wallpapers/wallpaper.png"
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: false
    }
    MultiEffect {
        anchors.fill: parent
        source: wall
        blurEnabled: true
        blurMax: 64
        blur: 0.15 + 0.85 * root.intro
        brightness: -0.12 * root.intro
        saturation: 0.1
        scale: 1.08 - 0.03 * root.intro   // slow push-in
    }
    // vignette
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(0.08, 0.08, 0.13, 0.35) }
            GradientStop { position: 0.55; color: Qt.rgba(0.08, 0.08, 0.13, 0.15) }
            GradientStop { position: 1.0; color: Qt.rgba(0.06, 0.06, 0.10, 0.75) }
        }
    }

    // ── Top bar: greeting · status ──
    RowLayout {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 28
        opacity: root.intro
        spacing: 12

        Text {
            text: root.greeting + ", " + (Quickshell.env("USER") || "user")
            color: Theme.Yoake.fgDim
            font.family: Theme.Fonts.family
            font.pixelSize: Theme.Fonts.sizeLg
        }
        Item { Layout.fillWidth: true }
        Chip {
            visible: root.preview
            text: "PREVIEW · esc to close"
            tint: Theme.Yoake.mauve
        }
        Chip {
            text: (Theme.Net.netState === "wifi" ? Theme.Net.signalIcon(Theme.Net.signal) + "  " + Theme.Net.ssid
                 : Theme.Net.netState === "ethernet" ? "󰈀  Wired" : "󰤮  Offline")
        }
        Chip {
            readonly property var bat: UPower.displayDevice
            readonly property bool charging: bat?.state === UPowerDeviceState.Charging || bat?.state === UPowerDeviceState.FullyCharged
            visible: bat?.isLaptopBattery ?? false
            text: (charging ? "󰂄  " : "󰁹  ") + Math.round((bat?.percentage ?? 0) * 100) + "%"
            tint: charging ? Theme.Yoake.sage : Theme.Yoake.fg
        }
    }

    // ── Stacked clock ──
    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: parent.height * 0.13 + (1 - root.intro) * 30
        opacity: root.intro
        spacing: 0

        // hour + minute tightly stacked (negative spacing only here)
        ColumnLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: -48
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: root.hh
            color: Theme.Yoake.peach
            font.family: Theme.Fonts.family
            font.pixelSize: 168
            font.weight: Font.ExtraBold
            layer.enabled: true
            layer.effect: MultiEffect { shadowEnabled: true; shadowColor: "#80000000"; shadowBlur: 0.8; shadowVerticalOffset: 6 }
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: root.mm
            color: Theme.Yoake.cream
            font.family: Theme.Fonts.family
            font.pixelSize: 168
            font.weight: Font.Thin
            layer.enabled: true
            layer.effect: MultiEffect { shadowEnabled: true; shadowColor: "#80000000"; shadowBlur: 0.8; shadowVerticalOffset: 6 }
        }
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 6
            text: root.dateStr.toUpperCase()
            color: Theme.Yoake.fgDim
            font.family: Theme.Fonts.family
            font.pixelSize: Theme.Fonts.sizeMd + 1
            font.letterSpacing: 4
        }

        // now playing
        Rectangle {
            id: media
            readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? null
            visible: player !== null
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 22
            implicitWidth: mediaRow.implicitWidth + 28
            implicitHeight: 44
            radius: 12
            color: Theme.Yoake.alpha(Theme.Yoake.bg, 0.55)
            border.width: 1
            border.color: Theme.Yoake.alpha(Theme.Yoake.peach, 0.2)
            RowLayout {
                id: mediaRow
                anchors.centerIn: parent
                spacing: 10
                Text { text: "󰎈"; color: Theme.Yoake.peach; font.family: Theme.Fonts.family; font.pixelSize: 16 }
                Text {
                    text: (media.player?.trackTitle ?? "") + (media.player?.trackArtist ? "  ·  " + media.player.trackArtist : "")
                    color: Theme.Yoake.fg
                    font.family: Theme.Fonts.family
                    font.pixelSize: Theme.Fonts.sizeSm
                    elide: Text.ElideRight
                    Layout.maximumWidth: 360
                }
                Text {
                    text: "󰒮"; color: Theme.Yoake.fgDim; font.family: Theme.Fonts.family; font.pixelSize: 16
                    MouseArea { anchors.fill: parent; anchors.margins: -4; onClicked: media.player.previous() }
                }
                Text {
                    text: "󰏤"; color: Theme.Yoake.cream; font.family: Theme.Fonts.family; font.pixelSize: 16
                    MouseArea { anchors.fill: parent; anchors.margins: -4; onClicked: media.player.togglePlaying() }
                }
                Text {
                    text: "󰒭"; color: Theme.Yoake.fgDim; font.family: Theme.Fonts.family; font.pixelSize: 16
                    MouseArea { anchors.fill: parent; anchors.margins: -4; onClicked: media.player.next() }
                }
            }
        }
    }

    // ── Login: avatar + password pill ──
    ColumnLayout {
        id: login
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: parent.height * 0.12 - (1 - root.intro) * 30
        opacity: root.intro
        spacing: 14

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 72; Layout.preferredHeight: 72
            radius: 36
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Theme.Yoake.peach }
                GradientStop { position: 1; color: Theme.Yoake.cream }
            }
            border.width: 3
            border.color: Theme.Yoake.alpha(Theme.Yoake.bg, 0.6)
            Text {
                anchors.centerIn: parent
                text: ""
                color: Theme.Yoake.bg
                font.family: Theme.Fonts.family
                font.pixelSize: 32
            }
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: Quickshell.env("USER") || "user"
            color: Theme.Yoake.fg
            font.family: Theme.Fonts.family
            font.pixelSize: Theme.Fonts.sizeLg + 2
            font.weight: Font.DemiBold
        }

        // password pill
        Rectangle {
            id: pill
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 4
            Layout.preferredWidth: 320
            Layout.preferredHeight: 52
            radius: 16
            color: Theme.Yoake.alpha(Theme.Yoake.bg, 0.6)
            border.width: 1
            border.color: root.ctx.authError ? Theme.Yoake.rose
                        : input.activeFocus ? Theme.Yoake.alpha(Theme.Yoake.peach, 0.6)
                        : Theme.Yoake.alpha(Theme.Yoake.peach, 0.25)
            Behavior on border.color { ColorAnimation { duration: 180 } }

            transform: Translate { id: shakeT; x: 0 }
            SequentialAnimation {
                id: shake
                NumberAnimation { target: shakeT; property: "x"; to: -12; duration: 50 }
                NumberAnimation { target: shakeT; property: "x"; to: 10; duration: 60 }
                NumberAnimation { target: shakeT; property: "x"; to: -7; duration: 60 }
                NumberAnimation { target: shakeT; property: "x"; to: 4; duration: 60 }
                NumberAnimation { target: shakeT; property: "x"; to: 0; duration: 60 }
            }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 20
                anchors.verticalCenter: parent.verticalCenter
                text: "󰌾"
                color: root.ctx.authError ? Theme.Yoake.rose : Theme.Yoake.muted
                font.family: Theme.Fonts.family
                font.pixelSize: 16
            }

            // placeholder / status
            Text {
                anchors.centerIn: parent
                visible: root.ctx.input_.length === 0
                text: root.ctx.status === "checking…" ? "Checking…"
                    : root.ctx.authError ? (root.ctx.status === "wrong" ? "Wrong password" : "Authentication error")
                    : "Enter password"
                color: root.ctx.authError ? Theme.Yoake.rose : Theme.Yoake.muted
                font.family: Theme.Fonts.family
                font.pixelSize: Theme.Fonts.sizeMd
            }

            // password dots — pop in as you type
            Row {
                anchors.centerIn: parent
                spacing: 7
                Repeater {
                    model: Math.min(root.ctx.input_.length, 18)
                    Rectangle {
                        width: 9; height: 9; radius: 2.5
                        color: Theme.Yoake.cream
                        scale: 0
                        Component.onCompleted: scale = 1
                        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack; easing.overshoot: 2 } }
                    }
                }
            }

            // submit
            Rectangle {
                anchors.right: parent.right
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                width: 40; height: 40; radius: 11
                color: root.ctx.input_.length > 0 ? Theme.Yoake.peach : Theme.Yoake.alpha(Theme.Yoake.fg, 0.08)
                Behavior on color { ColorAnimation { duration: 160 } }
                Text {
                    id: arrow
                    anchors.centerIn: parent
                    text: root.ctx.status === "checking…" ? "󰑓" : "󰁔"
                    color: root.ctx.input_.length > 0 ? Theme.Yoake.bg : Theme.Yoake.muted
                    font.family: Theme.Fonts.family
                    font.pixelSize: 18
                    RotationAnimator on rotation {
                        running: root.ctx.status === "checking…"
                        from: 0; to: 360; duration: 800; loops: Animation.Infinite
                        onRunningChanged: if (!running) arrow.rotation = 0
                    }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.ctx.submit() }
            }
        }
    }

    // ── Power actions (bottom-right) ──
    RowLayout {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 28
        opacity: root.intro
        spacing: 10
        C.IconButton { size: 42; icon: "󰒲"; onTapped: if (!root.preview) Quickshell.execDetached(["systemctl", "suspend"]) }
        C.IconButton { size: 42; icon: "󰜉"; onTapped: if (!root.preview) Quickshell.execDetached(["systemctl", "reboot"]) }
        C.IconButton { size: 42; icon: "󰐥"; accent: Theme.Yoake.rose; filled: true; onTapped: if (!root.preview) Quickshell.execDetached(["systemctl", "poweroff"]) }
    }

    // ── Input capture ──
    TextInput {
        id: input
        anchors.fill: parent
        z: -1
        color: "transparent"
        opacity: 0
        focus: true
        echoMode: TextInput.Password
        Component.onCompleted: Qt.callLater(forceActiveFocus)
        onTextChanged: root.ctx.input_ = text

        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                root.ctx.submit(); event.accepted = true
            } else if (event.key === Qt.Key_Escape) {
                if (root.preview) root.exitPreview()
                else text = ""
                event.accepted = true
            } else if (root.ctx.authError) {
                root.ctx.status = ""; root.ctx.authError = false
            }
        }
    }
    MouseArea { anchors.fill: parent; z: -2; onClicked: input.forceActiveFocus() }

    Connections {
        target: root.ctx
        function onClearRequested() { input.text = "" }
        function onAuthErrorChanged() { if (root.ctx.authError) shake.restart() }
    }

    component Chip: Rectangle {
        property alias text: lbl.text
        property color tint: Theme.Yoake.fg
        implicitWidth: lbl.implicitWidth + 24
        implicitHeight: 32
        radius: 10
        color: Theme.Yoake.alpha(Theme.Yoake.bg, 0.5)
        border.width: 1
        border.color: Theme.Yoake.alpha(Theme.Yoake.peach, 0.18)
        Text {
            id: lbl
            anchors.centerIn: parent
            color: parent.tint
            font.family: Theme.Fonts.family
            font.pixelSize: Theme.Fonts.sizeSm
        }
    }
}
