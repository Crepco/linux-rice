// Lock screen visuals. Pure UI — auth lives in LockScreen.qml and is reached
// through `ctx` (input_, status, authError, submit(), clearRequested()).
// Also used by the preview window (qs ipc call lock preview).
//
// Layout: one frosted-glass panel floating over the wallpaper, three columns
//   left   — weather · fetch · now playing
//   centre — clock · date · avatar · greeting · password · power
//   right  — resource tiles · notification history
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Widgets
import "../" as Theme
import "../dashboard" as D

Item {
    id: root
    required property var ctx
    property bool preview: false
    signal exitPreview()

    anchors.fill: parent

    readonly property string user: Quickshell.env("USER") || "user"
    readonly property string wallpaper: "file://" + Theme.Shizuku.wallStill

    // ── clock state ──
    property var now: new Date()
    Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.now = new Date() }
    readonly property int hour: now.getHours()
    readonly property string greeting: hour < 5 ? "Good night" : hour < 12 ? "Good morning" : hour < 17 ? "Good afternoon" : hour < 21 ? "Good evening" : "Good night"

    // intro
    property real intro: 0
    NumberAnimation { id: introAnim; target: root; property: "intro"; from: 0; to: 1; duration: 420; easing.type: Easing.OutCubic }

    // ── Wallpaper (sharp, dimmed a touch) ──
    Rectangle { anchors.fill: parent; color: Theme.Shizuku.bg }
    Image {
        id: wall
        anchors.fill: parent
        source: root.wallpaper
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: false
    }
    MultiEffect {
        anchors.fill: parent
        source: wall
        blurEnabled: true
        blurMax: 32
        blur: 0.4 * (1 - root.intro)
        brightness: -0.08 * root.intro
    }

    // ── Glass panel ──
    Item {
        id: panel
        width: Math.min(root.width - 160, 1340)
        height: Math.min(root.height - 150, 760)
        anchors.centerIn: parent
        opacity: root.intro
        scale: 0.94 + 0.06 * root.intro

        // frosted backdrop: the same wallpaper, blurred, cut to the panel
        ClippingRectangle {
            anchors.fill: parent
            radius: 30
            color: "transparent"
            MultiEffect {
                x: -panel.x; y: -panel.y
                width: root.width; height: root.height
                source: wall
                blurEnabled: true
                blurMax: 64
                blur: 1
                brightness: -0.04
                saturation: -0.1
            }
            Rectangle { anchors.fill: parent; color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.42) }
        }
        Rectangle {
            anchors.fill: parent
            radius: 30
            color: "transparent"
            border.width: 1
            border.color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.10)
        }

        RowLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 18

            // ════════ LEFT ════════
            ColumnLayout {
                Layout.preferredWidth: panel.width * 0.31
                Layout.maximumWidth: panel.width * 0.31
                Layout.fillWidth: false
                Layout.fillHeight: true
                spacing: 16

                // weather
                Tile {
                    Layout.fillWidth: true
                    implicitHeight: 120
                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 18
                        Text {
                            text: Theme.Weather.ready ? Math.round(Theme.Weather.temp) + "°C" : "--°"
                            color: Theme.Shizuku.fg
                            font.family: Theme.Fonts.family
                            font.pixelSize: 38
                            font.weight: Font.Light
                        }
                        Text {
                            text: Theme.Weather.icon
                            color: Theme.Shizuku.cream
                            font.family: Theme.Fonts.family
                            font.pixelSize: 34
                        }
                        Rectangle { implicitWidth: 1; implicitHeight: 50; color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.15) }
                        ColumnLayout {
                            spacing: 2
                            Text { text: Theme.Weather.ready ? Theme.Weather.label : "Loading…"; color: Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd; font.weight: Font.DemiBold }
                            Text { visible: Theme.Weather.ready; text: "Feels like " + Math.round(Theme.Weather.feels) + "°C"; color: Theme.Shizuku.muted; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm - 1 }
                            Text { visible: Theme.Weather.ready; text: "High " + Math.round(Theme.Weather.hi) + "° · Low " + Math.round(Theme.Weather.lo) + "°"; color: Theme.Shizuku.muted; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm - 1 }
                        }
                    }
                }

                // fetch
                Tile {
                    Layout.fillWidth: true
                    implicitHeight: 236
                    RowLayout {
                        x: 16; y: 14
                        spacing: 10
                        Rectangle {
                            implicitWidth: 24; implicitHeight: 24; radius: 7
                            color: Theme.Shizuku.peach
                            Text { anchors.centerIn: parent; text: "\u{F0142}"; color: Theme.Shizuku.bg; font.family: Theme.Fonts.family; font.pixelSize: 16 }
                        }
                        Text { text: "shizukufetch.sh"; color: Theme.Shizuku.fgDim; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm }
                    }
                    RowLayout {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 58
                        spacing: 30
                        Text {
                            text: "\u{F08C7}"
                            color: Theme.Shizuku.peach
                            font.family: Theme.Fonts.family
                            font.pixelSize: 96
                        }
                        ColumnLayout {
                            spacing: 5
                            FetchLine { k: "OS  "; v: "Arch Linux" }
                            FetchLine { k: "WM  "; v: "Hyprland" }
                            FetchLine { k: "USER"; v: root.user }
                            FetchLine { k: "UP  "; v: Theme.SysStats.uptime }
                        }
                    }
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 18
                        spacing: 10
                        Repeater {
                            model: [Theme.Shizuku.surface, Theme.Shizuku.slateBlue, Theme.Shizuku.teal, Theme.Shizuku.sage, Theme.Shizuku.mauve, Theme.Shizuku.rose, Theme.Shizuku.peach, Theme.Shizuku.cream]
                            Rectangle { required property color modelData; width: 20; height: 20; radius: 10; color: modelData }
                        }
                    }
                }

                // now playing — album art fills the card
                ClippingRectangle {
                    id: mediaCard
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 22
                    color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.35)
                    readonly property bool has: Theme.Media.player !== null

                    Image {
                        anchors.fill: parent
                        source: Theme.Media.art
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        visible: status === Image.Ready
                    }
                    Rectangle {
                        anchors.fill: parent
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: Qt.rgba(0.1, 0.1, 0.15, 0.30) }
                            GradientStop { position: 0.5; color: Qt.rgba(0.09, 0.09, 0.14, 0.62) }
                            GradientStop { position: 1.0; color: Qt.rgba(0.08, 0.08, 0.12, 0.92) }
                        }
                    }

                    ColumnLayout {
                        anchors.centerIn: parent
                        width: parent.width - 48
                        spacing: 4
                        visible: mediaCard.has
                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: Theme.Media.title
                            color: Theme.Shizuku.fg
                            font.family: Theme.Fonts.family
                            font.pixelSize: Theme.Fonts.sizeLg + 1
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                            style: Text.Raised; styleColor: "#60000000"
                        }
                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: Theme.Media.artist
                            color: Theme.Shizuku.fgDim
                            font.family: Theme.Fonts.family
                            font.pixelSize: Theme.Fonts.sizeSm
                            elide: Text.ElideRight
                        }
                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.topMargin: 12
                            spacing: 14
                            MediaBtn { glyph: "\u{F04AE}"; onTapped: Theme.Media.player?.previous() }
                            MediaBtn { glyph: Theme.Media.playing ? "\u{F03E4}" : "\u{F040A}"; big: true; onTapped: Theme.Media.player?.togglePlaying() }
                            MediaBtn { glyph: "\u{F04AD}"; onTapped: Theme.Media.player?.next() }
                        }
                    }
                    ColumnLayout {
                        anchors.centerIn: parent
                        visible: !mediaCard.has
                        spacing: 6
                        Text { Layout.alignment: Qt.AlignHCenter; text: "\u{F0388}"; color: Theme.Shizuku.muted; font.family: Theme.Fonts.family; font.pixelSize: 40 }
                        Text { Layout.alignment: Qt.AlignHCenter; text: "Nothing playing"; color: Theme.Shizuku.muted; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm }
                    }

                    // spectrum dots along the bottom
                    D.Cava { id: cava }
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 16
                        spacing: 4
                        visible: mediaCard.has
                        Repeater {
                            model: 28
                            Rectangle {
                                required property int index
                                readonly property real v: (cava.bars[Math.floor(index * 2)] ?? 0) / 100
                                anchors.bottom: parent.bottom
                                width: 4; radius: 2
                                height: 4 + v * 26
                                color: Theme.Shizuku.cream
                                opacity: 0.35 + v * 0.65
                            }
                        }
                    }
                }
            }

            // ════════ CENTRE ════════
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0

                Item { Layout.fillWidth: true; Layout.fillHeight: true; Layout.maximumHeight: 30 }

                // clock: big hour, minutes + am/pm stacked beside it
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 10
                    Text {
                        text: String(root.hour % 12 || 12).padStart(2, "0")
                        color: Theme.Shizuku.peach
                        font.family: Theme.Fonts.family
                        font.pixelSize: 112
                        font.weight: Font.Light
                    }
                    ColumnLayout {
                        Layout.alignment: Qt.AlignVCenter
                        spacing: -10
                        Text {
                            text: String(root.now.getMinutes()).padStart(2, "0")
                            color: Theme.Shizuku.cream
                            font.family: Theme.Fonts.family
                            font.pixelSize: 58
                            font.weight: Font.Medium
                        }
                        Text {
                            text: root.hour >= 12 ? "PM" : "AM"
                            color: Theme.Shizuku.fgDim
                            font.family: Theme.Fonts.family
                            font.pixelSize: 38
                        }
                    }
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: Qt.formatDate(root.now, "dddd · d MMM").toUpperCase()
                    color: Theme.Shizuku.fg
                    font.family: Theme.Fonts.family
                    font.pixelSize: Theme.Fonts.sizeLg + 3
                    font.letterSpacing: 2
                }

                Item { Layout.fillHeight: true }

                // pentagon avatar (~/.face, else the wallpaper)
                Item {
                    id: avatar
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: 230; implicitHeight: 230

                    Image {
                        id: face
                        source: "file://" + Quickshell.env("HOME") + "/.face"
                        asynchronous: true
                        visible: false
                    }
                    Image {
                        id: avatarImg
                        anchors.fill: parent
                        source: face.status === Image.Ready ? face.source : root.wallpaper
                        fillMode: Image.PreserveAspectCrop
                        sourceSize.width: 600
                        asynchronous: true
                        visible: false
                    }
                    Pentagon { id: pentaMask; anchors.fill: parent; fill: "black"; layer.enabled: true; visible: false }
                    MultiEffect {
                        anchors.fill: parent
                        source: avatarImg
                        maskEnabled: true
                        maskSource: pentaMask
                        maskThresholdMin: 0.5
                        maskSpreadAtMin: 1.0
                    }
                    Pentagon { anchors.fill: parent; fill: "transparent"; stroke: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.55); strokeW: 2 }
                }

                Item { Layout.fillHeight: true }

                // greeting
                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: greet.implicitWidth + 32
                    implicitHeight: 34
                    radius: 11
                    color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.07)
                    border.width: 1
                    border.color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.08)
                    Text {
                        id: greet
                        anchors.centerIn: parent
                        textFormat: Text.StyledText
                        text: (root.hour < 5 || root.hour >= 21 ? "\u{F0594}" : "\u{F05A8}") + "  " + root.greeting + ", <b>" + root.user + "</b>"
                        color: Theme.Shizuku.fgDim
                        font.family: Theme.Fonts.family
                        font.pixelSize: Theme.Fonts.sizeSm + 1
                    }
                }

                // password
                Rectangle {
                    id: pill
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 16
                    Layout.preferredWidth: 300
                    Layout.preferredHeight: 46
                    radius: 14
                    color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.45)
                    border.width: 1
                    border.color: root.ctx.authError ? Theme.Shizuku.rose
                                : input.activeFocus ? Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.55)
                                : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.12)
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
                        anchors.leftMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        text: "\u{F033E}"
                        color: root.ctx.authError ? Theme.Shizuku.rose : Theme.Shizuku.muted
                        font.family: Theme.Fonts.family
                        font.pixelSize: 15
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: root.ctx.input_.length === 0
                        text: root.ctx.status === "checking…" ? "Checking…"
                            : root.ctx.authError ? (root.ctx.status === "wrong" ? "Wrong password" : "Authentication error")
                            : "Enter your password"
                        color: root.ctx.authError ? Theme.Shizuku.rose : Theme.Shizuku.muted
                        font.family: Theme.Fonts.family
                        font.pixelSize: Theme.Fonts.sizeSm + 1
                    }
                    // show-password: the typed text instead of dots
                    property bool reveal: false
                    Text {
                        anchors.centerIn: parent
                        width: parent.width - 2 * 82
                        horizontalAlignment: Text.AlignHCenter
                        visible: pill.reveal && root.ctx.input_.length > 0
                        text: root.ctx.input_
                        elide: Text.ElideLeft
                        color: Theme.Shizuku.cream
                        font.family: Theme.Fonts.family
                        font.pixelSize: Theme.Fonts.sizeMd
                    }
                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 48
                        anchors.verticalCenter: parent.verticalCenter
                        text: pill.reveal ? "\u{F0208}" : "\u{F0209}"
                        color: pill.reveal ? Theme.Shizuku.peach : Theme.Shizuku.muted
                        font.family: Theme.Fonts.family
                        font.pixelSize: 16
                        MouseArea {
                            anchors.fill: parent; anchors.margins: -6
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { pill.reveal = !pill.reveal; input.forceActiveFocus() }
                        }
                    }
                    Row {
                        anchors.centerIn: parent
                        visible: !pill.reveal
                        spacing: 7
                        Repeater {
                            model: Math.min(root.ctx.input_.length, 14)
                            Rectangle {
                                width: 8; height: 8; radius: 2.5
                                color: Theme.Shizuku.cream
                                scale: 0
                                Component.onCompleted: scale = 1
                                Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack; easing.overshoot: 2 } }
                            }
                        }
                    }
                    Rectangle {
                        anchors.right: parent.right
                        anchors.rightMargin: 5
                        anchors.verticalCenter: parent.verticalCenter
                        width: 36; height: 36; radius: 10
                        color: root.ctx.input_.length > 0 ? Theme.Shizuku.peach : "transparent"
                        Behavior on color { ColorAnimation { duration: 160 } }
                        Text {
                            id: arrow
                            anchors.centerIn: parent
                            text: root.ctx.status === "checking…" ? "\u{F0453}" : "\u{F0054}"
                            color: root.ctx.input_.length > 0 ? Theme.Shizuku.bg : Theme.Shizuku.muted
                            font.family: Theme.Fonts.family
                            font.pixelSize: 17
                            RotationAnimator on rotation {
                                running: root.ctx.status === "checking…"
                                from: 0; to: 360; duration: 800; loops: Animation.Infinite
                                onRunningChanged: if (!running) arrow.rotation = 0
                            }
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.ctx.submit() }
                    }
                }

                // power
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 22
                    spacing: 18
                    PowerGlyph { glyph: "\u{F0594}"; tip: "suspend"; onTapped: if (!root.preview) Quickshell.execDetached(["systemctl", "suspend"]) }
                    PowerGlyph { glyph: "\u{F0709}"; tip: "reboot"; onTapped: if (!root.preview) Quickshell.execDetached(["systemctl", "reboot"]) }
                    PowerGlyph { glyph: "\u{F0425}"; tip: "power off"; hot: Theme.Shizuku.rose; onTapped: if (!root.preview) Quickshell.execDetached(["systemctl", "poweroff"]) }
                }

                Item { Layout.fillHeight: true; Layout.maximumHeight: 30 }
            }

            // ════════ RIGHT ════════
            ColumnLayout {
                Layout.preferredWidth: panel.width * 0.31
                Layout.maximumWidth: panel.width * 0.31
                Layout.fillWidth: false
                Layout.fillHeight: true
                spacing: 16

                Tile {
                    Layout.fillWidth: true
                    implicitHeight: 160
                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 12
                        WaveTile {
                            glyph: "\u{F0EE0}"; value: Theme.SysStats.cpu / 100; accent: Theme.Shizuku.peach
                            label: Theme.SysStats.temp > 0 ? Math.round(Theme.SysStats.temp) + "°C" : ""
                        }
                        WaveTile { glyph: "\u{F035B}"; value: Theme.SysStats.mem / 100; accent: Theme.Shizuku.cream }
                        WaveTile { glyph: "\u{F02CA}"; value: Theme.SysStats.disk / 100; accent: Theme.Shizuku.slateBlue }
                    }
                }

                // notifications
                Tile {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    RowLayout {
                        id: nHead
                        anchors.left: parent.left; anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 16
                        Text {
                            text: Theme.Notifs.count === 0 ? "Notifications"
                                : Theme.Notifs.count + (Theme.Notifs.count === 1 ? " notification" : " notifications")
                            color: Theme.Shizuku.muted
                            font.family: Theme.Fonts.family
                            font.pixelSize: Theme.Fonts.sizeSm
                            font.weight: Font.DemiBold
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            visible: Theme.Notifs.count > 0
                            text: "Clear"
                            color: clr.containsMouse ? Theme.Shizuku.peach : Theme.Shizuku.muted
                            font.family: Theme.Fonts.family
                            font.pixelSize: Theme.Fonts.sizeSm
                            MouseArea { id: clr; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Theme.Notifs.clear() }
                        }
                    }

                    ListView {
                        anchors.top: nHead.bottom
                        anchors.topMargin: 12
                        anchors.left: parent.left; anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.leftMargin: 10; anchors.rightMargin: 10; anchors.bottomMargin: 10
                        clip: true
                        spacing: 6
                        model: Theme.Notifs.groups
                        delegate: NotifGroup {}
                    }

                    ColumnLayout {
                        anchors.centerIn: parent
                        visible: Theme.Notifs.count === 0
                        spacing: 8
                        Text { Layout.alignment: Qt.AlignHCenter; text: "\u{F009B}"; color: Theme.Shizuku.alpha(Theme.Shizuku.muted, 0.6); font.family: Theme.Fonts.family; font.pixelSize: 40 }
                        Text { Layout.alignment: Qt.AlignHCenter; text: "All caught up"; color: Theme.Shizuku.muted; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm }
                    }
                }
            }
        }
    }

    // padlock spin-up, then the panel fades in
    LockIntro { z: 10; onReveal: introAnim.start() }

    // preview hint
    Rectangle {
        visible: root.preview
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: 24
        implicitWidth: hint.implicitWidth + 24; implicitHeight: 30; radius: 10
        color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.6)
        Text { id: hint; anchors.centerIn: parent; text: "PREVIEW · esc to close"; color: Theme.Shizuku.mauve; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm }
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
}
