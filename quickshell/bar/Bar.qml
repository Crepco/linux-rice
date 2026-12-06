import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../" as Theme
import "../controls"
import "../launcher"

// Three dynamic islands. Click one and it morphs into its panel:
//   left   — Arch + workspaces   → app launcher
//   center — date / clock        → media + calendar
//   right  — cpu/mem + status    → control center (Wi-Fi / Bluetooth / displays)
// The window covers the screen but only takes input on the islands, except
// while one is open — then a click anywhere else closes it.
Scope {
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: modelData

            readonly property string which: Theme.Controls.open
            readonly property bool here: Theme.Controls.screen === "" || Theme.Controls.screen === modelData.name
            readonly property bool anyOpen: here && (which === "cc" || which === "monitors"
                                                    || which === "clock" || which === "launcher")

            anchors { top: true; left: true; right: true }
            implicitHeight: modelData.height
            color: "transparent"

            WlrLayershell.namespace: "quickshell"
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.keyboardFocus: !anyOpen ? WlrKeyboardFocus.None
                : which === "launcher" ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
            exclusionMode: ExclusionMode.Normal
            exclusiveZone: 46

            mask: Region {
                item: win.anyOpen ? catcher : null
                Region { item: left }
                Region { item: center }
                Region { item: right }
            }

            // click-away + Esc
            Item {
                id: catcher
                anchors.fill: parent
                focus: true
                Keys.onEscapePressed: Theme.Controls.open === "cc" && Theme.Controls.page !== "main"
                    ? Theme.Controls.go("main") : Theme.Controls.close()
                MouseArea { anchors.fill: parent; enabled: win.anyOpen; onClicked: Theme.Controls.close() }
            }
            onAnyOpenChanged: if (anyOpen && which !== "launcher") Qt.callLater(() => catcher.forceActiveFocus())

            Island {
                id: left
                side: -1
                anchors.left: parent.left
                anchors.leftMargin: 12
                expanded: win.here && win.which === "launcher"
                expandedWidth: 640
                panel: Component { LauncherView {} }
                RowLayout {
                    height: 34
                    spacing: 10
                    ArchMenu {}
                    Workspaces {}
                    Item { implicitWidth: 2 }   // breathing room after the dots
                }
            }

            Island {
                id: center
                side: 0
                anchors.horizontalCenter: parent.horizontalCenter
                expanded: win.here && win.which === "clock"
                expandedWidth: 580
                panel: Component { ClockPanel {} }
                Item {
                    implicitWidth: clock.implicitWidth
                    height: 34
                    Clock { id: clock; anchors.verticalCenter: parent.verticalCenter }
                }
            }

            Island {
                id: right
                side: 1
                anchors.right: parent.right
                anchors.rightMargin: 12
                expanded: win.here && (win.which === "cc" || win.which === "monitors")
                expandedWidth: win.which === "monitors" ? 360 : 412
                panel: win.which === "monitors" ? monitorsC : ccC
                Component { id: ccC; ControlCenter {} }
                Component { id: monitorsC; MonitorsPanel {} }
                RowLayout {
                    height: 34
                    spacing: 6
                    Item { implicitWidth: 2 }   // leading room before the cpu text
                    Cpu {}
                    Mem {}
                    Separator {}
                    Status {}
                    PowerButton {}
                }
            }

            component Separator: Rectangle {
                Layout.preferredWidth: 1
                Layout.preferredHeight: 16
                Layout.alignment: Qt.AlignVCenter
                color: Theme.Yoake.alpha(Theme.Yoake.peach, 0.18)
            }
        }
    }
}
