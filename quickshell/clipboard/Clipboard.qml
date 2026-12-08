// Clipboard history — Super+V or `qs ipc call clipboard toggle` (needs cliphist).
// Type to filter, ↑↓ to move, Enter / click to copy, Delete removes an entry.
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
    property var items: []          // { line, text, image }
    readonly property string thumbs: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/shizuku-clip"

    function toggle() { open ? close() : show() }
    function show() { open = true; lister.running = true }
    function close() { open = false }

    // run `cliphist <verb>` on one history line (passed as an argument, never as code)
    function act(script, line) { Quickshell.execDetached(["bash", "-c", script, "_", line || ""]) }

    IpcHandler {
        target: "clipboard"
        function toggle(): void { root.toggle() }
    }

    // list the history; image entries get a thumbnail in the (private, in-RAM) runtime dir
    Process {
        id: lister
        command: ["bash", "-c", `
            command -v cliphist >/dev/null || exit 0
            umask 077; mkdir -p "$1"
            cliphist list | head -n 100 | while IFS=$'\\t' read -r id preview; do
                case "$preview" in
                    "[[ binary data"*) [ -s "$1/$id" ] || printf '%s\\t%s' "$id" "$preview" | cliphist decode > "$1/$id" ;;
                esac
                printf '%s\\t%s\\n' "$id" "$preview"
            done`, "_", root.thumbs]
        stdout: StdioCollector {
            onStreamFinished: root.items = text.split("\n").filter(l => l !== "").map(l => {
                const tab = l.indexOf("\t"), preview = l.slice(tab + 1)
                const image = preview.startsWith("[[ binary data")
                return { line: l, text: preview, image: image ? "file://" + root.thumbs + "/" + l.slice(0, tab) : "" }
            })
        }
    }

    LazyLoader {
        active: root.open
        PanelWindow {
            id: win
            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "quickshell-clipboard"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            color: "transparent"

            property int cur: 0
            readonly property var shown: {
                const q = query.text.toLowerCase()
                return q ? root.items.filter(i => i.text.toLowerCase().includes(q)) : root.items
            }
            function pick(i) {
                const it = shown[i]
                if (!it) return
                root.act('printf "%s" "$1" | cliphist decode | wl-copy', it.line)
                root.close()
            }
            function remove(i) {
                const it = shown[i]
                if (!it) return
                root.act('printf "%s" "$1" | cliphist delete', it.line)
                root.items = root.items.filter(x => x.line !== it.line)
                cur = Math.max(0, Math.min(i, shown.length - 1))
            }

            MouseArea { anchors.fill: parent; onClicked: root.close() }

            Rectangle {
                id: card
                width: 560; height: 520
                anchors.centerIn: parent
                radius: Theme.Shizuku.radiusLg
                color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.94)
                border.width: 1
                border.color: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.25)
                MouseArea { anchors.fill: parent }   // clicks inside don't close

                NumberAnimation on scale { from: 0.94; to: 1; duration: 220; easing.type: Easing.OutBack }
                NumberAnimation on opacity { from: 0; to: 1; duration: 160 }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 48
                        radius: 10
                        color: Theme.Shizuku.alpha(Theme.Shizuku.surface, 0.7)
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14; anchors.rightMargin: 10
                            spacing: 12
                            Text { text: "\u{F014C}"; color: Theme.Shizuku.peach; font.family: Theme.Fonts.family; font.pixelSize: 20 }
                            TextInput {
                                id: query
                                Layout.fillWidth: true
                                clip: true
                                focus: true
                                color: Theme.Shizuku.fg
                                font.family: Theme.Fonts.family
                                font.pixelSize: Theme.Fonts.sizeLg
                                Component.onCompleted: Qt.callLater(forceActiveFocus)
                                onTextChanged: win.cur = 0
                                Keys.onPressed: e => {
                                    const n = win.shown.length
                                    if (e.key === Qt.Key_Escape) root.close()
                                    else if (e.key === Qt.Key_Down || e.key === Qt.Key_Tab) win.cur = n ? (win.cur + 1) % n : 0
                                    else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab) win.cur = n ? (win.cur - 1 + n) % n : 0
                                    else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) win.pick(win.cur)
                                    else if (e.key === Qt.Key_Delete) win.remove(win.cur)
                                    else return
                                    e.accepted = true
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: parent.text === ""
                                    text: "Search clipboard…"
                                    color: Theme.Shizuku.muted
                                    font: parent.font
                                }
                            }
                            Rectangle {
                                implicitWidth: wipeText.implicitWidth + 18; implicitHeight: 28; radius: 8
                                color: wipeMa.containsMouse ? Theme.Shizuku.alpha(Theme.Shizuku.rose, 0.25) : "transparent"
                                Text {
                                    id: wipeText
                                    anchors.centerIn: parent
                                    text: "Clear all"
                                    color: Theme.Shizuku.rose
                                    font.family: Theme.Fonts.family
                                    font.pixelSize: Theme.Fonts.sizeSm
                                }
                                MouseArea {
                                    id: wipeMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: { root.act('cliphist wipe; rm -rf "$XDG_RUNTIME_DIR/shizuku-clip"'); root.items = [] }
                                }
                            }
                        }
                    }

                    ListView {
                        id: list
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 4
                        boundsBehavior: Flickable.StopAtBounds
                        model: win.shown
                        currentIndex: win.cur
                        onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

                        Text {
                            anchors.centerIn: parent
                            visible: win.shown.length === 0
                            text: root.items.length ? "No matches" : "Nothing copied yet"
                            color: Theme.Shizuku.muted
                            font.family: Theme.Fonts.family
                            font.pixelSize: Theme.Fonts.sizeMd
                        }

                        delegate: Rectangle {
                            id: row
                            required property var modelData
                            required property int index
                            width: ListView.view.width
                            height: modelData.image ? 96 : 44
                            radius: 8
                            color: index === win.cur ? Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.18) : Theme.Shizuku.alpha(Theme.Shizuku.surfaceAlt, 0.6)

                            Image {
                                visible: row.modelData.image !== ""
                                anchors { fill: parent; margins: 8 }
                                source: row.modelData.image
                                fillMode: Image.PreserveAspectFit
                                horizontalAlignment: Image.AlignLeft
                                asynchronous: true
                                sourceSize.height: 160
                            }
                            Text {
                                visible: row.modelData.image === ""
                                anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                                verticalAlignment: Text.AlignVCenter
                                text: row.modelData.text
                                textFormat: Text.PlainText
                                color: Theme.Shizuku.fg
                                font.family: Theme.Fonts.family
                                font.pixelSize: Theme.Fonts.sizeMd
                                elide: Text.ElideRight
                            }
                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: win.cur = row.index
                                onClicked: win.pick(row.index)
                            }
                        }
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "enter  copy      delete  remove      esc  close"
                        color: Theme.Shizuku.muted
                        font.family: Theme.Fonts.family
                        font.pixelSize: Theme.Fonts.sizeSm - 1
                    }
                }
            }
        }
    }
}
