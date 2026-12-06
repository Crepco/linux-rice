// Wallpaper picker — Super+Shift+W or `qs ipc call wallpaper toggle`.
// A carousel of wallpapers rises from the bottom; the focused one previews its
// generated palette (videos play live). Enter / click applies it, and the whole
// rice recolours to match.
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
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

            property real intro: 0
            Component.onCompleted: introAnim.start()
            NumberAnimation { id: introAnim; target: win; property: "intro"; from: 0; to: 1; duration: 380; easing.type: Easing.OutCubic }

            readonly property var sel: list.currentIndex >= 0 && list.currentIndex < root.walls.length ? root.walls[list.currentIndex] : null
            function apply(i) {
                const w = root.walls[i]
                if (!w) return
                Theme.Yoake.setWallpaper(w.path)
                root.close()
            }

            // backdrop
            Rectangle {
                anchors.fill: parent
                color: Theme.Yoake.alpha(Theme.Yoake.bg, 0.55 * win.intro)
                MouseArea { anchors.fill: parent; onClicked: root.close() }
            }

            Item {
                id: sheet
                anchors.left: parent.left; anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 470
                opacity: win.intro
                transform: Translate { y: (1 - win.intro) * 80 }

                // glass sheet behind the carousel
                Rectangle {
                    anchors.fill: parent
                    anchors.leftMargin: 12; anchors.rightMargin: 12; anchors.bottomMargin: 12
                    radius: 26
                    color: Theme.Yoake.alpha(Theme.Yoake.bg, 0.82)
                    border.width: 1
                    border.color: Theme.Yoake.alpha(Theme.Yoake.fg, 0.08)
                    MouseArea { anchors.fill: parent }   // don't close when clicking the sheet
                }

                // header
                RowLayout {
                    anchors.left: parent.left; anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 36; anchors.topMargin: 30
                    spacing: 12
                    Text { text: "\u{F0E09}"; color: Theme.Yoake.peach; font.family: Theme.Fonts.family; font.pixelSize: 20 }
                    Text { text: "Wallpapers"; color: Theme.Yoake.fg; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeXl; font.weight: Font.Bold }
                    Text { text: root.walls.length ? root.walls.length + "" : ""; color: Theme.Yoake.muted; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: "← →  browse     enter  apply     esc  close"
                        color: Theme.Yoake.muted
                        font.family: Theme.Fonts.family
                        font.pixelSize: Theme.Fonts.sizeSm
                    }
                    Rectangle {
                        implicitWidth: 30; implicitHeight: 30; radius: 9
                        color: fma.containsMouse ? Theme.Yoake.surface : Theme.Yoake.alpha(Theme.Yoake.fg, 0.06)
                        Text { anchors.centerIn: parent; text: "\u{F024B}"; color: Theme.Yoake.fgDim; font.family: Theme.Fonts.family; font.pixelSize: 15 }
                        MouseArea {
                            id: fma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: Quickshell.execDetached(["xdg-open", Quickshell.env("HOME") + "/Pictures/wallpapers"])
                        }
                    }
                }

                // carousel
                ListView {
                    id: list
                    anchors.left: parent.left; anchors.right: parent.right
                    anchors.leftMargin: 12; anchors.rightMargin: 12
                    y: 92
                    height: 250
                    orientation: ListView.Horizontal
                    spacing: 22
                    clip: true
                    model: root.walls
                    focus: true
                    highlightRangeMode: ListView.StrictlyEnforceRange
                    preferredHighlightBegin: width / 2 - 170
                    preferredHighlightEnd: width / 2 + 170
                    highlightMoveDuration: 280
                    keyNavigationWraps: true
                    // side padding so the first/last card can sit in the centre
                    header: Item { width: list.width / 2 - 170 - list.spacing; height: 1 }
                    footer: Item { width: list.width / 2 - 170 - list.spacing; height: 1 }

                    // open on the current wallpaper
                    onCountChanged: {
                        const i = root.walls.findIndex(w => w.path === Theme.Yoake.wallpaper)
                        if (i >= 0) positionViewAtIndex(i, ListView.Center), currentIndex = i
                    }

                    Keys.onEscapePressed: root.close()
                    Keys.onReturnPressed: win.apply(currentIndex)
                    Keys.onEnterPressed: win.apply(currentIndex)
                    Keys.onPressed: e => {
                        if (e.key === Qt.Key_H || e.key === Qt.Key_A) { decrementCurrentIndex(); e.accepted = true }
                        else if (e.key === Qt.Key_L || e.key === Qt.Key_D) { incrementCurrentIndex(); e.accepted = true }
                    }

                    // mouse wheel steps one card
                    WheelHandler {
                        onWheel: e => (e.angleDelta.y || e.angleDelta.x) > 0 ? list.decrementCurrentIndex() : list.incrementCurrentIndex()
                    }

                    delegate: Item {
                        id: card
                        required property var modelData
                        required property int index
                        readonly property bool isCur: ListView.isCurrentItem
                        readonly property bool isActive: modelData.path === Theme.Yoake.wallpaper
                        width: 340; height: list.height

                        // staggered rise on open
                        opacity: 0
                        Component.onCompleted: rise.start()
                        SequentialAnimation {
                            id: rise
                            PauseAnimation { duration: Math.min(Math.abs(card.index - list.currentIndex), 6) * 35 }
                            ParallelAnimation {
                                NumberAnimation { target: card; property: "opacity"; to: 1; duration: 260 }
                                NumberAnimation { target: lift; property: "y"; from: 40; to: 0; duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.3 }
                            }
                        }
                        transform: Translate { id: lift }

                        ClippingRectangle {
                            id: frame
                            anchors.centerIn: parent
                            width: 340; height: 192
                            radius: 18
                            color: Theme.Yoake.surface
                            scale: card.isCur ? 1.12 : 0.88
                            opacity: card.isCur ? 1 : 0.55
                            Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                            Behavior on opacity { NumberAnimation { duration: 200 } }

                            Image {
                                anchors.fill: parent
                                source: "file://" + card.modelData.thumb
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                            }
                            // focused video previews live (needs qt6-multimedia)
                            Loader {
                                anchors.fill: parent
                                active: card.isCur && card.modelData.kind !== "image"
                                sourceComponent: WallLayer {
                                    path: card.modelData.path
                                    kind: card.modelData.kind
                                    still: card.modelData.thumb
                                }
                            }

                            // kind badge
                            Rectangle {
                                visible: card.modelData.kind !== "image"
                                x: 10; y: 10
                                implicitWidth: badge.implicitWidth + 16; implicitHeight: 22; radius: 7
                                color: Theme.Yoake.alpha(Theme.Yoake.bg, 0.75)
                                Text {
                                    id: badge
                                    anchors.centerIn: parent
                                    text: card.modelData.kind === "video" ? "\u{F0567}  LIVE" : "GIF"
                                    color: Theme.Yoake.peach
                                    font.family: Theme.Fonts.family
                                    font.pixelSize: 10
                                    font.weight: Font.Bold
                                    font.letterSpacing: 1
                                }
                            }
                            // currently applied
                            Rectangle {
                                visible: card.isActive
                                anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 10
                                width: 24; height: 24; radius: 8
                                color: Theme.Yoake.peach
                                Text { anchors.centerIn: parent; text: "\u{F012C}"; color: Theme.Yoake.bg; font.family: Theme.Fonts.family; font.pixelSize: 15 }
                            }
                        }
                        // focus ring (drawn outside the clip)
                        Rectangle {
                            anchors.centerIn: frame
                            width: frame.width * frame.scale + 8; height: frame.height * frame.scale + 8
                            radius: frame.radius * frame.scale + 4
                            color: "transparent"
                            border.width: 2
                            border.color: Theme.Yoake.peach
                            opacity: card.isCur ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: 200 } }
                        }

                        MouseArea {
                            anchors.fill: frame
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: card.isCur ? win.apply(card.index) : (list.currentIndex = card.index)
                        }
                    }
                }

                // focused wallpaper: name + generated palette
                ColumnLayout {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 362
                    spacing: 12
                    visible: win.sel !== null

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: win.sel?.name ?? ""
                        color: Theme.Yoake.fg
                        font.family: Theme.Fonts.family
                        font.pixelSize: Theme.Fonts.sizeLg
                        font.weight: Font.DemiBold
                    }
                    Row {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 8
                        Repeater {
                            model: ["bg", "surface", "peach", "cream", "slateBlue", "fg"]
                            Rectangle {
                                required property string modelData
                                width: 34; height: 18; radius: 6
                                color: win.sel?.colors?.[modelData] ?? "transparent"
                                border.width: 1
                                border.color: Theme.Yoake.alpha(Theme.Yoake.fg, 0.15)
                                Behavior on color { ColorAnimation { duration: 220 } }
                            }
                        }
                    }
                }

                // first-run: generating thumbnails
                Column {
                    anchors.centerIn: list
                    visible: root.loading
                    spacing: 10
                    Text {
                        id: spin
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "\u{F0453}"; color: Theme.Yoake.peach; font.family: Theme.Fonts.family; font.pixelSize: 26
                        RotationAnimator on rotation { from: 0; to: 360; duration: 900; loops: Animation.Infinite; running: root.loading }
                    }
                    Text { text: "Preparing thumbnails…"; color: Theme.Yoake.muted; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm }
                }
                Text {
                    anchors.centerIn: list
                    visible: !root.loading && root.walls.length === 0
                    text: "Drop images, gifs or videos into ~/Pictures/wallpapers"
                    color: Theme.Yoake.muted
                    font.family: Theme.Fonts.family
                    font.pixelSize: Theme.Fonts.sizeMd
                }
            }
        }
    }
}
