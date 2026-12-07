// Wallpaper picker — Super+Shift+W or `qs ipc call wallpaper toggle`.
// Slanted parallelogram cards float over the desktop: the focused wallpaper is
// big in the middle (videos play live), neighbours shrink and stack outwards.
// ← → / wheel to browse, Enter / click to apply, Esc to close.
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
    property var walls: []
    property bool loading: false

    function toggle() { open ? close() : show() }
    function show() { open = true; refresh() }
    function close() { open = false }
    function refresh() { loading = walls.length === 0; lister.running = true }

    IpcHandler {
        target: "wallpaper"
        function toggle(): void { root.toggle() }
        function set(path: string): void { Theme.Yoake.setWallpaper(path) }
    }

    Process {
        id: lister
        command: [Quickshell.env("HOME") + "/.config/quickshell/scripts/wallpaper.py", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.walls = JSON.parse(text) } catch (e) { console.warn("wallpaper list:", e) }
                root.loading = false
            }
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
            WlrLayershell.namespace: "quickshell-picker"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            color: "transparent"

            // ── geometry ──
            readonly property real slant: 0.32          // horizontal shift per unit of height
            readonly property real bigW: Math.min(width * 0.42, 820)
            readonly property real bigH: bigW * 0.5
            readonly property real sideW: bigW * 0.42
            readonly property real sideH: bigH * 0.62
            readonly property real cy: height * 0.5

            property int cur: 0
            readonly property int n: root.walls.length
            readonly property var sel: cur >= 0 && cur < n ? root.walls[cur] : null

            function step(d) { if (n) cur = (cur + d + n) % n }
            function apply() {
                if (!sel) return
                Theme.Yoake.setWallpaper(sel.path)
                root.close()
            }

            // open on the current wallpaper
            Connections {
                target: root
                function onWallsChanged() {
                    const i = root.walls.findIndex(w => w.path === Theme.Yoake.wallpaper)
                    win.cur = Math.max(0, i)
                }
            }
            Component.onCompleted: {
                const i = root.walls.findIndex(w => w.path === Theme.Yoake.wallpaper)
                cur = Math.max(0, i)
                introAnim.start()
            }

            property real intro: 0
            NumberAnimation { id: introAnim; target: win; property: "intro"; from: 0; to: 1; duration: 420; easing.type: Easing.OutCubic }

            // soft dim so the cards read over any wallpaper
            Rectangle {
                anchors.fill: parent
                color: Theme.Yoake.alpha(Theme.Yoake.bg, 0.5 * win.intro)
            }
            MouseArea { anchors.fill: parent; onClicked: root.close() }

            Item {
                id: keys
                anchors.fill: parent
                focus: true
                Keys.onPressed: e => {
                    switch (e.key) {
                    case Qt.Key_Left: case Qt.Key_H: case Qt.Key_A: win.step(-1); break
                    case Qt.Key_Right: case Qt.Key_L: case Qt.Key_D: win.step(1); break
                    case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space: win.apply(); break
                    case Qt.Key_Escape: root.close(); break
                    default: return
                    }
                    e.accepted = true
                }
                WheelHandler {
                    property real acc: 0
                    onWheel: e => {
                        acc += e.angleDelta.y || -e.angleDelta.x
                        if (Math.abs(acc) >= 120) { win.step(acc > 0 ? -1 : 1); acc = 0 }
                    }
                }
            }

            // ── cards ──
            Repeater {
                model: root.walls
                delegate: Item {
                    id: card
                    required property var modelData
                    required property int index

                    // signed distance from the focused card (wraps so the carousel loops)
                    readonly property int d: {
                        let v = index - win.cur
                        if (win.n > 2) {
                            if (v > win.n / 2) v -= win.n
                            else if (v < -win.n / 2) v += win.n
                        }
                        return v
                    }
                    readonly property int ad: Math.abs(d)
                    readonly property bool isCur: d === 0

                    // size: big in the middle, shrinking outwards
                    readonly property real tw: isCur ? win.bigW : win.sideW * Math.pow(0.86, ad - 1)
                    readonly property real th: isCur ? win.bigH : win.sideH * Math.pow(0.86, ad - 1)
                    // centre x: neighbours tuck in beside the big card, overlapping a little
                    readonly property real tcx: {
                        if (isCur) return win.width / 2
                        let off = win.bigW / 2 + win.sideW / 2 + 18
                        for (let k = 1; k < ad; k++) off += win.sideW * Math.pow(0.86, k - 1) * 0.6
                        return win.width / 2 + Math.sign(d) * off
                    }

                    width: tw; height: th
                    x: tcx - width / 2
                    y: win.cy - height / 2 + (1 - win.intro) * 60 * (1 + ad * 0.4)
                    z: 100 - ad
                    visible: ad <= 4
                    opacity: (ad <= 3 ? (isCur ? 1 : 0.92 - ad * 0.12) : 0) * win.intro

                    Behavior on width   { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                    Behavior on height  { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                    Behavior on x       { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                    Behavior on opacity { NumberAnimation { duration: 240 } }

                    // slanted frame: the parallelogram is a sheared, clipped item; the
                    // picture inside is sheared back so it isn't distorted
                    Item {
                        id: frame
                        anchors.fill: parent
                        clip: true
                        transform: Matrix4x4 {
                            matrix: Qt.matrix4x4(1, -win.slant, 0, win.slant * card.height / 2,
                                                 0, 1, 0, 0,
                                                 0, 0, 1, 0,
                                                 0, 0, 0, 1)
                        }

                        Item {
                            // wide enough to cover the sheared corners
                            x: -win.slant * card.height / 2
                            width: card.width + win.slant * card.height
                            height: card.height
                            transform: Matrix4x4 {
                                matrix: Qt.matrix4x4(1, win.slant, 0, -win.slant * card.height / 2,
                                                     0, 1, 0, 0,
                                                     0, 0, 1, 0,
                                                     0, 0, 0, 1)
                            }

                            Rectangle { anchors.fill: parent; color: Theme.Yoake.surface }
                            Image {
                                anchors.fill: parent
                                source: "file://" + card.modelData.thumb
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                sourceSize.width: 512
                            }
                            // the focused video previews live (needs qt6-multimedia)
                            Loader {
                                anchors.fill: parent
                                active: card.isCur && card.modelData.kind !== "image"
                                sourceComponent: WallLayer {
                                    path: card.modelData.path
                                    kind: card.modelData.kind
                                    still: card.modelData.thumb
                                }
                            }
                            // darken the side cards a touch
                            Rectangle {
                                anchors.fill: parent
                                color: "black"
                                opacity: card.isCur ? 0 : 0.28
                                Behavior on opacity { NumberAnimation { duration: 240 } }
                            }
                        }

                        // accent edge on the focused card
                        Rectangle {
                            anchors.fill: parent
                            color: "transparent"
                            border.width: card.isCur ? 2 : 0
                            border.color: Theme.Yoake.peach
                        }
                    }

                    // badges (upright, sit inside the slant)
                    Row {
                        x: win.slant * card.height / 2 + 14
                        y: 14
                        spacing: 6
                        visible: card.isCur
                        Rectangle {
                            visible: card.modelData.kind !== "image"
                            implicitWidth: badge.implicitWidth + 14; implicitHeight: 20; radius: 6
                            color: Theme.Yoake.alpha(Theme.Yoake.bg, 0.75)
                            Text {
                                id: badge
                                anchors.centerIn: parent
                                text: card.modelData.kind === "video" ? "LIVE" : "GIF"
                                color: Theme.Yoake.peach
                                font.family: Theme.Fonts.family
                                font.pixelSize: 10
                                font.weight: Font.Bold
                                font.letterSpacing: 1.5
                            }
                        }
                        Rectangle {
                            visible: card.modelData.path === Theme.Yoake.wallpaper
                            implicitWidth: cur.implicitWidth + 14; implicitHeight: 20; radius: 6
                            color: Theme.Yoake.peach
                            Text {
                                id: cur
                                anchors.centerIn: parent
                                text: "CURRENT"
                                color: Theme.Yoake.bg
                                font.family: Theme.Fonts.family
                                font.pixelSize: 10
                                font.weight: Font.Bold
                                font.letterSpacing: 1.5
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: card.isCur ? win.apply() : (win.cur = card.index)
                    }
                }
            }

            // ── caption under the focused card: name + generated palette ──
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                y: win.cy + win.bigH / 2 + 26
                spacing: 10
                opacity: win.intro
                visible: win.sel !== null

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: win.sel?.name ?? ""
                    color: Theme.Yoake.fg
                    font.family: Theme.Fonts.family
                    font.pixelSize: Theme.Fonts.sizeLg
                    font.weight: Font.DemiBold
                    style: Text.Raised; styleColor: "#80000000"
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 6
                    Repeater {
                        model: ["bg", "surface", "peach", "cream", "slateBlue", "fg"]
                        Rectangle {
                            required property string modelData
                            width: 26; height: 12
                            color: win.sel?.colors?.[modelData] ?? "transparent"
                            // little slanted swatches to match the cards
                            transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -win.slant, 0, win.slant * 6, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
                            Behavior on color { ColorAnimation { duration: 220 } }
                        }
                    }
                }
            }

            // hints
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 36
                opacity: 0.8 * win.intro
                text: "←  →  browse      enter  apply      esc  close"
                color: Theme.Yoake.fgDim
                font.family: Theme.Fonts.family
                font.pixelSize: Theme.Fonts.sizeSm
                style: Text.Raised; styleColor: "#80000000"
            }

            // first run: generating thumbnails
            Text {
                anchors.centerIn: parent
                visible: root.loading
                text: "Preparing thumbnails…"
                color: Theme.Yoake.fg
                font.family: Theme.Fonts.family
                font.pixelSize: Theme.Fonts.sizeMd
            }
            Text {
                anchors.centerIn: parent
                visible: !root.loading && root.walls.length === 0
                text: "Drop images, gifs or videos into ~/Pictures/wallpapers"
                color: Theme.Yoake.fg
                font.family: Theme.Fonts.family
                font.pixelSize: Theme.Fonts.sizeMd
            }
        }
    }
}
