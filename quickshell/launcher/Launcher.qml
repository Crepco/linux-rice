// Spotlight-style app launcher.
//  • fuzzy search over name / generic name / keywords / comment
//  • remembers what you launch — frequent apps float to the top
//  • ↑/↓ or Tab to move, Enter to launch, Esc to close
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../" as Theme

Scope {
    id: root

    property bool visible_: false
    property var filtered: []
    property int activeIndex: 0

    // ── launch history (~/.cache/quickshell/launcher.json) ──
    FileView {
        id: histFile
        path: Quickshell.env("HOME") + "/.cache/quickshell/launcher.json"
        printErrors: false
        onAdapterUpdated: writeAdapter()
        JsonAdapter {
            id: hist
            property var counts: ({})
        }
    }
    function countOf(e) { return hist.counts[e.id] ?? 0 }
    function bump(e) {
        const c = Object.assign({}, hist.counts)
        c[e.id] = (c[e.id] ?? 0) + 1
        hist.counts = c
        histFile.writeAdapter()
    }

    // 0 = prefix, 1 = word start, 2 = substring, 3 = other fields, 4 = fuzzy, -1 = no match
    function score(e, q) {
        const name = (e.name || "").toLowerCase()
        if (name.startsWith(q)) return 0
        if (name.split(/[\s\-_.]+/).some(w => w.startsWith(q))) return 1
        if (name.includes(q)) return 2
        const extra = [e.genericName, e.comment, (e.keywords || []).join(" "), e.execString]
            .join(" ").toLowerCase()
        if (extra.includes(q)) return 3
        let i = 0
        for (const ch of name) if (ch === q[i]) i++
        return i === q.length ? 4 : -1
    }

    function buildFiltered(query) {
        const q = (query || "").toLowerCase().trim()
        const out = []
        for (const e of DesktopEntries.applications.values) {
            if (!e || e.noDisplay) continue
            const s = q ? score(e, q) : 0
            if (s >= 0) out.push({ e: e, s: s, c: countOf(e) })
        }
        out.sort((a, b) => (a.s - b.s) || (b.c - a.c)
            || (a.e.name || "").toLowerCase().localeCompare((b.e.name || "").toLowerCase()))
        return out.map(x => x.e)
    }

    function toggle() { visible_ ? hide() : show() }
    function show()   { filtered = buildFiltered(""); activeIndex = 0; visible_ = true }
    function hide()   { visible_ = false }

    function launchAt(idx) {
        const entry = filtered[idx]
        if (entry) { bump(entry); entry.execute() }
        hide()
    }

    IpcHandler {
        target: "launcher"
        function toggle() { root.toggle() }
        function show()   { root.show() }
        function hide()   { root.hide() }
    }

    LazyLoader {
        active: root.visible_
        PanelWindow {
            screen: Quickshell.screens[0]
            anchors { top: true; left: true; right: true; bottom: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "quickshell"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            Item {
                anchors.fill: parent
                focus: true
                Keys.onEscapePressed: root.hide()
                Rectangle {
                    anchors.fill: parent
                    color: Qt.rgba(0, 0, 0, 0.35)
                    MouseArea { anchors.fill: parent; onClicked: root.hide() }
                }
            }

            Rectangle {
                id: card
                anchors.horizontalCenter: parent.horizontalCenter
                y: Math.round(parent.height * 0.16)
                width: 660
                height: Math.min(parent.height * 0.68, 560)
                radius: Theme.Yoake.radiusXl + 4
                color: Theme.Yoake.alpha(Theme.Yoake.bg, 0.88)
                border.color: Theme.Yoake.alpha(Theme.Yoake.peach, 0.28)
                border.width: 1
                clip: true

                MouseArea { anchors.fill: parent }   // swallow clicks

                scale: 0.96; opacity: 0
                Component.onCompleted: { scale = 1; opacity = 1 }
                Behavior on scale   { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.3 } }
                Behavior on opacity { NumberAnimation { duration: 160 } }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10

                    // ── Search field ──
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 56
                        radius: Theme.Yoake.radiusLg
                        color: Theme.Yoake.alpha(Theme.Yoake.surface, 0.7)
                        border.width: 1
                        border.color: queryInput.activeFocus ? Theme.Yoake.alpha(Theme.Yoake.peach, 0.55) : Theme.Yoake.border

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 18
                            anchors.rightMargin: 18
                            spacing: 14

                            Text {
                                text: "󰍉"
                                color: Theme.Yoake.peach
                                font.family: Theme.Fonts.family
                                font.pixelSize: 22
                            }
                            TextInput {
                                id: queryInput
                                Layout.fillWidth: true
                                color: Theme.Yoake.fg
                                font.family: Theme.Fonts.family
                                font.pixelSize: Theme.Fonts.sizeXl
                                selectionColor: Theme.Yoake.alpha(Theme.Yoake.peach, 0.4)
                                focus: true
                                clip: true
                                Component.onCompleted: Qt.callLater(forceActiveFocus)

                                onTextChanged: { root.filtered = root.buildFiltered(text); root.activeIndex = 0 }
                                Keys.onPressed: (event) => {
                                    const n = root.filtered.length
                                    if (event.key === Qt.Key_Escape) root.hide()
                                    else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab)
                                        root.activeIndex = n ? (root.activeIndex + 1) % n : 0
                                    else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab)
                                        root.activeIndex = n ? (root.activeIndex - 1 + n) % n : 0
                                    else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                                        root.launchAt(root.activeIndex)
                                    else return
                                    event.accepted = true
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Search apps…"
                                    color: Theme.Yoake.muted
                                    font: parent.font
                                    visible: parent.text === ""
                                }
                            }
                            Text {
                                text: root.filtered.length + (root.filtered.length === 1 ? " app" : " apps")
                                color: Theme.Yoake.muted
                                font.family: Theme.Fonts.family
                                font.pixelSize: Theme.Fonts.sizeSm
                            }
                        }
                    }

                    Text {
                        Layout.leftMargin: 8
                        Layout.topMargin: 2
                        text: queryInput.text ? "Results" : "Suggested"
                        color: Theme.Yoake.muted
                        font.family: Theme.Fonts.family
                        font.pixelSize: Theme.Fonts.sizeSm - 1
                        font.weight: Font.DemiBold
                        font.capitalization: Font.AllUppercase
                        font.letterSpacing: 1.2
                    }

                    // ── Results ──
                    ListView {
                        id: list
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        model: root.filtered.length
                        currentIndex: root.activeIndex
                        onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)
                        spacing: 2
                        boundsBehavior: Flickable.StopAtBounds
                        highlightFollowsCurrentItem: true
                        highlightMoveDuration: 140
                        highlight: Rectangle {
                            radius: Theme.Yoake.radiusMd + 2
                            color: Theme.Yoake.alpha(Theme.Yoake.peach, 0.16)
                            border.width: 1
                            border.color: Theme.Yoake.alpha(Theme.Yoake.peach, 0.30)
                            Rectangle {
                                anchors.left: parent.left
                                anchors.leftMargin: 4
                                anchors.verticalCenter: parent.verticalCenter
                                width: 3; height: parent.height * 0.45; radius: 2
                                color: Theme.Yoake.peach
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: root.filtered.length === 0
                            text: "No apps match “" + queryInput.text + "”"
                            color: Theme.Yoake.muted
                            font.family: Theme.Fonts.family
                            font.pixelSize: Theme.Fonts.sizeMd
                        }

                        delegate: Item {
                            id: rowItem
                            required property int index
                            readonly property var entry: root.filtered[index]
                            readonly property bool current: index === root.activeIndex
                            width: ListView.view.width
                            height: 56

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 16
                                anchors.rightMargin: 16
                                spacing: 14

                                Image {
                                    Layout.preferredWidth: 36
                                    Layout.preferredHeight: 36
                                    source: rowItem.entry?.icon
                                        ? Quickshell.iconPath(rowItem.entry.icon, "application-x-executable") : ""
                                    sourceSize.width: 72
                                    sourceSize.height: 72
                                    fillMode: Image.PreserveAspectFit
                                    smooth: true
                                    scale: rowItem.current ? 1.08 : 1
                                    Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Text {
                                        Layout.fillWidth: true
                                        text: rowItem.entry?.name ?? ""
                                        color: rowItem.current ? Theme.Yoake.cream : Theme.Yoake.fg
                                        font.family: Theme.Fonts.family
                                        font.pixelSize: Theme.Fonts.sizeMd + 1
                                        font.weight: rowItem.current ? Font.DemiBold : Font.Normal
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        visible: text !== ""
                                        text: rowItem.entry?.comment || rowItem.entry?.genericName || ""
                                        color: Theme.Yoake.muted
                                        font.family: Theme.Fonts.family
                                        font.pixelSize: Theme.Fonts.sizeSm - 1
                                        elide: Text.ElideRight
                                    }
                                }
                                Rectangle {
                                    visible: rowItem.current
                                    Layout.preferredHeight: 22
                                    Layout.preferredWidth: enterHint.implicitWidth + 14
                                    radius: 6
                                    color: Theme.Yoake.alpha(Theme.Yoake.peach, 0.18)
                                    Text {
                                        id: enterHint
                                        anchors.centerIn: parent
                                        text: "↵"
                                        color: Theme.Yoake.peach
                                        font.family: Theme.Fonts.family
                                        font.pixelSize: Theme.Fonts.sizeSm
                                    }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: root.activeIndex = rowItem.index
                                onClicked: root.launchAt(rowItem.index)
                            }
                        }
                    }

                    // ── Hints ──
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 8
                        Layout.rightMargin: 8
                        spacing: 16
                        Repeater {
                            model: [["↑↓", "navigate"], ["↵", "open"], ["esc", "close"]]
                            delegate: RowLayout {
                                required property var modelData
                                spacing: 6
                                Rectangle {
                                    Layout.preferredHeight: 20
                                    Layout.preferredWidth: k.implicitWidth + 12
                                    radius: 5
                                    color: Theme.Yoake.surfaceAlt
                                    border.width: 1
                                    border.color: Theme.Yoake.border
                                    Text {
                                        id: k
                                        anchors.centerIn: parent
                                        text: modelData[0]
                                        color: Theme.Yoake.fgDim
                                        font.family: Theme.Fonts.family
                                        font.pixelSize: Theme.Fonts.sizeSm - 2
                                    }
                                }
                                Text {
                                    text: modelData[1]
                                    color: Theme.Yoake.muted
                                    font.family: Theme.Fonts.family
                                    font.pixelSize: Theme.Fonts.sizeSm - 1
                                }
                            }
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: "  Yoake"
                            color: Theme.Yoake.alpha(Theme.Yoake.peach, 0.6)
                            font.family: Theme.Fonts.family
                            font.pixelSize: Theme.Fonts.sizeSm - 1
                        }
                    }
                }
            }
        }
    }
}
