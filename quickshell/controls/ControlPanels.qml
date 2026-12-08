// Host for the bar popups. Controls.open picks which:
//   cc       → control center (quick tiles, sliders, Wi-Fi / Bluetooth pages), top-right
//   monitors → display settings, top-right
//   clock    → media + calendar, centered under the bar
//   power    → centered power menu over a dimmed backdrop
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../" as Theme

Scope {
    id: root

    // Scriptable: qs ipc call controls toggle <cc|wifi|bluetooth|clock|power|monitors>
    IpcHandler {
        target: "controls"
        function toggle(name: string): void { Theme.Controls.toggle(name) }
        function open(name: string): void { Theme.Controls.show(name) }
        function close(): void { Theme.Controls.close() }
        function silent(on: bool): void { Theme.Controls.dnd = on }
    }

    // qs ipc call theme <toggle|dark|light>
    IpcHandler {
        target: "theme"
        function toggle(): void { Theme.Shizuku.setMode("toggle") }
        function dark(): void { Theme.Shizuku.setMode("dark") }
        function light(): void { Theme.Shizuku.setMode("light") }
    }

    LazyLoader {
        // Only the power menu still uses a separate overlay — everything else
        // morphs out of its bar island (see bar/Island.qml).
        active: Theme.Controls.open === "power"

        PanelWindow {
            id: panelWin
            screen: Quickshell.screens[0]
            anchors { top: true; left: true; right: true; bottom: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "quickshell"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: isPower
                ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand

            readonly property string which: Theme.Controls.open
            readonly property bool isPower: which === "power"
            readonly property bool isClock: which === "clock"
            readonly property bool centered: isPower || isClock

            // Click-away + Escape to dismiss (also dims the screen for power)
            Item {
                anchors.fill: parent
                focus: true
                Keys.onEscapePressed: Theme.Controls.page !== "main" && Theme.Controls.open === "cc"
                    ? Theme.Controls.go("main") : Theme.Controls.close()
                Component.onCompleted: Qt.callLater(forceActiveFocus)

                Rectangle {
                    anchors.fill: parent
                    color: Qt.rgba(0, 0, 0, 0.45)
                    opacity: panelWin.isPower ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                }
                MouseArea { anchors.fill: parent; onClicked: Theme.Controls.close() }
            }

            Rectangle {
                id: card
                anchors.top: panelWin.isPower ? undefined : parent.top
                anchors.topMargin: 52
                anchors.right: !panelWin.centered ? parent.right : undefined
                anchors.rightMargin: 12
                anchors.horizontalCenter: panelWin.centered ? parent.horizontalCenter : undefined
                anchors.verticalCenter: panelWin.isPower ? parent.verticalCenter : undefined

                width: panelWin.centered ? content.implicitWidth + 40
                     : panelWin.which === "cc" ? 404 : 340
                implicitHeight: content.implicitHeight + 32
                radius: panelWin.isPower ? Theme.Shizuku.radiusXl + 4 : Theme.Shizuku.radiusXl
                color: Theme.Shizuku.alpha(Theme.Shizuku.bg, panelWin.isPower ? 0.94 : 0.86)
                border.color: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.28)
                border.width: 1
                clip: true

                // soft inner highlight on the top edge — glassy feel
                Rectangle {
                    anchors.top: parent.top
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width - parent.radius * 2
                    height: 1
                    color: Theme.Shizuku.alpha(Theme.Shizuku.cream, 0.18)
                }

                // open animation: drop + fade
                transform: Translate { id: drop; y: 0 }
                Component.onCompleted: openAnim.restart()
                Connections {
                    target: Theme.Controls
                    function onOpenChanged() { if (Theme.Controls.open !== "") openAnim.restart() }
                }
                ParallelAnimation {
                    id: openAnim
                    NumberAnimation { target: drop; property: "y"; from: panelWin.isPower ? 16 : -14; to: 0; duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
                    NumberAnimation { target: card; property: "opacity"; from: 0; to: 1; duration: 180 }
                }

                // swallow clicks so they don't reach the dismiss catcher
                MouseArea { anchors.fill: parent }

                Loader {
                    id: content
                    anchors.left: parent.left
                    anchors.right: panelWin.centered ? undefined : parent.right
                    anchors.top: parent.top
                    anchors.margins: panelWin.centered ? 20 : 16
                    sourceComponent: {
                        switch (panelWin.which) {
                            case "cc":       return ccC
                            case "monitors": return monitorsC
                            case "power":    return powerC
                            case "clock":    return clockC
                            default:         return null
                        }
                    }
                }
            }

            Component { id: ccC;       ControlCenter {} }
            Component { id: monitorsC; MonitorsPanel {} }
            Component { id: powerC;    PowerMenu {} }
            Component { id: clockC;    ClockPanel {} }
        }
    }
}
