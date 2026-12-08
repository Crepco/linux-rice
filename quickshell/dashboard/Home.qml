import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import "../" as Theme

// Dashboard tab: weather + vertical clock | profile + calendar | gauges | volume + brightness | mini player
RowLayout {
    id: root
    spacing: 12
    implicitHeight: 344

    // live clock (system timezone)
    property var now: new Date()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }

    // ── Column A: weather + clock ──
    ColumnLayout {
        Layout.preferredWidth: 168
        Layout.maximumWidth: 168
        Layout.fillWidth: false
        Layout.fillHeight: true
        spacing: 12

        Card {
            Layout.fillWidth: true
            implicitHeight: weatherCol.implicitHeight + 28
            ColumnLayout {
                id: weatherCol
                anchors.fill: parent
                anchors.margins: 14
                spacing: 4
                RowLayout {
                    spacing: 10
                    Text {
                        text: Theme.Weather.icon
                        color: Theme.Shizuku.cream
                        font.family: Theme.Fonts.family
                        font.pixelSize: 42
                    }
                    ColumnLayout {
                        spacing: -2
                        Text {
                            text: Theme.Weather.ready ? Math.round(Theme.Weather.temp) + "°C" : "--°"
                            color: Theme.Shizuku.fg
                            font.family: Theme.Fonts.family
                            font.pixelSize: 26
                            font.weight: Font.Bold
                        }
                        Text {
                            text: Theme.Weather.ready ? Theme.Weather.label : "Loading…"
                            color: Theme.Shizuku.fgDim
                            font.family: Theme.Fonts.family
                            font.pixelSize: Theme.Fonts.sizeSm
                        }
                    }
                }
                Text {
                    Layout.topMargin: 4
                    text: "󰍎 " + Theme.Weather.city
                    color: Theme.Shizuku.peach
                    font.family: Theme.Fonts.family
                    font.pixelSize: Theme.Fonts.sizeSm
                }
                Text {
                    visible: Theme.Weather.ready
                    text: "󰔏 " + Math.round(Theme.Weather.lo) + "° / " + Math.round(Theme.Weather.hi) + "°   󰖎 " + Theme.Weather.humidity + "%"
                    color: Theme.Shizuku.muted
                    font.family: Theme.Fonts.family
                    font.pixelSize: Theme.Fonts.sizeSm - 1
                }
            }
        }

        Card {
            Layout.fillWidth: true
            Layout.fillHeight: true
            ColumnLayout {
                anchors.centerIn: parent
                spacing: -6
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: String(root.now.getHours() % 12 || 12).padStart(2, "0")
                    color: Theme.Shizuku.peach
                    font.family: Theme.Fonts.family
                    font.pixelSize: 46
                    font.weight: Font.ExtraBold
                }
                Row {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 6; Layout.bottomMargin: 6
                    spacing: 5
                    Repeater {
                        model: 3
                        Rectangle {
                            width: 5; height: 5; radius: 2.5
                            color: Theme.Shizuku.cream
                            opacity: root.now.getSeconds() % 3 === index ? 1 : 0.3
                            Behavior on opacity { NumberAnimation { duration: 300 } }
                        }
                    }
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: String(root.now.getMinutes()).padStart(2, "0")
                    color: Theme.Shizuku.cream
                    font.family: Theme.Fonts.family
                    font.pixelSize: 46
                    font.weight: Font.Light
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 8
                    text: root.now.getHours() >= 12 ? "PM" : "AM"
                    color: Theme.Shizuku.muted
                    font.family: Theme.Fonts.family
                    font.pixelSize: Theme.Fonts.sizeMd
                    font.weight: Font.DemiBold
                    font.letterSpacing: 2
                }
            }
        }
    }

    // ── Column B: profile + calendar ──
    ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 12

        Card {
            Layout.fillWidth: true
            implicitHeight: 84
            RowLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 12
                Item {
                    Layout.preferredWidth: 58; Layout.preferredHeight: 58
                    Rectangle {
                        anchors.fill: parent
                        radius: 29
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: Theme.Shizuku.peach }
                            GradientStop { position: 1; color: Theme.Shizuku.cream }
                        }
                        Text { anchors.centerIn: parent; text: ""; color: Theme.Shizuku.bg; font.family: Theme.Fonts.family; font.pixelSize: 26 }
                    }
                    // ~/.face overrides the default avatar if you add one
                    ClippingRectangle {
                        anchors.fill: parent
                        radius: 29
                        color: "transparent"
                        visible: face.status === Image.Ready
                        Image { id: face; anchors.fill: parent; source: "file://" + Quickshell.env("HOME") + "/.face"; fillMode: Image.PreserveAspectCrop; asynchronous: true }
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 5
                    Text {
                        text: Quickshell.env("USER") || "user"
                        color: Theme.Shizuku.fg
                        font.family: Theme.Fonts.family
                        font.pixelSize: Theme.Fonts.sizeLg
                        font.weight: Font.Bold
                    }
                    Row {
                        spacing: 6
                        Chip { text: "󰖲 Hyprland" }
                        Chip { text: "󰔟 " + Theme.SysStats.uptime; tint: Theme.Shizuku.peach }
                    }
                }
            }
        }

        Card {
            Layout.fillWidth: true
            Layout.fillHeight: true
            implicitHeight: cal.implicitHeight + 24
            MiniCalendar {
                id: cal
                anchors.fill: parent
                anchors.margins: 12
            }
        }
    }

    // ── Column C: gauges ──
    Card {
        Layout.preferredWidth: 84
        Layout.fillHeight: true
        ColumnLayout {
            anchors.centerIn: parent
            spacing: 14
            Gauge { value: Theme.SysStats.cpu / 100; glyph: "󰻠"; label: Math.round(Theme.SysStats.cpu) + "%"; accent: Theme.Shizuku.peach }
            Gauge { value: Theme.SysStats.mem / 100; glyph: "󰍛"; label: Math.round(Theme.SysStats.mem) + "%"; accent: Theme.Shizuku.cream }
            Gauge { value: Theme.SysStats.disk / 100; glyph: "󰋊"; label: Math.round(Theme.SysStats.disk) + "%"; accent: Theme.Shizuku.slateBlue }
        }
    }

    // ── Column D: volume + brightness ──
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real vol: (sink?.audio?.volume ?? 0) * 100
    readonly property bool muted: sink?.audio?.muted ?? false
    PwObjectTracker { objects: root.sink ? [root.sink] : [] }

    Card {
        Layout.preferredWidth: 116
        Layout.fillHeight: true
        RowLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 10
            VSlider {
                Layout.fillHeight: true
                icon: root.muted || root.vol === 0 ? "󰝟" : root.vol < 35 ? "󰕿" : root.vol < 70 ? "󰖀" : "󰕾"
                dimmed: root.muted
                accent: Theme.Shizuku.peach
                value: root.vol
                onMoved: v => { if (root.sink) { root.sink.audio.volume = v / 100; if (root.muted && v > 0) root.sink.audio.muted = false } }
                onIconClicked: if (root.sink) root.sink.audio.muted = !root.muted
            }
            VSlider {
                Layout.fillHeight: true
                icon: Theme.Brightness.percent < 35 ? "󰃞" : Theme.Brightness.percent < 70 ? "󰃟" : "󰃠"
                from: 1
                accent: Theme.Shizuku.cream
                value: Theme.Brightness.percent
                onMoved: v => Theme.Brightness.setPercent(v)
            }
        }
    }

    // ── Column E: mini player ──
    Card {
        Layout.preferredWidth: 190
        Layout.fillHeight: true
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 8

            Ring {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: 132; implicitHeight: 132
                thickness: 4
                startAngle: 135; sweep: 270
                value: Theme.Media.progress
                ClippingRectangle {
                    anchors.centerIn: parent
                    width: 108; height: 108; radius: 54
                    color: Theme.Shizuku.surface
                    Image {
                        anchors.fill: parent
                        source: Theme.Media.art
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        visible: status === Image.Ready
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: Theme.Media.art === ""
                        text: "󰎈"
                        color: Theme.Shizuku.muted
                        font.family: Theme.Fonts.family
                        font.pixelSize: 36
                    }
                }
            }
            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: Theme.Media.title
                color: Theme.Shizuku.fg
                font.family: Theme.Fonts.family
                font.pixelSize: Theme.Fonts.sizeMd
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: Theme.Media.artist || " "
                color: Theme.Shizuku.muted
                font.family: Theme.Fonts.family
                font.pixelSize: Theme.Fonts.sizeSm - 1
                elide: Text.ElideRight
            }
            Item { Layout.fillHeight: true }
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 8
                MediaBtn { glyph: "󰒮"; onTapped: Theme.Media.player?.previous() }
                MediaBtn { glyph: Theme.Media.playing ? "󰏤" : "󰐊"; big: true; onTapped: Theme.Media.player?.togglePlaying() }
                MediaBtn { glyph: "󰒭"; onTapped: Theme.Media.player?.next() }
            }
        }
    }

    component Chip: Rectangle {
        property alias text: lbl.text
        property color tint: Theme.Shizuku.fgDim
        implicitWidth: lbl.implicitWidth + 16; implicitHeight: 22; radius: 6
        color: Theme.Shizuku.alpha(tint, 0.12)
        Text { id: lbl; anchors.centerIn: parent; color: parent.tint; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm - 1 }
    }

    component Gauge: Ring {
        id: g
        property string glyph: ""
        property string label: ""
        implicitWidth: 58; implicitHeight: 58
        thickness: 5
        Column {
            anchors.centerIn: parent
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: g.glyph; color: Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: 15 }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: g.label; color: Theme.Shizuku.muted; font.family: Theme.Fonts.family; font.pixelSize: 9 }
        }
    }

    component MediaBtn: Rectangle {
        property string glyph: ""
        property bool big: false
        signal tapped()
        implicitWidth: big ? 42 : 32; implicitHeight: implicitWidth
        radius: big ? 12 : 9
        color: big ? Theme.Shizuku.peach : (bma.containsMouse ? Theme.Shizuku.surface : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.06))
        scale: bma.pressed ? 0.92 : 1
        Behavior on scale { NumberAnimation { duration: 110 } }
        Text { anchors.centerIn: parent; text: parent.glyph; color: parent.big ? Theme.Shizuku.bg : Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: parent.big ? 20 : 16 }
        MouseArea { id: bma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.tapped() }
    }
}
