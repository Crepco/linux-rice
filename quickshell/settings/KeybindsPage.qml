import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../" as Theme

// The live shortcuts from `hyprctl binds`, grouped by the "Group: text"
// descriptions in hyprland.lua. Numbered families (workspaces) share one row.
ColumnLayout {
    id: root
    spacing: 14
    property var rows: []       // { group, text, keys: [..] }

    readonly property var shown: {
        const q = query.text.trim().toLowerCase()
        const list = q ? rows.filter(r => (r.group + " " + r.text + " " + r.keys.join(" ")).toLowerCase().includes(q)) : rows
        return list.map((r, i) => Object.assign({ header: i === 0 || list[i - 1].group !== r.group }, r))
    }

    function keyName(k) {
        const names = { "mouse_down": "Scroll down", "mouse_up": "Scroll up", "mouse:272": "Left drag", "mouse:273": "Right drag",
                        "left": "←", "right": "→", "up": "↑", "down": "↓", "Print": "PrtSc",
                        "XF86AudioRaiseVolume": "Vol +", "XF86AudioLowerVolume": "Vol −", "XF86AudioMute": "Mute",
                        "XF86AudioMicMute": "Mic mute", "XF86MonBrightnessUp": "Bright +", "XF86MonBrightnessDown": "Bright −",
                        "XF86AudioNext": "Next", "XF86AudioPrev": "Prev", "XF86AudioPlay": "Play", "XF86AudioPause": "Pause" }
        return names[k] ?? k
    }

    function parse(binds) {
        const out = [], seen = {}
        for (const b of binds) {
            if (!b.description) continue
            const cut = b.description.indexOf(": ")
            const group = cut > 0 ? b.description.slice(0, cut) : "Other"
            const text = (cut > 0 ? b.description.slice(cut + 2) : b.description).replace(/ \d+$/, " 1–10")
            const keys = []
            if (b.modmask & 64) keys.push("Super")
            if (b.modmask & 4) keys.push("Ctrl")
            if (b.modmask & 8) keys.push("Alt")
            if (b.modmask & 1) keys.push("Shift")
            keys.push(/ 1–10$/.test(text) ? "1 … 0" : keyName(b.key))
            const id = group + "|" + text
            if (seen[id]) continue
            seen[id] = true
            out.push({ group: group, text: text, keys: keys })
        }
        const order = ["Apps", "Shell", "Windows", "Workspaces", "Screenshots", "Media keys"]
        const rank = g => { const i = order.indexOf(g); return i < 0 ? order.length : i }
        return out.map((r, i) => [r, i]).sort((a, b) => rank(a[0].group) - rank(b[0].group) || a[1] - b[1]).map(x => x[0])
    }

    Process {
        running: true
        command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector {
            onStreamFinished: { try { root.rows = root.parse(JSON.parse(text)) } catch (e) { console.warn("binds:", e) } }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        PageTitle { Layout.fillWidth: true; title: "Keybinds"; subtitle: "Change them in ~/.config/hypr/hyprland.lua" }
        Rectangle {
            implicitWidth: 230; implicitHeight: 36; radius: 10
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
                Component.onCompleted: Qt.callLater(forceActiveFocus)
                Text { anchors.verticalCenter: parent.verticalCenter; visible: parent.text === ""; text: "Search…"; color: Theme.Shizuku.muted; font: parent.font }
            }
        }
    }

    ListView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 4
        boundsBehavior: Flickable.StopAtBounds
        model: root.shown
        delegate: Column {
            id: item
            required property var modelData
            width: ListView.view.width
            spacing: 6
            Text {
                visible: item.modelData.header
                topPadding: 10
                text: item.modelData.group.toUpperCase()
                color: Theme.Shizuku.peach
                font.family: Theme.Fonts.family
                font.pixelSize: Theme.Fonts.sizeSm - 1
                font.weight: Font.Bold
                font.letterSpacing: 1.4
            }
            Rectangle {
                width: parent.width; height: 40; radius: 8
                color: Theme.Shizuku.alpha(Theme.Shizuku.surfaceAlt, 0.7)
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    x: 14
                    text: item.modelData.text
                    color: Theme.Shizuku.fg
                    font.family: Theme.Fonts.family
                    font.pixelSize: Theme.Fonts.sizeMd
                }
                Row {
                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    spacing: 5
                    Repeater {
                        model: item.modelData.keys
                        Rectangle {
                            required property string modelData
                            width: cap.implicitWidth + 16; height: 26; radius: 6
                            color: Theme.Shizuku.surface
                            border.width: 1
                            border.color: Theme.Shizuku.borderMid
                            Text { id: cap; anchors.centerIn: parent; text: parent.modelData; color: Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm }
                        }
                    }
                }
            }
        }
    }
}
