import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../" as Theme

// Idle timers. This page owns ~/.config/hypr/hypridle.conf: it reads the
// minutes back from it and rewrites it whole, then restarts hypridle.
ColumnLayout {
    id: root
    spacing: 14

    property var minutes: ({ dim: 4, lock: 5, off: 6, sleep: 15 })    // 0 = never
    readonly property string path: Quickshell.env("HOME") + "/.config/hypr/hypridle.conf"

    FileView {
        id: file
        path: root.path
        onLoaded: {
            const m = { dim: 0, lock: 0, off: 0, sleep: 0 }
            for (const block of text().split("listener").slice(1)) {
                const t = block.match(/timeout\s*=\s*(\d+)/), cmd = block.match(/on-timeout\s*=\s*(.*)/)
                if (!t || !cmd) continue
                const key = cmd[1].includes("suspend") ? "sleep" : cmd[1].includes("dpms") ? "off"
                          : cmd[1].includes("lock") ? "lock" : "dim"
                m[key] = Math.round(parseInt(t[1]) / 60)
            }
            root.minutes = m
        }
    }

    function conf(m) {
        const dpms = on => "hyprctl eval 'hl.dispatch(hl.dsp.dpms({ action = \"" + (on ? "enable" : "disable") + "\" }))'"
        let s = "# Idle: written by Settings > Lock & sleep.\n"
              + "general {\n    lock_cmd = qs ipc call lock activate\n    before_sleep_cmd = qs ipc call lock activate\n"
              + "    after_sleep_cmd = " + dpms(true) + "\n}\n"
        const add = (min, cmd, resume) => {
            if (min > 0) s += "\nlistener {\n    timeout = " + min * 60 + "\n    on-timeout = " + cmd + "\n"
                            + (resume ? "    on-resume = " + resume + "\n" : "") + "}\n"
        }
        add(m.dim, "brightnessctl -s set 10%", "brightnessctl -r")
        add(m.lock, "loginctl lock-session")
        add(m.off, dpms(false), dpms(true) + " && brightnessctl -r")
        add(m.sleep, "grep -q 0 /sys/class/power_supply/ACAD/online && systemctl suspend")
        return s
    }

    function set(key, value) {
        const m = Object.assign({}, minutes)
        m[key] = value
        minutes = m
        file.setText(conf(m))
        restart.restart()
    }
    // wait for the file write, then swap the daemon
    Timer {
        id: restart
        interval: 300
        onTriggered: if (Theme.Prefs.get("services", "idle", true))
                         Quickshell.execDetached(["sh", "-c", "pkill -x hypridle; sleep 0.3; exec hypridle"])
    }

    PageTitle { Layout.fillWidth: true; title: "Lock & sleep"; subtitle: "Minutes without touching anything. Videos keep the screen awake." }

    Repeater {
        model: [
            { key: "dim",   name: "Dim the screen", icon: "\u{F00DE}" },
            { key: "lock",  name: "Lock",           icon: "\u{F033E}" },
            { key: "off",   name: "Screen off",     icon: "\u{F0379}" },
            { key: "sleep", name: "Suspend (on battery)", icon: "\u{F04B2}" }
        ]
        Rectangle {
            id: card
            required property var modelData
            Layout.fillWidth: true
            implicitHeight: 62
            radius: 12
            color: Theme.Shizuku.alpha(Theme.Shizuku.surfaceAlt, 0.8)
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16; anchors.rightMargin: 12
                spacing: 12
                Text { text: card.modelData.icon; color: Theme.Shizuku.peach; font.family: Theme.Fonts.family; font.pixelSize: 20 }
                Text { Layout.fillWidth: true; text: card.modelData.name; color: Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd; elide: Text.ElideRight }
                Repeater {
                    model: [1, 2, 4, 5, 6, 10, 15, 30, 0]
                    Rectangle {
                        id: opt
                        required property int modelData
                        readonly property bool current: root.minutes[card.modelData.key] === modelData
                        implicitWidth: modelData === 0 ? 52 : 34; implicitHeight: 30; radius: 8
                        color: current ? Theme.Shizuku.peach : om.containsMouse ? Theme.Shizuku.surface : "transparent"
                        Text {
                            anchors.centerIn: parent
                            text: opt.modelData === 0 ? "Never" : opt.modelData
                            color: opt.current ? Theme.Shizuku.bg : Theme.Shizuku.fgDim
                            font.family: Theme.Fonts.family
                            font.pixelSize: Theme.Fonts.sizeSm
                        }
                        MouseArea { id: om; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.set(card.modelData.key, opt.modelData) }
                    }
                }
            }
        }
    }
    Item { Layout.fillHeight: true }
}
