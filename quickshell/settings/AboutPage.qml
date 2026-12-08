import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../" as Theme
import "../controls"

ColumnLayout {
    id: root
    spacing: 14
    property var info: []

    Process {
        running: true
        command: ["sh", "-c", `
            echo "System|$(. /etc/os-release; echo $PRETTY_NAME)"
            echo "Kernel|$(uname -r)"
            echo "Hyprland|$(hyprctl version | sed -n '1s/^Hyprland \\([0-9.]*\\).*/\\1/p')"
            echo "Processor|$(sed -n 's/^model name[^:]*: //p' /proc/cpuinfo | head -1)"
            echo "Memory|$(free -h | awk '/^Mem:/ {print $3 " used of " $2}')"
            echo "Disk|$(df -h / | awk 'NR==2 {print $3 " used of " $2}')"
            echo "Uptime|$(uptime -p | sed 's/^up //')"`]
        stdout: StdioCollector {
            onStreamFinished: root.info = text.split("\n").filter(l => l.includes("|")).map(l => l.split("|"))
        }
    }

    PageTitle { Layout.fillWidth: true; title: "About"; subtitle: "Shizuku, an Arch + Hyprland rice built on Quickshell." }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: rows.implicitHeight + 24
        radius: 12
        color: Theme.Shizuku.alpha(Theme.Shizuku.surfaceAlt, 0.8)
        Column {
            id: rows
            x: 16; y: 12
            width: parent.width - 32
            spacing: 10
            Repeater {
                model: root.info
                RowLayout {
                    required property var modelData
                    width: rows.width
                    Text { Layout.preferredWidth: 110; text: parent.modelData[0]; color: Theme.Shizuku.muted; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd }
                    Text { Layout.fillWidth: true; text: parent.modelData[1]; color: Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd; elide: Text.ElideRight }
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        ActionButton { Layout.fillWidth: true; Layout.preferredWidth: 1; text: "\u{F02A4}  GitHub"; onTapped: Quickshell.execDetached(["xdg-open", "https://github.com/Crepco/shizuku-dots"]) }
        ActionButton { Layout.fillWidth: true; Layout.preferredWidth: 1; text: "\u{F024B}  Config folder"; onTapped: Quickshell.execDetached(["xdg-open", Quickshell.env("HOME") + "/.config"]) }
    }
    Item { Layout.fillHeight: true }
}
