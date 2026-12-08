import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../" as Theme

// The live shortcuts from `hyprctl binds`, grouped by the "Group: text"
// descriptions in hyprland.lua. Click one to record a new combination: Hyprland
// switches to an empty "capture" submap meanwhile, so no shortcut fires.
// Safety: needs Super/Ctrl/Alt, refuses combos already in use, Super+Esc always
// leaves capture, and every change can be reset.
ColumnLayout {
    id: root
    spacing: 14
    property var binds: []      // raw, for conflict checks
    property var rows: []       // { group, text, desc, keys: [..], editable, changed }
    property var recording: null
    property string note: ""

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

    function mods(mask) {
        const m = []
        if (mask & 64) m.push("Super")
        if (mask & 4) m.push("Ctrl")
        if (mask & 8) m.push("Alt")
        if (mask & 1) m.push("Shift")
        return m
    }

    function parse(binds) {
        const out = [], seen = {}
        for (const b of binds) {
            if (!b.description) continue
            const cut = b.description.indexOf(": ")
            const group = cut > 0 ? b.description.slice(0, cut) : "Other"
            const plain = cut > 0 ? b.description.slice(cut + 2) : b.description
            const numbered = / \d+$/.test(plain)
            const text = plain.replace(/ \d+$/, " 1–10")
            const id = group + "|" + text
            if (seen[id]) continue
            seen[id] = true
            out.push({ group: group, text: text, desc: b.description, mask: b.modmask, key: b.key,
                       keys: mods(b.modmask).concat([numbered ? "1 … 0" : keyName(b.key)]),
                       editable: !numbered && !b.key.startsWith("mouse") && !b.key.startsWith("XF86"),
                       changed: (Theme.Prefs.data.keys ?? {})[b.description] !== undefined })
        }
        const order = ["Apps", "Shell", "Windows", "Workspaces", "Screenshots", "Media keys"]
        const rank = g => { const i = order.indexOf(g); return i < 0 ? order.length : i }
        return out.map((r, i) => [r, i]).sort((a, b) => rank(a[0].group) - rank(b[0].group) || a[1] - b[1]).map(x => x[0])
    }

    function refresh() { reader.running = true }
    Process {
        id: reader
        running: true
        command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.binds = JSON.parse(text); root.rows = root.parse(root.binds) } catch (e) { console.warn("binds:", e) }
            }
        }
    }
    // Hyprland reloads shortly after a preference is saved
    Timer { id: later; interval: 900; onTriggered: root.refresh() }

    // ── recording ──
    function submap(name) { Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.submap(\"" + name + "\")"]) }
    function record(row) {
        recording = row
        note = ""
        submap("capture")
        giveUp.restart()
        catcher.forceActiveFocus()
    }
    function stop() {
        if (!recording) return
        recording = null
        giveUp.stop()
        submap("reset")
    }
    Component.onDestruction: if (recording) submap("reset")
    Timer { id: giveUp; interval: 10000; onTriggered: root.stop() }

    // Qt key → Hyprland key name ("" for keys we don't bind)
    function hyprKey(k) {
        if (k >= Qt.Key_A && k <= Qt.Key_Z) return String.fromCharCode(k)
        if (k >= Qt.Key_0 && k <= Qt.Key_9) return String.fromCharCode(k)
        if (k >= Qt.Key_F1 && k <= Qt.Key_F12) return "F" + (k - Qt.Key_F1 + 1)
        const shifted = "!@#$%^&*()".indexOf(String.fromCharCode(k))   // Shift + digit
        if (shifted >= 0) return "1234567890"[shifted]
        const map = {}
        map[Qt.Key_Left] = "left"; map[Qt.Key_Right] = "right"; map[Qt.Key_Up] = "up"; map[Qt.Key_Down] = "down"
        map[Qt.Key_Space] = "space"; map[Qt.Key_Return] = "Return"; map[Qt.Key_Tab] = "Tab"; map[Qt.Key_Backtab] = "Tab"
        map[Qt.Key_Print] = "Print"; map[Qt.Key_Delete] = "Delete"; map[Qt.Key_Home] = "Home"; map[Qt.Key_End] = "End"
        map[Qt.Key_PageUp] = "Prior"; map[Qt.Key_PageDown] = "Next"
        map[Qt.Key_Minus] = map[Qt.Key_Underscore] = "minus"; map[Qt.Key_Equal] = map[Qt.Key_Plus] = "equal"
        map[Qt.Key_Comma] = map[Qt.Key_Less] = "comma"; map[Qt.Key_Period] = map[Qt.Key_Greater] = "period"
        map[Qt.Key_Slash] = map[Qt.Key_Question] = "slash"; map[Qt.Key_Semicolon] = map[Qt.Key_Colon] = "semicolon"
        map[Qt.Key_QuoteLeft] = map[Qt.Key_AsciiTilde] = "grave"
        return map[k] ?? ""
    }

    function inUse(mask, key, except) {
        return binds.find(b => b.modmask === mask && b.key.toLowerCase() === key.toLowerCase() && b.description !== except)
    }
    function combo(mask, key) {
        return mods(mask).map(m => m.toUpperCase()).concat([key]).join(" + ")
    }

    // returns an error message, or "" once saved
    function assign(row, mask, key) {
        if (!(mask & (64 | 4 | 8)) && key !== "Print" && !/^F\d+$/.test(key))
            return "Hold Super, Ctrl or Alt with it"
        const other = inUse(mask, key, row.desc)
        if (other) return combo(mask, key) + " is already: " + (other.description || "a system shortcut")
        const defaults = Object.assign({}, Theme.Prefs.data.keyDefaults ?? {})
        if (!defaults[row.desc]) defaults[row.desc] = [row.mask, row.key]
        Theme.Prefs.set("", "keyDefaults", defaults, false)
        Theme.Prefs.set("keys", row.desc, combo(mask, key))
        later.restart()
        return ""
    }
    function restore(row) {
        const d = (Theme.Prefs.data.keyDefaults ?? {})[row.desc]
        const other = d ? inUse(d[0], d[1], row.desc) : null
        if (other) { note = "Can't reset: its old shortcut is now used by " + other.description; return }
        Theme.Prefs.set("keys", row.desc, undefined)
        note = ""
        later.restart()
    }
    function restoreAll() {
        Theme.Prefs.reset("keys")
        note = "All shortcuts are back to default"
        later.restart()
    }

    Item {
        id: catcher
        Layout.preferredHeight: 0
        Keys.onPressed: e => {
            if (!root.recording) return
            e.accepted = true
            if ([Qt.Key_Shift, Qt.Key_Control, Qt.Key_Alt, Qt.Key_Meta, Qt.Key_Super_L, Qt.Key_Super_R, Qt.Key_AltGr].includes(e.key)) return
            let mask = 0
            if (e.modifiers & Qt.MetaModifier) mask |= 64
            if (e.modifiers & Qt.ControlModifier) mask |= 4
            if (e.modifiers & Qt.AltModifier) mask |= 8
            if (e.modifiers & Qt.ShiftModifier) mask |= 1
            if (e.key === Qt.Key_Escape) { root.stop(); return }
            const key = root.hyprKey(e.key)
            if (!key) { root.note = "That key can't be used"; return }
            const error = root.assign(root.recording, mask, key)
            root.note = error
            if (!error) root.stop()
        }
        onActiveFocusChanged: if (!activeFocus) root.stop()
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        PageTitle {
            Layout.fillWidth: true
            title: "Keybinds"
            subtitle: root.recording ? "Press the new shortcut for “" + root.recording.text + "”  ·  Esc to cancel"
                                     : "Click a shortcut to change it."
        }
        Chip { visible: root.rows.some(r => r.changed); text: "Reset all"; onTapped: root.restoreAll() }
        Rectangle {
            implicitWidth: 200; implicitHeight: 36; radius: 10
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
                Text { anchors.verticalCenter: parent.verticalCenter; visible: parent.text === ""; text: "Search…"; color: Theme.Shizuku.muted; font: parent.font }
            }
        }
    }
    Text {
        Layout.fillWidth: true
        visible: root.note !== ""
        text: root.note
        color: Theme.Shizuku.rose
        font.family: Theme.Fonts.family
        font.pixelSize: Theme.Fonts.sizeSm
        wrapMode: Text.Wrap
    }

    ListView {
        id: list
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 4
        boundsBehavior: Flickable.StopAtBounds
        model: root.shown
        delegate: Column {
            id: item
            required property var modelData
            readonly property bool active: root.recording?.desc === modelData.desc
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
                color: item.active ? Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.2)
                     : rowMa.containsMouse && item.modelData.editable ? Theme.Shizuku.surface
                     : Theme.Shizuku.alpha(Theme.Shizuku.surfaceAlt, 0.7)
                border.width: item.active ? 1 : 0
                border.color: Theme.Shizuku.peach
                MouseArea {
                    id: rowMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: item.modelData.editable ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: if (item.modelData.editable) root.record(item.modelData)
                }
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
                    Chip { visible: item.modelData.changed; height: 26; text: "Reset"; onTapped: root.restore(item.modelData) }
                    Repeater {
                        model: item.active ? ["press keys…"] : item.modelData.keys
                        Rectangle {
                            required property string modelData
                            width: cap.implicitWidth + 16; height: 26; radius: 6
                            color: item.modelData.changed ? Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.25) : Theme.Shizuku.surface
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
