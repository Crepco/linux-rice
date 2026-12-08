// Settings window — Super+I, the Controls tab, or `qs ipc call settings toggle`.
// A normal floating window, so files can be dragged onto it and Super+W closes it.
// Glass panel over the blurred wallpaper; the sidebar wears the wallpaper as a
// slanted banner (the picker's slant) with the lock screen's pentagon avatar,
// and a slanted peach marker slides between pages like the bar's workspaces.
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import "../" as Theme
import "../controls"
import "../lock" as Lock

Scope {
    id: root
    property bool open: false
    property string page: "wallpapers"

    IpcHandler {
        target: "settings"
        function toggle(): void { root.open = !root.open }
        function open(page: string): void { if (page) root.page = page; root.open = true }
        function close(): void { root.open = false }
    }

    readonly property var pages: [
        { id: "wallpapers", name: "Wallpapers", icon: "\u{F02E9}", group: "Look" },
        { id: "appearance", name: "Appearance", icon: "\u{F03D8}", group: "Look" },
        { id: "look",       name: "Windows",    icon: "\u{F05B2}", group: "Look" },
        { id: "sound",      name: "Sound",      icon: "\u{F057E}", group: "System" },
        { id: "network",    name: "Network",    icon: "\u{F05A9}", group: "System" },
        { id: "input",      name: "Mouse & keys", icon: "\u{F037D}", group: "System" },
        { id: "keys",       name: "Keybinds",   icon: "\u{F030C}", group: "System" },
        { id: "apps",       name: "Apps",       icon: "\u{F003B}", group: "System" },
        { id: "battery",    name: "Battery",    icon: "\u{F0079}", group: "Power" },
        { id: "displays",   name: "Displays",   icon: "\u{F0379}", group: "Power" },
        { id: "idle",       name: "Lock & sleep", icon: "\u{F04B2}", group: "Power" },
        { id: "about",      name: "About",      icon: "\u{F02FD}", group: "Power" }
    ]
    readonly property var current: pages.find(p => p.id === page) ?? pages[0]
    readonly property real slant: 0.32     // same lean as the wallpaper picker

    LazyLoader {
        active: root.open
        FloatingWindow {
            id: win
            title: "Shizuku Settings"
            implicitWidth: 1000
            implicitHeight: 700
            minimumSize: Qt.size(840, 620)
            color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.84)
            onClosed: root.open = false

            Item {
                anchors.fill: parent
                focus: true
                Keys.onEscapePressed: root.open = false
                // Ctrl+Tab / Ctrl+Shift+Tab walk the pages
                Keys.onPressed: e => {
                    if (e.key === Qt.Key_Tab && (e.modifiers & Qt.ControlModifier) || e.key === Qt.Key_Backtab) {
                        const i = root.pages.indexOf(root.current)
                        const d = e.key === Qt.Key_Backtab || (e.modifiers & Qt.ShiftModifier) ? -1 : 1
                        root.page = root.pages[(i + d + root.pages.length) % root.pages.length].id
                        e.accepted = true
                    }
                }

                // ── sidebar ──
                Rectangle {
                    id: side
                    width: 230
                    anchors { top: parent.top; bottom: parent.bottom; left: parent.left }
                    color: Theme.Shizuku.alpha(Theme.Shizuku.surfaceAlt, 0.55)

                    // hairline between sidebar and page
                    Rectangle { anchors { right: parent.right; top: parent.top; bottom: parent.bottom } width: 1; color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.06) }

                    // hero: the wallpaper, leaning like the picker's cards
                    Item {
                        id: hero
                        x: 22; y: 16
                        width: parent.width - 40
                        height: 96
                        Item {
                            anchors.fill: parent
                            clip: true
                            transform: Matrix4x4 {
                                matrix: Qt.matrix4x4(1, -root.slant * 0.35, 0, root.slant * 0.35 * hero.height / 2,
                                                     0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)
                            }
                            Image {
                                x: -20; width: parent.width + 40; height: parent.height
                                source: "file://" + Theme.Shizuku.wallStill
                                fillMode: Image.PreserveAspectCrop
                                sourceSize.width: 480
                                asynchronous: true
                            }
                            // fade into the sidebar so the name sits on calm colour
                            Rectangle {
                                anchors.fill: parent
                                gradient: Gradient {
                                    GradientStop { position: 0.35; color: "transparent" }
                                    GradientStop { position: 1.0; color: Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.85) }
                                }
                            }
                            Rectangle { anchors.fill: parent; color: "transparent"; border.width: 1; border.color: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.35) }
                        }
                    }

                    // pentagon avatar overlapping the banner, then the name
                    Item {
                        id: avatar
                        x: 22; y: hero.y + hero.height - 34
                        width: 58; height: 58
                        Image { id: face; source: "file://" + Quickshell.env("HOME") + "/.face"; visible: false; asynchronous: true }
                        Image {
                            id: avatarImg
                            anchors.fill: parent
                            source: face.status === Image.Ready ? face.source : "file://" + Theme.Shizuku.wallStill
                            fillMode: Image.PreserveAspectCrop
                            sourceSize.width: 160
                            visible: false
                        }
                        Lock.Pentagon { id: mask; anchors.fill: parent; fill: "black"; corner: 10; layer.enabled: true; visible: false }
                        MultiEffect {
                            anchors.fill: parent
                            source: avatarImg
                            maskEnabled: true
                            maskSource: mask
                            maskThresholdMin: 0.5
                            maskSpreadAtMin: 1.0
                        }
                        Lock.Pentagon { anchors.fill: parent; fill: "transparent"; corner: 10; stroke: Theme.Shizuku.peach; strokeW: 2 }
                    }
                    Column {
                        id: nameCol
                        anchors { left: avatar.right; leftMargin: 10; right: parent.right; rightMargin: 14 }
                        y: hero.y + hero.height + 2
                        spacing: -2
                        Text {
                            text: "Shizuku"
                            color: Theme.Shizuku.fg
                            font.family: Theme.Fonts.family
                            font.pixelSize: 21
                            font.weight: Font.Black
                        }
                        Text {
                            width: parent.width
                            text: Quickshell.env("USER") + " · settings"
                            color: Theme.Shizuku.muted
                            font.family: Theme.Fonts.family
                            font.pixelSize: Theme.Fonts.sizeSm
                            elide: Text.ElideRight
                        }
                    }

                    // nav
                    Flickable {
                        id: navFlick
                        anchors { top: nameCol.bottom; topMargin: 14; left: parent.left; right: parent.right; bottom: swatchRow.top; bottomMargin: 10 }
                        contentHeight: nav.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        Item {
                            id: nav
                            width: navFlick.width
                            implicitHeight: navCol.implicitHeight

                            // the sliding slanted marker behind the current item
                            Item {
                                id: marker
                                readonly property Item target: navRep.count, navRep.itemAt(root.pages.indexOf(root.current))
                                x: 14; width: nav.width - 28; height: 36
                                y: target ? target.y + target.height - 36 : 0
                                Behavior on y { NumberAnimation { duration: 280; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
                                Rectangle {
                                    anchors.fill: parent
                                    radius: 6
                                    antialiasing: true
                                    color: Theme.Shizuku.peach
                                    transform: Matrix4x4 {
                                        matrix: Qt.matrix4x4(1, -root.slant * 0.5, 0, root.slant * 0.5 * 18,
                                                             0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)
                                    }
                                }
                            }

                            Column {
                                id: navCol
                                width: parent.width
                                Repeater {
                                    id: navRep
                                    model: root.pages
                                    Item {
                                        id: item
                                        required property var modelData
                                        required property int index
                                        readonly property bool here: root.page === modelData.id
                                        readonly property bool firstOfGroup: index === 0 || root.pages[index - 1].group !== modelData.group
                                        width: navCol.width
                                        height: 36 + (firstOfGroup && index > 0 ? 16 : 0)

                                        // a tiny group label between groups
                                        Text {
                                            visible: item.firstOfGroup && item.index > 0
                                            x: 28; y: 2
                                            text: item.modelData.group.toUpperCase()
                                            color: Theme.Shizuku.alpha(Theme.Shizuku.muted, 0.8)
                                            font.family: Theme.Fonts.family
                                            font.pixelSize: 9
                                            font.weight: Font.Black
                                            font.letterSpacing: 1.6
                                        }
                                        Item {
                                            anchors.bottom: parent.bottom
                                            width: parent.width; height: 36
                                            Rectangle {
                                                anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                                                radius: 8
                                                visible: !item.here
                                                color: Theme.Shizuku.alpha(Theme.Shizuku.fg, ima.containsMouse ? 0.06 : 0)
                                                Behavior on color { ColorAnimation { duration: 120 } }
                                            }
                                            Text {
                                                x: 28
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: item.modelData.icon
                                                color: item.here ? Theme.Shizuku.bg : Theme.Shizuku.peach
                                                font.family: Theme.Fonts.mono
                                                font.pixelSize: 16
                                                Behavior on color { ColorAnimation { duration: 160 } }
                                            }
                                            Text {
                                                x: 56
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: item.modelData.name
                                                color: item.here ? Theme.Shizuku.bg : Theme.Shizuku.fg
                                                font.family: Theme.Fonts.family
                                                font.pixelSize: Theme.Fonts.sizeMd
                                                font.weight: item.here ? Font.ExtraBold : Font.DemiBold
                                                Behavior on color { ColorAnimation { duration: 160 } }
                                            }
                                            MouseArea { id: ima; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.page = item.modelData.id }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // the palette, in the picker's slanted swatches; click for Appearance
                    Row {
                        id: swatchRow
                        anchors { bottom: parent.bottom; bottomMargin: 18; horizontalCenter: parent.horizontalCenter }
                        spacing: 5
                        Repeater {
                            model: ["bg", "surface", "peach", "cream", "slateBlue", "mauve", "sage", "fg"]
                            Rectangle {
                                required property string modelData
                                width: 20; height: 12
                                color: Theme.Shizuku[modelData]
                                border.width: modelData === "bg" ? 1 : 0
                                border.color: Theme.Shizuku.borderMid
                                antialiasing: true
                                transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -root.slant, 0, root.slant * 6, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
                                Behavior on color { ColorAnimation { duration: 300 } }
                            }
                        }
                    }
                    MouseArea { anchors.fill: swatchRow; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: root.page = "appearance" }
                }

                // ── page ──
                Item {
                    id: pageArea
                    anchors { top: parent.top; bottom: parent.bottom; left: side.right; right: parent.right }
                    clip: true

                    // the page's icon, huge and faint, tucked into the corner
                    Text {
                        anchors { right: parent.right; top: parent.top; rightMargin: -24; topMargin: -38 }
                        text: root.current.icon
                        color: Theme.Shizuku.peach
                        opacity: 0.06
                        rotation: -12
                        font.family: Theme.Fonts.mono
                        font.pixelSize: 210
                    }

                    Loader {
                        id: loader
                        anchors { fill: parent; leftMargin: 30; rightMargin: 30; topMargin: 26; bottomMargin: 20 }
                        sourceComponent: ({ appearance: appearanceC, look: lookC, sound: soundC, network: networkC,
                                            input: inputC, keys: keysC, apps: appsC, battery: batteryC,
                                            displays: displaysC, idle: idleC, about: aboutC })[root.page] ?? wallpapersC
                        // each page rises in
                        onLoaded: { item.opacity = 0; rise.restart() }
                        ParallelAnimation {
                            id: rise
                            NumberAnimation { target: loader.item; property: "opacity"; from: 0; to: 1; duration: 220; easing.type: Easing.OutCubic }
                            NumberAnimation { target: loader; property: "anchors.topMargin"; from: 40; to: 26; duration: 300; easing.type: Easing.OutCubic }
                        }
                    }
                }
            }

            Component { id: wallpapersC; WallpapersPage {} }
            Component { id: appearanceC; AppearancePage {} }
            Component { id: keysC; KeybindsPage {} }
            Component { id: lookC; LookPage {} }
            Component { id: soundC; SoundPage {} }
            Component { id: networkC; NetworkPage {} }
            Component { id: inputC; InputPage {} }
            Component { id: appsC; AppsPage {} }
            Component { id: batteryC; BatteryPage {} }
            Component { id: idleC; IdlePage {} }
            Component { id: aboutC; AboutPage {} }
            Component {
                id: displaysC
                ColumnLayout {
                    spacing: 14
                    PageTitle { Layout.fillWidth: true; title: "Displays"; subtitle: "Rotation, refresh rate and size. Changes ask before they stick." }
                    Flickable {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        contentHeight: panel.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        MonitorsPanel { id: panel; width: Math.min(parent.width, 560); showBack: false }
                    }
                }
            }
        }
    }
}
