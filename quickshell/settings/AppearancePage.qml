import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../" as Theme
import "../controls"

ColumnLayout {
    spacing: 16

    PageTitle { Layout.fillWidth: true; title: "Appearance"; subtitle: "Every colour comes from your wallpaper." }

    RowLayout {
        Layout.fillWidth: true
        spacing: 12
        Repeater {
            model: [{ id: "dark", name: "Dark", icon: "\u{F0594}" }, { id: "light", name: "Light", icon: "\u{F05A8}" }]
            Rectangle {
                id: tile
                required property var modelData
                readonly property bool current: (modelData.id === "light") === Theme.Shizuku.light
                Layout.fillWidth: true
                implicitHeight: 90
                radius: 14
                color: current ? Theme.Shizuku.peach : ma.containsMouse ? Theme.Shizuku.surface : Theme.Shizuku.surfaceAlt
                Column {
                    anchors.centerIn: parent
                    spacing: 6
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: tile.modelData.icon; color: tile.current ? Theme.Shizuku.bg : Theme.Shizuku.peach; font.family: Theme.Fonts.family; font.pixelSize: 28 }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: tile.modelData.name; color: tile.current ? Theme.Shizuku.bg : Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd; font.weight: Font.DemiBold }
                }
                MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (!tile.current) Theme.Shizuku.setMode(tile.modelData.id) }
            }
        }
    }

    Process {
        running: true
        command: ["pgrep", "-x", "hyprsunset"]
        onExited: code => Theme.Controls.nightLight = code === 0
    }
    QuickTile {
        Layout.fillWidth: true
        icon: "\u{F0594}"
        title: "Night Light"
        subtitle: Theme.Controls.nightLight ? "Warm screen, 4500K" : "Off"
        active: Theme.Controls.nightLight
        accent: Theme.Shizuku.cream
        onToggled: {
            const on = !Theme.Controls.nightLight
            Quickshell.execDetached(on ? ["hyprsunset", "-t", "4500"] : ["pkill", "-x", "hyprsunset"])
            Theme.Controls.nightLight = on
        }
    }

    Text { text: "CURRENT PALETTE  ·  click to copy"; color: Theme.Shizuku.muted; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm - 2; font.letterSpacing: 1.2 }
    GridLayout {
        id: swatches
        Layout.fillWidth: true
        columns: 6
        rowSpacing: 8
        columnSpacing: 8
        property string copied: ""
        Repeater {
            model: ["bg", "surface", "border", "fg", "fgDim", "muted", "peach", "cream", "slateBlue", "mauve", "sage", "rose"]
            ColumnLayout {
                id: sw
                required property string modelData
                readonly property string hex: String(Theme.Shizuku[modelData]).toUpperCase()
                Layout.fillWidth: true
                spacing: 4
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 46
                    radius: 10
                    color: Theme.Shizuku[sw.modelData]
                    border.width: 1
                    border.color: Theme.Shizuku.borderMid
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { Quickshell.execDetached(["wl-copy", sw.hex]); swatches.copied = sw.modelData }
                    }
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: swatches.copied === sw.modelData ? "copied" : sw.hex
                    color: Theme.Shizuku.muted
                    font.family: Theme.Fonts.family
                    font.pixelSize: Theme.Fonts.sizeSm - 2
                }
            }
        }
    }
    Item { Layout.fillHeight: true }
}
