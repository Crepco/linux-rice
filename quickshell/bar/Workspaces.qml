import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import "../" as Theme

// Numbered workspace squares with a sliding active indicator.
//   active → filled peach square, occupied → number, empty → dim dot.
// Scroll to cycle workspaces.
Item {
    id: root
    Layout.preferredHeight: 26
    implicitWidth: row.implicitWidth
    implicitHeight: 26

    readonly property int activeWs: Hyprland.focusedWorkspace?.id ?? 1
    readonly property int cell: 26
    readonly property int gap: 2

    function occupied(id) {
        const ws = Hyprland.workspaces.values.find(w => w.id === id)
        return ws ? (ws.lastIpcObject?.windows ?? 0) > 0 : false
    }
    function shownCount() {
        let n = Math.max(5, root.activeWs)
        for (const w of Hyprland.workspaces.values)
            if (w.id > n && w.id <= 10) n = w.id
        return n
    }
    function go(id) { Hyprland.dispatch("hl.dsp.focus({ workspace = " + id + " })") }

    // sliding indicator
    Rectangle {
        y: 0
        width: root.cell; height: root.cell
        radius: 6
        x: (root.activeWs - 1) * (root.cell + root.gap)
        color: Theme.Shizuku.peach
        Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
    }

    Row {
        id: row
        y: 0
        spacing: root.gap
        Repeater {
            model: root.shownCount()
            Item {
                id: cellItem
                required property int index
                readonly property int wsId: index + 1
                readonly property bool active: root.activeWs === wsId
                readonly property bool busy: root.occupied(wsId)
                width: root.cell; height: root.cell

                Rectangle {
                    anchors.fill: parent
                    radius: 6
                    color: ma.containsMouse && !cellItem.active ? Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.08) : "transparent"
                }
                Text {
                    anchors.centerIn: parent
                    visible: cellItem.active || cellItem.busy
                    text: cellItem.wsId
                    color: cellItem.active ? Theme.Shizuku.bg : Theme.Shizuku.cream
                    font.family: Theme.Fonts.family
                    font.pixelSize: Theme.Fonts.sizeSm
                    font.weight: cellItem.active ? Font.Bold : Font.Medium
                    Behavior on color { ColorAnimation { duration: 180 } }
                }
                Rectangle {
                    anchors.centerIn: parent
                    visible: !cellItem.active && !cellItem.busy
                    width: 5; height: 5; radius: 2.5
                    color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.3)
                }
                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.go(cellItem.wsId)
                }
            }
        }
    }

    WheelHandler {
        onWheel: e => root.go(e.angleDelta.y > 0 ? Math.max(1, root.activeWs - 1) : Math.min(10, root.activeWs + 1))
    }
}
