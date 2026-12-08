// Settings window — Super+I, the Controls tab, or `qs ipc call settings toggle`.
// A normal floating window, so files can be dragged onto it and Super+W closes it.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../" as Theme
import "../controls"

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
        { id: "wallpapers", name: "Wallpapers", icon: "\u{F02E9}" },
        { id: "appearance", name: "Appearance", icon: "\u{F03D8}" },
        { id: "look",       name: "Windows",    icon: "\u{F05B2}" },
        { id: "sound",      name: "Sound",      icon: "\u{F057E}" },
        { id: "network",    name: "Network",    icon: "\u{F05A9}" },
        { id: "input",      name: "Mouse & keys", icon: "\u{F037D}" },
        { id: "keys",       name: "Keybinds",   icon: "\u{F030C}" },
        { id: "apps",       name: "Apps",       icon: "\u{F003B}" },
        { id: "battery",    name: "Battery",    icon: "\u{F0079}" },
        { id: "displays",   name: "Displays",   icon: "\u{F0379}" },
        { id: "idle",       name: "Lock & sleep", icon: "\u{F04B2}" },
        { id: "about",      name: "About",      icon: "\u{F02FD}" }
    ]

    LazyLoader {
        active: root.open
        FloatingWindow {
            id: win
            title: "Shizuku Settings"
            implicitWidth: 980
            implicitHeight: 700
            minimumSize: Qt.size(820, 620)
            color: Theme.Shizuku.bg
            onClosed: root.open = false

            Item {
                anchors.fill: parent
                focus: true
                Keys.onEscapePressed: root.open = false

                RowLayout {
                    anchors.fill: parent
                    spacing: 0

                    // ── sidebar ──
                    Rectangle {
                        Layout.preferredWidth: 200
                        Layout.fillHeight: true
                        color: Theme.Shizuku.surfaceAlt
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 3
                            Text {
                                Layout.margins: 8
                                Layout.bottomMargin: 8
                                text: "Shizuku"
                                color: Theme.Shizuku.peach
                                font.family: Theme.Fonts.family
                                font.pixelSize: 22
                                font.weight: Font.Bold
                            }
                            Repeater {
                                model: root.pages
                                Rectangle {
                                    id: nav
                                    required property var modelData
                                    readonly property bool current: root.page === modelData.id
                                    Layout.fillWidth: true
                                    implicitHeight: 38
                                    radius: 10
                                    color: current ? Theme.Shizuku.peach : navMa.containsMouse ? Theme.Shizuku.surface : "transparent"
                                    Behavior on color { ColorAnimation { duration: 140 } }
                                    Row {
                                        anchors.verticalCenter: parent.verticalCenter
                                        x: 12
                                        spacing: 12
                                        Text { text: nav.modelData.icon; color: nav.current ? Theme.Shizuku.bg : Theme.Shizuku.peach; font.family: Theme.Fonts.family; font.pixelSize: 17 }
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: nav.modelData.name
                                            color: nav.current ? Theme.Shizuku.bg : Theme.Shizuku.fg
                                            font.family: Theme.Fonts.family
                                            font.pixelSize: Theme.Fonts.sizeMd
                                            font.weight: nav.current ? Font.DemiBold : Font.Normal
                                        }
                                    }
                                    MouseArea { id: navMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.page = nav.modelData.id }
                                }
                            }
                            Item { Layout.fillHeight: true }
                        }
                    }

                    // ── page ──
                    Loader {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.margins: 22
                        sourceComponent: ({ appearance: appearanceC, look: lookC, sound: soundC, network: networkC,
                                            input: inputC, keys: keysC, apps: appsC, battery: batteryC,
                                            displays: displaysC, idle: idleC, about: aboutC })[root.page] ?? wallpapersC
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
                Flickable {
                    contentHeight: panel.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    MonitorsPanel { id: panel; width: Math.min(parent.width, 520) }
                }
            }
        }
    }
}
