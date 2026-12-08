import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../" as Theme

Page {
    id: page
    title: "Apps"
    subtitle: "What your shortcuts open, and what starts when you log in."
    readonly property var p: Theme.Prefs

    readonly property var kinds: [
        { key: "terminal", name: "Terminal", icon: "\u{F018D}", def: "kitty", all: ["kitty", "foot", "alacritty", "ghostty", "wezterm"] },
        { key: "browser", name: "Browser", icon: "\u{F059F}", def: "brave", all: ["brave", "firefox", "chromium", "google-chrome-stable", "zen-browser", "librewolf"] },
        { key: "files", name: "File manager", icon: "\u{F024B}", def: "nautilus", all: ["nautilus", "thunar", "dolphin", "nemo", "pcmanfm"] }
    ]
    property var installed: []
    Process {
        running: true
        command: ["sh", "-c", "for a; do command -v \"$a\" >/dev/null && echo \"$a\"; done", "_"]
                 .concat(page.kinds.reduce((a, k) => a.concat(k.all), []))
        stdout: StdioCollector { onStreamFinished: page.installed = text.split("\n").filter(s => s !== "") }
    }

    Section { text: "DEFAULT APPS" }
    Repeater {
        model: page.kinds
        Card {
            id: kind
            required property var modelData
            icon: modelData.icon
            title: modelData.name
            Repeater {
                model: kind.modelData.all.filter(a => page.installed.includes(a))
                Chip {
                    required property string modelData
                    text: modelData.replace("-stable", "")
                    current: page.p.get("apps", kind.modelData.key, kind.modelData.def) === modelData
                    onTapped: page.p.set("apps", kind.modelData.key, modelData)
                }
            }
        }
    }

    Section { text: "BACKGROUND SERVICES" }
    Card {
        icon: "\u{F014C}"; title: "Clipboard history"; hint: "Super+V"
        Toggle {
            on: page.p.get("services", "clipboard", true)
            onFlipped: v => {
                page.p.set("services", "clipboard", v, false)
                Quickshell.execDetached(["sh", "-c", "pkill -f 'wl-paste .*cliphist'" + (v
                    ? "; setsid wl-paste --type text --watch cliphist -max-items 200 store & setsid wl-paste --type image --watch cliphist -max-items 200 store &" : "")])
            }
        }
    }
    Card {
        icon: "\u{F033E}"; title: "Auto-lock and sleep"; hint: "Timers are on the Lock & sleep page"
        Toggle {
            on: page.p.get("services", "idle", true)
            onFlipped: v => {
                page.p.set("services", "idle", v, false)
                Quickshell.execDetached(v ? ["sh", "-c", "pgrep -x hypridle >/dev/null || exec hypridle"] : ["pkill", "-x", "hypridle"])
            }
        }
    }

    Section { text: "START WHEN YOU LOG IN" }
    readonly property var startup: p.data.startup ?? []
    function entryName(id) {
        return DesktopEntries.applications.values.find(e => e.id + ".desktop" === id)?.name ?? id
    }
    Repeater {
        model: page.startup
        Card {
            id: started
            required property string modelData
            icon: "\u{F040A}"
            title: page.entryName(modelData)
            Chip { text: "Remove"; onTapped: page.p.set("", "startup", page.startup.filter(x => x !== started.modelData), false) }
        }
    }
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 38; radius: 10
        color: Theme.Shizuku.surfaceAlt
        border.width: 1
        border.color: query.activeFocus ? Theme.Shizuku.peach : Theme.Shizuku.border
        TextInput {
            id: query
            anchors.fill: parent
            anchors.leftMargin: 12; anchors.rightMargin: 12
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            color: Theme.Shizuku.fg
            font.family: Theme.Fonts.family
            font.pixelSize: Theme.Fonts.sizeMd
            Text { anchors.verticalCenter: parent.verticalCenter; visible: parent.text === ""; text: "Type an app name to add it…"; color: Theme.Shizuku.muted; font: parent.font }
        }
    }
    Repeater {
        model: query.text.trim() === "" ? [] : DesktopEntries.applications.values
            .filter(e => !e.noDisplay && e.name.toLowerCase().includes(query.text.trim().toLowerCase())
                         && !page.startup.includes(e.id + ".desktop")).slice(0, 5)
        Card {
            id: found
            required property var modelData
            title: modelData.name
            Chip {
                text: "Add"
                onTapped: { page.p.set("", "startup", page.startup.concat([found.modelData.id + ".desktop"]), false); query.text = "" }
            }
        }
    }
}
