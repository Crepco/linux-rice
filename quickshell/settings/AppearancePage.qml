import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import "../" as Theme
import "../controls"

ColumnLayout {
    id: page
    spacing: 14

    PageTitle { Layout.fillWidth: true; title: "Appearance"; subtitle: "Every colour comes from your wallpaper. This is how it looks right now." }

    RowLayout {
        Layout.fillWidth: true
        spacing: 14

        // ── live preview: a tiny desktop built from the palette ──
        ClippingRectangle {
            id: pv
            Layout.preferredWidth: page.width - 190 - 14
            Layout.preferredHeight: Layout.preferredWidth * 9 / 16
            radius: 16
            color: Theme.Shizuku.bg
            border.width: 1
            border.color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.08)
            readonly property real k: width / 480      // scale for the mock

            Image {
                anchors.fill: parent
                source: "file://" + Theme.Shizuku.wallStill
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: 640
                asynchronous: true
            }
            // bar: three islands
            Rectangle {
                x: 6 * pv.k; y: 5 * pv.k; width: 74 * pv.k; height: 12 * pv.k; radius: 4 * pv.k
                color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.9)
                Row {
                    anchors.verticalCenter: parent.verticalCenter; x: 5 * pv.k; spacing: 4 * pv.k
                    Repeater {
                        model: 6
                        Rectangle {
                            required property int index
                            width: 7 * pv.k; height: 7 * pv.k; radius: 2 * pv.k
                            color: index === 2 ? Theme.Shizuku.peach : Theme.Shizuku.alpha(Theme.Shizuku.cream, index < 4 ? 0.55 : 0.2)
                        }
                    }
                }
            }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 5 * pv.k; width: 62 * pv.k; height: 12 * pv.k; radius: 4 * pv.k
                color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.9)
                Text { anchors.centerIn: parent; text: Qt.formatTime(new Date(), "hh:mm"); color: Theme.Shizuku.fg; font.family: Theme.Fonts.mono; font.pixelSize: 7 * pv.k; font.bold: true }
            }
            Rectangle {
                anchors.right: parent.right; anchors.rightMargin: 6 * pv.k
                y: 5 * pv.k; width: 40 * pv.k; height: 12 * pv.k; radius: 4 * pv.k
                color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.9)
                Rectangle { anchors.verticalCenter: parent.verticalCenter; x: 6 * pv.k; width: 26 * pv.k; height: 3 * pv.k; radius: 1.5 * pv.k; color: Theme.Shizuku.sage }
            }
            // a terminal window with the gradient border
            Rectangle {
                x: 22 * pv.k; y: 34 * pv.k; width: 250 * pv.k; height: 150 * pv.k; radius: 9 * pv.k
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: Theme.Shizuku.peach }
                    GradientStop { position: 0.5; color: Theme.Shizuku.cream }
                    GradientStop { position: 1; color: Theme.Shizuku.slateBlue }
                }
                Rectangle {
                    anchors.fill: parent; anchors.margins: 1.5 * pv.k
                    radius: 8 * pv.k
                    color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.94)
                    Column {
                        x: 12 * pv.k; y: 12 * pv.k; spacing: 6 * pv.k
                        Repeater {
                            model: [
                                [["peach", 22], ["fg", 60], ["muted", 34]],
                                [["cream", 40], ["fgDim", 80]],
                                [["slateBlue", 30], ["sage", 46], ["fgDim", 52]],
                                [["mauve", 18], ["fg", 96]],
                                [["rose", 26], ["fgDim", 40], ["cream", 30]],
                                [["peach", 10]]
                            ]
                            Row {
                                required property var modelData
                                spacing: 4 * pv.k
                                Repeater {
                                    model: parent.modelData
                                    Rectangle {
                                        required property var modelData
                                        width: modelData[1] * pv.k; height: 5 * pv.k; radius: 2.5 * pv.k
                                        color: Theme.Shizuku[modelData[0]]
                                    }
                                }
                            }
                        }
                    }
                }
            }
            // a notification card
            Rectangle {
                anchors.right: parent.right; anchors.rightMargin: 10 * pv.k
                y: 26 * pv.k; width: 130 * pv.k; height: 42 * pv.k; radius: 8 * pv.k
                color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.8)
                border.width: 1; border.color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.12)
                Rectangle { x: 8 * pv.k; anchors.verticalCenter: parent.verticalCenter; width: 22 * pv.k; height: 22 * pv.k; radius: 6 * pv.k; color: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.3) }
                Column {
                    x: 38 * pv.k; anchors.verticalCenter: parent.verticalCenter; spacing: 4 * pv.k
                    Rectangle { width: 30 * pv.k; height: 4 * pv.k; radius: 2 * pv.k; color: Theme.Shizuku.peach }
                    Rectangle { width: 70 * pv.k; height: 5 * pv.k; radius: 2.5 * pv.k; color: Theme.Shizuku.fg }
                    Rectangle { width: 54 * pv.k; height: 4 * pv.k; radius: 2 * pv.k; color: Theme.Shizuku.fgDim }
                }
            }
            Rectangle {
                anchors { left: parent.left; bottom: parent.bottom; margins: 10 }
                implicitWidth: lbl.implicitWidth + 16; implicitHeight: 22; radius: 7
                color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.75)
                Text { id: lbl; anchors.centerIn: parent; text: "LIVE PREVIEW"; color: Theme.Shizuku.peach; font.family: Theme.Fonts.family; font.pixelSize: 10; font.weight: Font.Black; font.letterSpacing: 1.4 }
            }
        }

        // ── mode + night light ──
        ColumnLayout {
            Layout.preferredWidth: 190
            Layout.preferredHeight: pv.Layout.preferredHeight
            spacing: 10
            Repeater {
                model: [{ id: "dark", name: "Dark", hint: "Deep, wallpaper-tinted", icon: "\u{F0594}" },
                        { id: "light", name: "Light", hint: "Soft paper tones", icon: "\u{F05A8}" }]
                Rectangle {
                    id: tile
                    required property var modelData
                    readonly property bool current: (modelData.id === "light") === Theme.Shizuku.light
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 14
                    color: current ? Theme.Shizuku.peach : Theme.Shizuku.alpha(Theme.Shizuku.surface, ma.containsMouse ? 0.62 : 0.42)
                    border.width: 1
                    border.color: Theme.Shizuku.alpha(Theme.Shizuku.fg, current ? 0 : 0.05)
                    Behavior on color { ColorAnimation { duration: 160 } }
                    Text {
                        anchors { right: parent.right; top: parent.top; margins: 10 }
                        text: tile.modelData.icon
                        color: tile.current ? Theme.Shizuku.bg : Theme.Shizuku.peach
                        font.family: Theme.Fonts.mono; font.pixelSize: 26
                    }
                    Column {
                        anchors { left: parent.left; bottom: parent.bottom; margins: 14 }
                        Text { text: tile.modelData.name; color: tile.current ? Theme.Shizuku.bg : Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeLg + 2; font.weight: Font.Black }
                        Text { text: tile.modelData.hint; color: tile.current ? Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.75) : Theme.Shizuku.fgDim; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm }
                    }
                    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (!tile.current) Theme.Shizuku.setMode(tile.modelData.id) }
                }
            }
        }
    }

    Process {
        running: true
        command: ["pgrep", "-x", "hyprsunset"]
        onExited: code => Theme.Controls.nightLight = code === 0
    }
    Card {
        icon: "\u{F0594}"
        title: "Night Light"
        hint: Theme.Controls.nightLight ? "Warm screen, 4500K" : "Warmer colours in the evening, easier on the eyes"
        Toggle {
            on: Theme.Controls.nightLight
            onFlipped: v => {
                Quickshell.execDetached(v ? ["hyprsunset", "-t", "4500"] : ["pkill", "-x", "hyprsunset"])
                Theme.Controls.nightLight = v
            }
        }
    }

    Section { text: "Palette  ·  click a colour to copy it" }
    GridLayout {
        id: swatches
        Layout.fillWidth: true
        columns: 6
        rowSpacing: 10
        columnSpacing: 10
        property string copied: ""
        Repeater {
            model: ["bg", "surface", "border", "fg", "fgDim", "muted", "peach", "cream", "slateBlue", "mauve", "sage", "rose"]
            ColumnLayout {
                id: sw
                required property string modelData
                readonly property string hex: String(Theme.Shizuku[modelData]).toUpperCase()
                Layout.fillWidth: true
                spacing: 5
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 34
                    radius: 8
                    antialiasing: true
                    color: Theme.Shizuku[sw.modelData]
                    border.width: 1
                    border.color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.1)
                    transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -0.32, 0, 0.32 * 17, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
                    Behavior on color { ColorAnimation { duration: 300 } }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { Quickshell.execDetached(["wl-copy", sw.hex]); swatches.copied = sw.modelData }
                    }
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: swatches.copied === sw.modelData ? "copied" : sw.hex
                    color: swatches.copied === sw.modelData ? Theme.Shizuku.peach : Theme.Shizuku.muted
                    font.family: Theme.Fonts.mono
                    font.pixelSize: Theme.Fonts.sizeSm - 1
                }
            }
        }
    }
    Item { Layout.fillHeight: true }
}
