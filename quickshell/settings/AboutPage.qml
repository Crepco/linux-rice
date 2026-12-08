import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import "../" as Theme
import "../controls"

// About: a banner (the wallpaper, the wordmark, 雫 = "droplet", what shizuku
// means), then the machine as a grid of glass tiles.
ColumnLayout {
    id: root
    spacing: 14
    property var info: []
    readonly property var icons: ({ System: "\u{F08C7}", Kernel: "\u{F0493}", Hyprland: "\u{F05B2}", Processor: "\u{F0EE0}",
                                    Memory: "\u{F035B}", Disk: "\u{F02CA}", Uptime: "\u{F051F}", Shell: "\u{F018D}" })

    Process {
        running: true
        command: ["sh", "-c", `
            echo "System|$(. /etc/os-release; echo $PRETTY_NAME)"
            echo "Kernel|$(uname -r)"
            echo "Hyprland|$(hyprctl version | sed -n '1s/^Hyprland \\([0-9.]*\\).*/\\1/p')"
            echo "Shell|Quickshell $(qs --version 2>/dev/null | awk '{print $2}')"
            echo "Processor|$(sed -n 's/^model name[^:]*: //p' /proc/cpuinfo | head -1 | sed 's/ with .*//')"
            echo "Memory|$(free -h | awk '/^Mem:/ {print $3 " of " $2}')"
            echo "Disk|$(df -h / | awk 'NR==2 {print $3 " of " $2}')"
            echo "Uptime|$(uptime -p | sed 's/^up //')"`]
        stdout: StdioCollector {
            onStreamFinished: root.info = text.split("\n").filter(l => l.includes("|")).map(l => l.split("|"))
        }
    }

    // ── banner ──
    ClippingRectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 190
        radius: 18
        color: Theme.Shizuku.surface

        Image {
            anchors.fill: parent
            source: "file://" + Theme.Shizuku.wallStill
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: 900
            asynchronous: true
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.92) }
                GradientStop { position: 0.55; color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.35) }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }
        // 雫, big and soft behind the wordmark
        Text {
            x: 200; y: -26
            text: "雫"
            color: Theme.Shizuku.peach
            opacity: 0.16
            font.family: "Noto Sans CJK JP"
            font.pixelSize: 210
            font.weight: Font.Black
        }
        Column {
            anchors { left: parent.left; leftMargin: 28; verticalCenter: parent.verticalCenter }
            spacing: 2
            Text { text: "Shizuku"; color: Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: 46; font.weight: Font.Black; font.letterSpacing: -0.8 }
            Row {
                spacing: 4
                Repeater {
                    model: [{ w: 46, c: Theme.Shizuku.peach }, { w: 14, c: Theme.Shizuku.cream }, { w: 8, c: Theme.Shizuku.slateBlue }]
                    Rectangle {
                        required property var modelData
                        width: modelData.w; height: 5; color: modelData.c; antialiasing: true
                        transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -0.6, 0, 1.5, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
                    }
                }
            }
            Item { width: 1; height: 6 }
            Text { text: "雫 · a droplet. Arch + Hyprland, drawn in Quickshell,"; color: Theme.Shizuku.fgDim; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm + 1 }
            Text { text: "coloured by whatever wallpaper you pick."; color: Theme.Shizuku.fgDim; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm + 1 }
        }
        // palette chips on the right edge
        Column {
            anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
            spacing: 4
            Repeater {
                model: ["peach", "cream", "slateBlue", "mauve", "sage", "rose"]
                Rectangle {
                    required property string modelData
                    width: 26; height: 10; color: Theme.Shizuku[modelData]; antialiasing: true
                    transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -0.32, 0, 1.6, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
                }
            }
        }
    }

    // ── the machine ──
    GridLayout {
        Layout.fillWidth: true
        columns: 2
        rowSpacing: 10
        columnSpacing: 10
        Repeater {
            model: root.info
            Rectangle {
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: 54
                radius: 14
                color: Theme.Shizuku.alpha(Theme.Shizuku.surface, 0.42)
                border.width: 1
                border.color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.05)
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10; anchors.rightMargin: 12
                    spacing: 10
                    Rectangle {
                        implicitWidth: 34; implicitHeight: 34; radius: 10
                        color: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.13)
                        Text { anchors.centerIn: parent; text: root.icons[modelData[0]] ?? "\u{F02FD}"; color: Theme.Shizuku.peach; font.family: Theme.Fonts.mono; font.pixelSize: 17 }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        Text { text: modelData[0].toUpperCase(); color: Theme.Shizuku.muted; font.family: Theme.Fonts.family; font.pixelSize: 9; font.weight: Font.Black; font.letterSpacing: 1.4 }
                        Text { Layout.fillWidth: true; text: modelData[1]; color: Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd; font.weight: Font.Bold; elide: Text.ElideRight }
                    }
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        Repeater {
            model: [{ t: "GitHub", i: "\u{F02A4}", go: ["xdg-open", "https://github.com/Crepco/shizuku-dots"] },
                    { t: "Config folder", i: "\u{F024B}", go: ["xdg-open", Quickshell.env("HOME") + "/.config/quickshell"] }]
            Rectangle {
                id: btn
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: 42
                radius: 12
                color: bma.containsMouse ? Theme.Shizuku.peach : Theme.Shizuku.alpha(Theme.Shizuku.surface, 0.42)
                border.width: 1
                border.color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.05)
                Behavior on color { ColorAnimation { duration: 140 } }
                Row {
                    anchors.centerIn: parent
                    spacing: 8
                    Text { text: btn.modelData.i; color: bma.containsMouse ? Theme.Shizuku.bg : Theme.Shizuku.peach; font.family: Theme.Fonts.mono; font.pixelSize: 16 }
                    Text { text: btn.modelData.t; color: bma.containsMouse ? Theme.Shizuku.bg : Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd; font.weight: Font.Bold }
                }
                MouseArea { id: bma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(btn.modelData.go) }
            }
        }
    }
    Item { Layout.fillHeight: true }
}
