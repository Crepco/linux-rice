import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../" as Theme
import "../controls"
import "../launcher"
import "../dashboard"

// Three dynamic islands. Click one and it morphs into its panel:
//   left   — Arch + workspaces   → app launcher
//   center — date / clock        → dashboard (hover: now playing + quick stats)
//   right  — wifi / bluetooth / battery icons (click → the center's Controls tab)
// The window covers the screen but only takes input on the islands, except
// while one is open — then a click anywhere else closes it.
// (Frame.qml / Drawer.qml hold the alternative Caelestia-style frame, unused.)
Scope {
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: modelData

            readonly property string which: Theme.Controls.open
            readonly property bool here: Theme.Controls.screen === "" || Theme.Controls.screen === modelData.name
            readonly property bool anyOpen: here && (which === "clock" || which === "launcher")

            anchors { top: true; left: true; right: true }
            implicitHeight: modelData.height
            color: "transparent"

            WlrLayershell.namespace: "quickshell"
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.keyboardFocus: !anyOpen ? WlrKeyboardFocus.None
                : which === "launcher" ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
            exclusionMode: ExclusionMode.Normal
            exclusiveZone: 38

            mask: Region {
                item: win.anyOpen ? catcher : null
                Region { item: left }
                Region { item: center }
                Region { item: right }
            }

            Item {
                id: catcher
                anchors.fill: parent
                focus: true
                Keys.onEscapePressed: Theme.Controls.page !== "main"
                    ? Theme.Controls.go("main") : Theme.Controls.close()
                MouseArea { anchors.fill: parent; enabled: win.anyOpen; onClicked: Theme.Controls.close() }
            }
            onAnyOpenChanged: if (anyOpen && which !== "launcher") Qt.callLater(() => catcher.forceActiveFocus())

            Island {
                id: left
                side: -1
                flush: true
                anchors.left: parent.left
                expanded: win.here && win.which === "launcher"
                expandedWidth: 640
                panel: Component { LauncherView {} }
                RowLayout {
                    height: 34
                    spacing: 6
                    ArchMenu {}
                    Workspaces {}
                }
            }

            Island {
                id: center
                side: 0
                anchors.horizontalCenter: parent.horizontalCenter
                expanded: win.here && win.which === "clock"
                // the Controls tab is a compact settings sheet; the rest need the room
                expandedWidth: Theme.Controls.dashTab === 3 ? 460 : 940
                panel: Component { Dashboard {} }
                peek: Component { Peek {} }      // hover: now playing + quick stats
                Item {
                    implicitWidth: clock.implicitWidth
                    height: 34
                    Clock { id: clock; anchors.verticalCenter: parent.verticalCenter }
                }
            }

            Island {
                id: right
                side: 1
                flush: true
                anchors.right: parent.right
                RowLayout {
                    height: 34
                    spacing: 0
                    Status {}
                }
            }

            component Separator: Rectangle {
                Layout.preferredWidth: 1
                Layout.preferredHeight: 16
                Layout.alignment: Qt.AlignVCenter
                color: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.18)
            }
        }
    }
}
