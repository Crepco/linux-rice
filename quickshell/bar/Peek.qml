import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import Quickshell.Services.UPower
import Quickshell.Services.Pipewire
import "../" as Theme
import "../dashboard"

// Hover card under the clock island: what's playing (skip, seek by clicking the
// bar), a live visualiser, volume (slider, or scroll anywhere on the card) and a line of quick stats.
// Click the clock for the full dashboard.
ColumnLayout {
    id: root
    spacing: 10

    readonly property bool hasMedia: Theme.Media.player !== null
    readonly property var bat: UPower.displayDevice
    readonly property bool hasBat: bat?.isLaptopBattery ?? false
    readonly property real batPct: (bat?.percentage ?? 0) * 100
    readonly property bool charging: bat?.state === UPowerDeviceState.Charging
                                  || bat?.state === UPowerDeviceState.FullyCharged

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real vol: (sink?.audio?.volume ?? 0) * 100
    readonly property bool muted: sink?.audio?.muted ?? false
    PwObjectTracker { objects: root.sink ? [root.sink] : [] }
    function setVol(v) {
        if (!sink) return
        sink.audio.volume = Math.max(0, Math.min(100, v)) / 100
        if (muted && v > 0) sink.audio.muted = false
    }

    // scroll anywhere on the card for volume (the island's own MouseArea sits underneath)
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: e => root.setVol(root.vol + (e.angleDelta.y > 0 ? 5 : -5))
    }

    // ── now playing ──
    RowLayout {
        Layout.fillWidth: true
        spacing: 12

        ClippingRectangle {
            Layout.preferredWidth: 52; Layout.preferredHeight: 52
            radius: 10
            color: Theme.Shizuku.surface
            Image {
                anchors.fill: parent
                source: Theme.Media.art
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: 104
                visible: status === Image.Ready
            }
            Text {
                anchors.centerIn: parent
                visible: Theme.Media.art === ""
                text: "\u{F075A}"
                color: Theme.Shizuku.muted
                font.family: Theme.Fonts.family
                font.pixelSize: 22
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Text {
                Layout.fillWidth: true
                text: root.hasMedia ? Theme.Media.title : "Nothing playing"
                color: root.hasMedia ? Theme.Shizuku.fg : Theme.Shizuku.muted
                font.family: Theme.Fonts.family
                font.pixelSize: Theme.Fonts.sizeMd
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            Text {
                Layout.fillWidth: true
                visible: root.hasMedia
                text: Theme.Media.artist || Theme.Media.player?.identity || ""
                color: Theme.Shizuku.fgDim
                font.family: Theme.Fonts.family
                font.pixelSize: Theme.Fonts.sizeSm
                elide: Text.ElideRight
            }
            // progress
            Item {
                id: bar
                Layout.fillWidth: true
                Layout.topMargin: 4
                implicitHeight: 4
                visible: root.hasMedia && Theme.Media.length > 0
                Rectangle { anchors.fill: parent; radius: 2; color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.10) }
                Rectangle {
                    width: parent.width * Theme.Media.progress
                    height: parent.height; radius: 2
                    color: Theme.Shizuku.peach
                    Behavior on width { NumberAnimation { duration: 400 } }
                }
                // click / drag to seek (taller hit area than the 4px bar)
                MouseArea {
                    anchors.fill: parent
                    anchors.topMargin: -6; anchors.bottomMargin: -6
                    cursorShape: Qt.PointingHandCursor
                    enabled: Theme.Media.player?.canSeek ?? false
                    function seek(x) { Theme.Media.player.position = Math.max(0, Math.min(1, x / bar.width)) * Theme.Media.length }
                    onPressed: m => seek(m.x)
                    onPositionChanged: m => { if (pressed) seek(m.x) }
                }
            }
        }

        RowLayout {
            visible: root.hasMedia
            spacing: 4
            Btn { glyph: "\u{F04AE}"; onTapped: Theme.Media.player?.previous() }
            Btn { glyph: Theme.Media.playing ? "\u{F03E4}" : "\u{F040A}"; big: true; onTapped: Theme.Media.player?.togglePlaying() }
            Btn { glyph: "\u{F04AD}"; onTapped: Theme.Media.player?.next() }
        }
    }

    // ── visualiser (cava only runs while this card is up and music plays) ──
    Loader {
        Layout.fillWidth: true
        Layout.preferredHeight: 26
        visible: active
        active: root.hasMedia && Theme.Media.playing
        sourceComponent: Item {
            id: viz
            Cava { id: cava }
            // cava gives 56 bars; every other one is plenty at this size
            readonly property real step: width / 28
            Repeater {
                model: 28
                Rectangle {
                    required property int index
                    x: index * viz.step + 1.5
                    anchors.bottom: parent.bottom
                    width: viz.step - 3
                    height: Math.max(3, (cava.bars[index * 2] ?? 0) / 100 * viz.height)
                    radius: width / 2
                    color: Theme.Shizuku.peach
                    opacity: 0.85
                }
            }
        }
    }

    // ── volume ──
    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        Text {
            text: root.muted || root.vol === 0 ? "\u{F075F}" : root.vol < 35 ? "\u{F057F}" : root.vol < 70 ? "\u{F0580}" : "\u{F057E}"
            color: root.muted ? Theme.Shizuku.muted : Theme.Shizuku.fg
            font.family: Theme.Fonts.family
            font.pixelSize: Theme.Fonts.sizeMd + 2
            MouseArea {
                anchors.fill: parent; anchors.margins: -4
                cursorShape: Qt.PointingHandCursor
                onClicked: if (root.sink) root.sink.audio.muted = !root.muted
            }
        }
        Item {
            id: vbar
            Layout.fillWidth: true
            implicitHeight: 18
            property real shown: root.vol
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width; height: 6; radius: 3
                color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.10)
                Rectangle {
                    width: parent.width * Math.min(1, vbar.shown / 100)
                    height: parent.height; radius: 3
                    color: root.muted ? Theme.Shizuku.borderMid : Theme.Shizuku.peach
                    Behavior on width { enabled: !vma.pressed; NumberAnimation { duration: 120 } }
                }
            }
            Rectangle {   // knob
                x: parent.width * Math.min(1, vbar.shown / 100) - width / 2
                anchors.verticalCenter: parent.verticalCenter
                width: 12; height: 12; radius: 6
                color: Theme.Shizuku.fg
                border.width: 2
                border.color: root.muted ? Theme.Shizuku.borderMid : Theme.Shizuku.peach
                scale: vma.pressed || vma.containsMouse ? 1.15 : 1
                Behavior on scale { NumberAnimation { duration: 100 } }
            }
            MouseArea {
                id: vma
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                function set(x) { root.setVol(Math.round(Math.max(0, Math.min(1, x / vbar.width)) * 100)) }
                onPressed: m => set(m.x)
                onPositionChanged: m => { if (pressed) set(m.x) }
            }
        }
        Text {
            Layout.preferredWidth: 34
            horizontalAlignment: Text.AlignRight
            text: root.muted ? "mute" : Math.round(root.vol) + "%"
            color: Theme.Shizuku.fgDim
            font.family: Theme.Fonts.family
            font.pixelSize: Theme.Fonts.sizeSm
        }
    }

    // ── quick stats ──
    Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.12) }
    RowLayout {
        Layout.fillWidth: true
        spacing: 6
        Stat {
            glyph: Theme.Weather.icon
            label: Theme.Weather.ready ? Math.round(Theme.Weather.temp) + "° " + Theme.Weather.label : "…"
            tint: Theme.Shizuku.cream
        }
        Item { Layout.fillWidth: true }
        Stat { glyph: "\u{F0EE0}"; label: Math.round(Theme.SysStats.cpu) + "%"; tint: Theme.Shizuku.peach }
        Stat { glyph: "\u{F035B}"; label: Math.round(Theme.SysStats.mem) + "%"; tint: Theme.Shizuku.slateBlue }
        Stat {
            visible: root.hasBat
            glyph: root.charging ? "\u{F0084}" : "\u{F0079}"
            label: Math.round(root.batPct) + "%"
            tint: root.charging ? Theme.Shizuku.sage : root.batPct <= 15 ? Theme.Shizuku.rose : Theme.Shizuku.fgDim
        }
    }

    component Stat: Row {
        property string glyph: ""
        property string label: ""
        property color tint: Theme.Shizuku.fgDim
        spacing: 5
        Text { text: parent.glyph; color: parent.tint; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: parent.label
            color: Theme.Shizuku.fgDim
            font.family: Theme.Fonts.family
            font.pixelSize: Theme.Fonts.sizeSm
        }
    }

    component Btn: Rectangle {
        property string glyph: ""
        property bool big: false
        signal tapped()
        implicitWidth: big ? 34 : 28; implicitHeight: implicitWidth
        radius: big ? 10 : 8
        color: big ? Theme.Shizuku.peach : (bma.containsMouse ? Theme.Shizuku.surface : "transparent")
        scale: bma.pressed ? 0.9 : 1
        Behavior on scale { NumberAnimation { duration: 100 } }
        Text {
            anchors.centerIn: parent
            text: parent.glyph
            color: parent.big ? Theme.Shizuku.bg : Theme.Shizuku.fg
            font.family: Theme.Fonts.family
            font.pixelSize: parent.big ? 17 : 15
        }
        MouseArea { id: bma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.tapped() }
    }
}
