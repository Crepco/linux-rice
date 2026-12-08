// Workspace overview — Super+Tab or `qs ipc call overview toggle`.
// Every workspace as a miniature of the screen with live window previews.
// Click a workspace to go there, click a window to focus it, drag a window onto
// another workspace to send it there. Arrows / 1-9 / Enter / Esc on the keyboard.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import "../" as Theme

Scope {
    id: root
    property bool open: false

    function toggle() { open ? close() : show() }
    function show() {
        Hyprland.refreshWorkspaces()
        Hyprland.refreshToplevels()
        Hyprland.refreshMonitors()
        open = true
    }
    function close() { open = false }

    IpcHandler {
        target: "overview"
        function toggle(): void { root.toggle() }
        function open(): void { root.show() }
        function close(): void { root.close() }
    }

    // window list changes while open (moves, opens, closes): keep sizes/positions fresh
    Connections {
        target: Hyprland
        enabled: root.open
        function onRawEvent(e) {
            if (["openwindow", "closewindow", "movewindow", "movewindowv2", "changefloatingmode", "workspacev2"].includes(e.name))
                refresh.restart()
        }
    }
    Timer { id: refresh; interval: 60; onTriggered: { Hyprland.refreshToplevels(); Hyprland.refreshWorkspaces() } }

    LazyLoader {
        active: root.open
        PanelWindow {
            id: win
            readonly property var hmon: Hyprland.focusedMonitor
            screen: Quickshell.screens.find(s => s.name === hmon?.name) ?? Quickshell.screens[0]
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "quickshell-overview"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            color: "transparent"

            // the monitor in layout coordinates (what window positions are measured in)
            readonly property bool sideways: (hmon?.lastIpcObject?.transform ?? 0) % 2 === 1
            readonly property real monX: hmon?.x ?? 0
            readonly property real monY: hmon?.y ?? 0
            readonly property real monW: ((sideways ? hmon?.height : hmon?.width) ?? width) / (hmon?.scale ?? 1)
            readonly property real monH: ((sideways ? hmon?.width : hmon?.height) ?? height) / (hmon?.scale ?? 1)

            readonly property int activeWs: Hyprland.focusedWorkspace?.id ?? 1
            // same rule as the bar: at least 5, plus any busy one up to 10
            readonly property int count: {
                let n = Math.max(5, activeWs)
                for (const w of Hyprland.workspaces.values)
                    if (w.id > n && w.id <= 10) n = w.id
                return n
            }
            readonly property int cols: Math.min(5, count)
            readonly property int rows: Math.ceil(count / cols)
            readonly property real gap: 22
            readonly property real tileW: Math.min((width * 0.9 - (cols - 1) * gap) / cols,
                                                   ((height * 0.72 - (rows - 1) * gap) / rows - 26) * monW / monH)
            readonly property real tileH: tileW * monH / monW
            readonly property real k: tileW / monW      // layout px → tile px

            property int sel: activeWs
            property var dragging: null                  // HyprlandToplevel being dragged
            property int dropWs: -1

            function go(id) {
                Hyprland.dispatch("hl.dsp.focus({ workspace = " + id + " })")
                root.close()
            }
            function appName(t) {
                const cls = t.lastIpcObject?.class ?? ""
                return DesktopEntries.heuristicLookup(cls)?.name || cls || "1 window"
            }
            function addr(t) { return "address:0x" + String(t.address).replace(/^0x/, "") }
            function focusWindow(t) {
                Hyprland.dispatch("hl.dsp.focus({ window = \"" + addr(t) + "\" })")
                root.close()
            }
            function sendWindow(t, id) {
                Hyprland.dispatch("hl.dsp.window.move({ workspace = " + id + ", window = \"" + addr(t) + "\", follow = false })")
                refresh.restart()
            }

            property real intro: 0
            Component.onCompleted: introAnim.start()
            NumberAnimation { id: introAnim; target: win; property: "intro"; from: 0; to: 1; duration: 300; easing.type: Easing.OutCubic }

            Rectangle {
                anchors.fill: parent
                color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.8 * win.intro)
            }
            MouseArea { anchors.fill: parent; onClicked: root.close() }

            Item {
                anchors.fill: parent
                focus: true
                Keys.onPressed: e => {
                    const n = win.count
                    if (e.key >= Qt.Key_1 && e.key <= Qt.Key_9) { win.go(e.key - Qt.Key_0); e.accepted = true; return }
                    switch (e.key) {
                    case Qt.Key_Left: case Qt.Key_H: win.sel = (win.sel + n - 2) % n + 1; break
                    case Qt.Key_Right: case Qt.Key_L: case Qt.Key_Tab: win.sel = win.sel % n + 1; break
                    case Qt.Key_Up: case Qt.Key_K: if (win.sel - win.cols >= 1) win.sel -= win.cols; break
                    case Qt.Key_Down: case Qt.Key_J: if (win.sel + win.cols <= n) win.sel += win.cols; break
                    case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space: win.go(win.sel); break
                    case Qt.Key_Escape: root.close(); break
                    default: return
                    }
                    e.accepted = true
                }
            }

            Grid {
                id: grid
                anchors.centerIn: parent
                anchors.verticalCenterOffset: (1 - win.intro) * 40
                opacity: win.intro
                columns: win.cols
                spacing: win.gap

                Repeater {
                    model: win.count
                    Column {
                        id: tile
                        required property int index
                        readonly property int wsId: index + 1
                        readonly property var ws: Hyprland.workspaces.values.find(w => w.id === wsId) ?? null
                        readonly property var wins: Hyprland.toplevels.values
                            .filter(t => t.workspace?.id === wsId)
                            .sort((a, b) => (a.lastIpcObject?.floating ? 1 : 0) - (b.lastIpcObject?.floating ? 1 : 0))
                        readonly property bool isActive: wsId === win.activeWs
                        readonly property bool isSel: wsId === win.sel
                        readonly property bool isDrop: win.dragging !== null && win.dropWs === wsId
                        spacing: 8

                        Item {
                            id: screenBox
                            width: win.tileW; height: win.tileH
                            scale: tileMa.containsMouse || tile.isDrop ? 1.03 : 1
                            Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

                            ClippingRectangle {
                                anchors.fill: parent
                                radius: 12
                                color: Theme.Shizuku.surface

                                Image {
                                    anchors.fill: parent
                                    source: "file://" + Theme.Shizuku.wallStill
                                    fillMode: Image.PreserveAspectCrop
                                    sourceSize.width: 480
                                    asynchronous: true
                                    opacity: tile.wins.length ? 0.55 : 0.85
                                }

                                MouseArea {
                                    id: tileMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: win.sel = tile.wsId
                                    onClicked: win.go(tile.wsId)
                                }

                                // windows, placed where they really are
                                Repeater {
                                    model: tile.wins
                                    Item {
                                        id: w
                                        required property var modelData
                                        readonly property var ipc: modelData.lastIpcObject ?? ({})
                                        readonly property bool lifted: win.dragging === modelData
                                        x: ((ipc.at?.[0] ?? 0) - win.monX) * win.k
                                        y: ((ipc.at?.[1] ?? 0) - win.monY) * win.k
                                        width: Math.max(24, (ipc.size?.[0] ?? 0) * win.k)
                                        height: Math.max(18, (ipc.size?.[1] ?? 0) * win.k)
                                        z: lifted ? 10 : ipc.floating ? 2 : 1
                                        opacity: lifted ? 0.35 : 1

                                        ClippingRectangle {
                                            anchors.fill: parent
                                            radius: 6
                                            color: Theme.Shizuku.surfaceAlt
                                            border.width: 1
                                            border.color: wma.containsMouse ? Theme.Shizuku.peach
                                                        : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.12)

                                            IconImage {
                                                anchors.centerIn: parent
                                                implicitSize: Math.min(parent.width, parent.height) * 0.4
                                                source: Quickshell.iconPath(DesktopEntries.heuristicLookup(w.ipc.class ?? "")?.icon ?? "", "application-x-executable")
                                            }
                                            ScreencopyView {
                                                anchors.fill: parent
                                                anchors.margins: 1
                                                captureSource: w.modelData.wayland
                                                live: true
                                                paintCursor: false
                                            }
                                        }

                                        MouseArea {
                                            id: wma
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                                            property point start
                                            property bool moved: false
                                            onPressed: m => { start = Qt.point(m.x, m.y); moved = false }
                                            onPositionChanged: m => {
                                                if (!pressed) return
                                                if (!moved && Math.hypot(m.x - start.x, m.y - start.y) > 6) {
                                                    moved = true
                                                    win.dragging = w.modelData
                                                    ghost.source = w.modelData
                                                }
                                                if (moved) {
                                                    const p = mapToItem(win.contentItem, m.x, m.y)
                                                    ghost.x = p.x - ghost.width / 2
                                                    ghost.y = p.y - ghost.height / 2
                                                    const g = grid.mapFromItem(win.contentItem, p.x, p.y)
                                                    const c = grid.childAt(g.x, g.y)
                                                    win.dropWs = c?.wsId ?? -1
                                                }
                                            }
                                            onReleased: {
                                                if (moved) {
                                                    if (win.dropWs > 0 && win.dropWs !== tile.wsId)
                                                        win.sendWindow(w.modelData, win.dropWs)
                                                    win.dragging = null
                                                    win.dropWs = -1
                                                } else {
                                                    win.focusWindow(w.modelData)
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // frame: peach for the current workspace, soft for the selected one
                            Rectangle {
                                anchors.fill: parent
                                radius: 12
                                color: tile.isDrop ? Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.14) : "transparent"
                                border.width: tile.isActive || tile.isSel || tile.isDrop ? 2 : 1
                                border.color: tile.isActive || tile.isDrop ? Theme.Shizuku.peach
                                            : tile.isSel ? Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.5)
                                            : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.10)
                                Behavior on border.color { ColorAnimation { duration: 150 } }
                            }
                        }

                        // label
                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 8
                            Rectangle {
                                width: 20; height: 20; radius: 6
                                color: tile.isActive ? Theme.Shizuku.peach : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.08)
                                Text {
                                    anchors.centerIn: parent
                                    text: tile.wsId
                                    color: tile.isActive ? Theme.Shizuku.bg : Theme.Shizuku.fg
                                    font.family: Theme.Fonts.family
                                    font.pixelSize: Theme.Fonts.sizeSm
                                    font.weight: Font.Bold
                                }
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: tile.wins.length === 0 ? "empty"
                                    : tile.wins.length === 1 ? win.appName(tile.wins[0])
                                    : tile.wins.length + " windows"
                                color: Theme.Shizuku.fgDim
                                font.family: Theme.Fonts.family
                                font.pixelSize: Theme.Fonts.sizeSm
                                elide: Text.ElideRight
                                width: Math.min(implicitWidth, win.tileW - 40)
                            }
                        }
                    }
                }
            }

            // the window being dragged follows the pointer
            ClippingRectangle {
                id: ghost
                property var source: null
                visible: win.dragging !== null
                width: 140; height: 140 * win.monH / win.monW * 0.8
                radius: 8
                color: Theme.Shizuku.surfaceAlt
                border.width: 2
                border.color: Theme.Shizuku.peach
                z: 100
                ScreencopyView {
                    anchors.fill: parent
                    anchors.margins: 2
                    captureSource: ghost.source?.wayland ?? null
                    live: false
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 36
                opacity: 0.8 * win.intro
                text: "click  go      drag a window  move it      ←→↑↓  1-9  enter      esc  close"
                color: Theme.Shizuku.fgDim
                font.family: Theme.Fonts.family
                font.pixelSize: Theme.Fonts.sizeSm
                style: Text.Raised; styleColor: "#80000000"
            }
        }
    }
}
