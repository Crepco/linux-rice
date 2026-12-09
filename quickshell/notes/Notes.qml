// Quick notes on paper — Super+N or `qs ipc call notes toggle`.
// A sheet of ruled paper (punched holes, a rose margin line, serif ink) with
// your notes listed beside it. Each note is a Markdown file in ~/Documents/Notes:
// the first line is "# Title", the rest is the body. It saves by itself as you
// type, on Ctrl+S, and when it closes.
//   Ctrl+N new note · Ctrl+S save · Ctrl+↑/↓ previous / next note · Esc close
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../" as Theme

Scope {
    id: root
    property bool open: false
    readonly property string dir: Quickshell.env("HOME") + "/Documents/Notes"
    property var notes: []            // { file, mtime, title }
    property string file: ""          // current note's file name
    property string title: ""
    property string body: ""
    property bool dirty: false
    property bool savedFlash: false

    // paper stays paper in both modes, with a breath of the wallpaper's accent
    readonly property color paper: Qt.tint("#EEE7D7", Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.07))
    readonly property color paperEdge: Qt.darker(paper, 1.08)
    readonly property color ink: "#2F2A25"
    readonly property color inkSoft: "#8A8072"
    readonly property color rule: Qt.rgba(0.36, 0.48, 0.62, 0.22)
    readonly property color margin: Qt.rgba(0.80, 0.36, 0.38, 0.45)
    // ruled lines follow the ink's real line spacing
    readonly property font inkFont: Qt.font({ family: "C059", pixelSize: 19 })
    FontMetrics { id: fm; font: root.inkFont }
    readonly property real lineH: fm.lineSpacing

    function toggle() { open ? close() : show() }
    // every open starts from what is on disk (newest note first)
    function show() { if (!dirty) file = ""; open = true; lister.running = true }
    function close() { save(); open = false }

    IpcHandler {
        target: "notes"
        function toggle(): void { root.toggle() }
        function open(): void { root.show() }
        function close(): void { root.close() }
    }

    // ── files ──
    function stampName() { return Qt.formatDateTime(new Date(), "yyyyMMdd-HHmmss") + ".md" }
    function newNote() {
        save()
        file = stampName(); title = ""; body = ""; dirty = false
        loader.path = ""
        swapped()
        focusTitle()
    }
    function openNote(f) {
        if (f === file) return
        save()
        file = f; dirty = false
        loader.path = dir + "/" + f
    }
    function save() {
        if (!dirty || file === "") return
        if (title.trim() === "" && body.trim() === "") { dirty = false; return }   // never write blank notes
        writer.path = dir + "/" + file
        writer.setText("# " + (title.trim() || "Untitled") + "\n\n" + body.replace(/\s+$/, "") + "\n")
        dirty = false
        savedFlash = true; flashOff.restart()
        relist.restart()
    }
    function trash(f) {
        Quickshell.execDetached(["gio", "trash", dir + "/" + f])
        notes = notes.filter(n => n.file !== f)
        if (f === file) {
            dirty = false
            if (notes.length) { file = ""; openNote(notes[0].file) } else newNote()
        }
    }
    function step(d) {
        const i = notes.findIndex(n => n.file === file)
        const n = notes[Math.max(0, Math.min(notes.length - 1, (i < 0 ? 0 : i + d)))]
        if (n) openNote(n.file)
    }

    signal focusTitle()
    signal focusBody()
    signal swapped()          // a different note is on the page: refill the fields

    Timer { id: autosave; interval: 900; onTriggered: root.save() }
    Timer { id: flashOff; interval: 1400; onTriggered: root.savedFlash = false }
    Timer { id: relist; interval: 150; onTriggered: lister.running = true }

    FileView {
        id: loader
        printErrors: false
        onLoaded: {
            const t = text()
            const m = t.match(/^# (.*)\n?\n?/)
            root.title = m ? m[1] : ""
            root.body = (m ? t.slice(m[0].length) : t).replace(/\n$/, "")
            root.dirty = false
            root.swapped()
            root.focusBody()
        }
    }
    FileView { id: writer; printErrors: false; atomicWrites: true }

    // newest first: file \t mtime \t first line
    Process {
        id: lister
        command: ["bash", "-c", `mkdir -p "$1" && cd "$1" || exit 0
            for f in $(ls -t -- *.md 2>/dev/null); do
                printf '%s\\t%s\\t%s\\n' "$f" "$(stat -c %Y -- "$f")" "$(head -n1 -- "$f")"
            done`, "_", root.dir]
        stdout: StdioCollector {
            onStreamFinished: {
                root.notes = text.split("\n").filter(l => l !== "").map(l => {
                    const p = l.split("\t")
                    return { file: p[0], mtime: +p[1], title: (p[2] || "").replace(/^# /, "") || "Untitled" }
                })
                if (root.file === "") {
                    if (root.notes.length) root.openNote(root.notes[0].file)
                    else root.newNote()
                }
            }
        }
    }

    function ago(s) {
        const d = Date.now() / 1000 - s
        return d < 60 ? "just now" : d < 3600 ? Math.floor(d / 60) + "m ago"
             : d < 86400 ? Math.floor(d / 3600) + "h ago"
             : Qt.formatDate(new Date(s * 1000), "d MMM")
    }

    LazyLoader {
        active: root.open
        PanelWindow {
            id: win
            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "quickshell-notes"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            color: "transparent"

            Connections {
                target: root
                function onFocusTitle() { titleField.forceActiveFocus() }
                function onFocusBody() { bodyEdit.forceActiveFocus(); bodyEdit.cursorPosition = bodyEdit.length }
                function onSwapped() { win.fill() }
            }
            function fill() {
                titleField.text = root.title
                bodyEdit.text = root.body
                flick.contentY = 0
                root.dirty = false
            }
            Component.onCompleted: {
                fill()
                if (root.file !== "" && root.title === "" && root.body === "") titleField.forceActiveFocus()
                else bodyEdit.forceActiveFocus()
            }

            // dim the desktop; click outside to close
            Rectangle {
                anchors.fill: parent
                color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.55)
                opacity: enter.value
                MouseArea { anchors.fill: parent; onClicked: root.close() }
            }

            // one entrance value for the whole scene
            NumberAnimation { id: enter; property real value: 0; target: enter; property: "value"; from: 0; to: 1; duration: 340; easing.type: Easing.OutCubic; running: true }

            Shortcut { sequences: ["Escape"]; onActivated: root.close() }
            Shortcut { sequences: ["Ctrl+S"]; onActivated: { root.dirty = true; root.save() } }
            Shortcut { sequences: ["Ctrl+N"]; onActivated: root.newNote() }
            Shortcut { sequences: ["Ctrl+Up"]; onActivated: root.step(-1) }
            Shortcut { sequences: ["Ctrl+Down"]; onActivated: root.step(1) }

            RowLayout {
                anchors.centerIn: parent
                spacing: 22
                opacity: enter.value
                transform: Translate { y: 30 * (1 - enter.value) }

                // ── the notes list ──
                Rectangle {
                    Layout.preferredWidth: 230
                    Layout.preferredHeight: sheet.height - 40
                    Layout.alignment: Qt.AlignVCenter
                    radius: 14
                    color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.88)
                    MouseArea { anchors.fill: parent }   // don't close when clicking the list

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.leftMargin: 4
                            Text {
                                Layout.fillWidth: true
                                text: "Notes"
                                color: Theme.Shizuku.fg
                                font.family: Theme.Fonts.family
                                font.pixelSize: Theme.Fonts.sizeLg
                                font.weight: Font.Black
                            }
                            Text {
                                text: root.notes.length
                                color: Theme.Shizuku.muted
                                font.family: Theme.Fonts.mono
                                font.pixelSize: Theme.Fonts.sizeSm
                            }
                        }

                        // new note
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 36
                            radius: 10
                            color: newMa.containsMouse ? Theme.Shizuku.surface : Theme.Shizuku.surfaceAlt
                            Row {
                                anchors.centerIn: parent
                                spacing: 8
                                Text { text: "\u{F0415}"; color: Theme.Shizuku.peach; font.family: Theme.Fonts.mono; font.pixelSize: 15; anchors.verticalCenter: parent.verticalCenter }
                                Text { text: "New note"; color: Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm; font.weight: Font.Bold; anchors.verticalCenter: parent.verticalCenter }
                            }
                            MouseArea { id: newMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.newNote() }
                        }

                        ListView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            spacing: 2
                            model: root.notes
                            delegate: Rectangle {
                                id: row
                                required property var modelData
                                readonly property bool current: modelData.file === root.file
                                width: ListView.view.width
                                height: 48
                                radius: 9
                                color: current ? Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.16)
                                     : rowMa.containsMouse ? Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.05) : "transparent"
                                Rectangle {   // the current note's marker
                                    visible: row.current
                                    x: 0; width: 3; radius: 2
                                    anchors.verticalCenter: parent.verticalCenter
                                    height: parent.height - 18
                                    color: Theme.Shizuku.peach
                                }
                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12; anchors.rightMargin: 34
                                    anchors.topMargin: 6; anchors.bottomMargin: 6
                                    spacing: 0
                                    Text {
                                        Layout.fillWidth: true
                                        text: row.current ? (root.title.trim() || "Untitled") : row.modelData.title
                                        color: row.current ? Theme.Shizuku.fg : Theme.Shizuku.fgDim
                                        font.family: Theme.Fonts.family
                                        font.pixelSize: Theme.Fonts.sizeSm + 1
                                        font.weight: Font.Bold
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        text: root.ago(row.modelData.mtime)
                                        color: Theme.Shizuku.muted
                                        font.family: Theme.Fonts.mono
                                        font.pixelSize: Theme.Fonts.sizeSm - 2
                                    }
                                }
                                MouseArea { id: rowMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.openNote(row.modelData.file) }
                                // move to trash (recoverable from the file manager's Trash)
                                Rectangle {
                                    visible: rowMa.containsMouse || binMa.containsMouse
                                    anchors.right: parent.right; anchors.rightMargin: 6
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 26; height: 26; radius: 13
                                    color: binMa.containsMouse ? Theme.Shizuku.alpha(Theme.Shizuku.rose, 0.22) : "transparent"
                                    Text { anchors.centerIn: parent; text: "\u{F0A7A}"; color: binMa.containsMouse ? Theme.Shizuku.rose : Theme.Shizuku.muted; font.family: Theme.Fonts.mono; font.pixelSize: 14 }
                                    MouseArea { id: binMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.trash(row.modelData.file) }
                                }
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            Layout.leftMargin: 4
                            text: "Ctrl+N new · Ctrl+S save · Esc close"
                            color: Theme.Shizuku.muted
                            font.family: Theme.Fonts.mono
                            font.pixelSize: Theme.Fonts.sizeSm - 3
                            wrapMode: Text.WordWrap
                        }
                    }
                }

                // ── the paper ──
                Item {
                    id: sheet
                    Layout.preferredWidth: Math.min(700, win.width - 340)
                    Layout.preferredHeight: Math.min(820, win.height - 120)

                    // two sheets underneath, slightly askew, for a little stack
                    Rectangle {
                        anchors.fill: parent; anchors.margins: 4
                        radius: 4; rotation: 2.2; antialiasing: true
                        color: Qt.darker(root.paper, 1.12)
                    }
                    Rectangle {
                        anchors.fill: parent; anchors.margins: 2
                        radius: 4; rotation: -1.4; antialiasing: true
                        color: Qt.darker(root.paper, 1.05)
                    }

                    Rectangle {
                        id: page
                        anchors.fill: parent
                        radius: 4
                        color: root.paper
                        border.width: 1
                        border.color: root.paperEdge
                        clip: true
                        MouseArea { anchors.fill: parent; onClicked: bodyEdit.forceActiveFocus() }

                        readonly property int marginX: 74
                        readonly property int headH: 104

                        // punched holes
                        Repeater {
                            model: 3
                            Rectangle {
                                required property int index
                                x: 22; width: 18; height: 18; radius: 9
                                y: page.height * (0.18 + index * 0.32) - 9
                                color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.92)
                                border.width: 1; border.color: Qt.darker(root.paper, 1.18)
                            }
                        }
                        // red margin line
                        Rectangle { x: page.marginX - 14; width: 1.5; height: parent.height; color: root.margin }

                        // header: title + date
                        TextInput {
                            id: titleField
                            x: page.marginX; y: 34
                            width: page.width - page.marginX - 150
                            onTextEdited: { root.title = text; root.dirty = true; autosave.restart() }
                            color: root.ink
                            font.family: "C059"
                            font.pixelSize: 28
                            font.weight: Font.Bold
                            selectionColor: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.45)
                            selectedTextColor: root.ink
                            clip: true
                            Keys.onReturnPressed: bodyEdit.forceActiveFocus()
                            Keys.onDownPressed: bodyEdit.forceActiveFocus()
                            Text {
                                visible: !titleField.text
                                text: "Title"
                                color: root.inkSoft
                                opacity: 0.6
                                font: titleField.font
                            }
                        }
                        Text {
                            anchors.right: parent.right; anchors.rightMargin: 30
                            y: 46
                            text: root.savedFlash ? "saved ✓"
                                : root.dirty ? "editing…"
                                : Qt.formatDate(new Date(), "ddd d MMM").toLowerCase()
                            color: root.savedFlash ? Qt.darker(Theme.Shizuku.sage, 1.6) : root.inkSoft
                            font.family: Theme.Fonts.mono
                            font.pixelSize: 12
                        }
                        // double rule under the header
                        Rectangle { x: 0; y: page.headH - 14; width: parent.width; height: 1; color: root.margin; opacity: 0.6 }
                        Rectangle { x: 0; y: page.headH - 10; width: parent.width; height: 1; color: root.margin; opacity: 0.35 }

                        Flickable {
                            id: flick
                            x: 0; y: page.headH
                            width: parent.width; height: parent.height - page.headH - 20
                            contentHeight: Math.max(height, bodyEdit.contentHeight + root.lineH * 2)
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds
                            function ensureVisible(r) {
                                if (contentY >= r.y) contentY = r.y
                                else if (contentY + height <= r.y + r.height + root.lineH) contentY = r.y + r.height + root.lineH - height
                            }

                            // ruled lines scroll with the writing
                            Repeater {
                                model: Math.ceil(flick.contentHeight / root.lineH) + 1
                                Rectangle {
                                    required property int index
                                    x: 0; width: flick.width; height: 1
                                    y: index * root.lineH + fm.ascent + fm.descent * 0.45
                                    color: root.rule
                                }
                            }

                            TextEdit {
                                id: bodyEdit
                                x: page.marginX; y: 0
                                width: flick.width - page.marginX - 34
                                onTextChanged: if (text !== root.body) { root.body = text; root.dirty = true; autosave.restart() }
                                onCursorRectangleChanged: flick.ensureVisible(cursorRectangle)
                                wrapMode: TextEdit.Wrap
                                color: root.ink
                                font: root.inkFont
                                selectionColor: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.45)
                                selectedTextColor: root.ink
                                selectByMouse: true
                                persistentSelection: true
                                textFormat: TextEdit.PlainText
                                Keys.onUpPressed: e => {
                                    if (cursorRectangle.y < root.lineH / 2) titleField.forceActiveFocus()
                                    else e.accepted = false
                                }
                                Text {
                                    visible: !bodyEdit.text
                                    text: "Write something…"
                                    color: root.inkSoft
                                    opacity: 0.6
                                    font: bodyEdit.font
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
