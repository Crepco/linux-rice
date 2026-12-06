import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../" as Theme

// Three floating glass islands:
//   left   — Arch (app launcher) + workspaces
//   center — clock/date (media + calendar)
//   right  — cpu / mem + status cluster (control center) + power
Scope {
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: modelData

            anchors { top: true; left: true; right: true }
            implicitHeight: 46
            color: "transparent"

            WlrLayershell.namespace: "quickshell"
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            exclusionMode: ExclusionMode.Normal
            exclusiveZone: 46

            Island {
                anchors.left: parent.left
                anchors.leftMargin: 12
                RowLayout {
                    anchors.centerIn: parent
                    spacing: 10
                    ArchMenu {}
                    Workspaces {}
                }
            }

            Island {
                anchors.horizontalCenter: parent.horizontalCenter
                Clock { anchors.centerIn: parent }
            }

            Island {
                anchors.right: parent.right
                anchors.rightMargin: 12
                RowLayout {
                    anchors.centerIn: parent
                    spacing: 6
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
