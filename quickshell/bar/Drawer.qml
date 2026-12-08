import QtQuick
import QtQuick.Shapes
import "../" as Theme

// A panel that slides out of the bar, painted in the frame colour so it reads
// as part of the frame. Where it meets the bar (and the screen-edge border when
// attached) the corners curve *inwards*; its free bottom corners are rounded.
//   attach: -1 glued to the left edge, 1 glued to the right edge, 0 floating (centered on centerX)
Item {
    id: d
    anchors.fill: parent

    property real barH: 40
    property real border: 8
    property int attach: 0
    property real centerX: width / 2
    property real panelW: 400
    property bool expanded: false
    property Component panel: null
    property real pad: 18

    readonly property real fillet: 16
    readonly property real corner: 20

    // keep the body loaded while sliding closed
    property bool _alive: false
    onExpandedChanged: if (expanded) _alive = true; else aliveTimer.restart()
    Timer { id: aliveTimer; interval: 260; onTriggered: d._alive = d.expanded }

    readonly property real targetH: body.item ? body.item.implicitHeight + pad * 2 : 0
    property real h: expanded ? targetH : 0
    Behavior on h { NumberAnimation { duration: d.expanded ? 300 : 220; easing.type: d.expanded ? Easing.OutBack : Easing.InOutCubic; easing.overshoot: 0.7 } }

    readonly property real x0: attach < 0 ? 0 : attach > 0 ? width - panelW : Math.round(centerX - panelW / 2)
    readonly property real x1: x0 + panelW
    // inner content box (excludes the frame border on attached sides)
    readonly property real cx0: attach < 0 ? border : x0
    readonly property real cx1: attach > 0 ? width - border : x1

    // input region while open
    property alias hitItem: hit
    Item { id: hit; x: d.x0; y: d.barH; width: d.panelW; height: d.h }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        visible: d.h > 0.5
        ShapePath {
            fillColor: Theme.Shizuku.bg
            strokeWidth: -1
            PathSvg {
                path: {
                    const h = d.h
                    if (h <= 0.5) return ""
                    const t = d.barH, b = d.border, W = d.width
                    const r = Math.min(d.fillet, h), R = Math.min(d.corner, h / 2)
                    const x0 = d.x0, x1 = d.x1, bot = t + h
                    if (d.attach > 0)
                        return `M${x0 - r} ${t - 1} H${W} V${bot + r} H${W - b} ` +
                               `A${r} ${r} 0 0 0 ${W - b - r} ${bot} H${x0 + R} ` +
                               `A${R} ${R} 0 0 1 ${x0} ${bot - R} V${t + r} ` +
                               `A${r} ${r} 0 0 0 ${x0 - r} ${t} Z`
                    if (d.attach < 0)
                        return `M0 ${t - 1} H${x1 + r} V${t} A${r} ${r} 0 0 0 ${x1} ${t + r} ` +
                               `V${bot - R} A${R} ${R} 0 0 1 ${x1 - R} ${bot} H${b + r} ` +
                               `A${r} ${r} 0 0 0 ${b} ${bot + r} H0 Z`
                    return `M${x0 - r} ${t - 1} H${x1 + r} V${t} A${r} ${r} 0 0 0 ${x1} ${t + r} ` +
                           `V${bot - R} A${R} ${R} 0 0 1 ${x1 - R} ${bot} H${x0 + R} ` +
                           `A${R} ${R} 0 0 1 ${x0} ${bot - R} V${t + r} ` +
                           `A${r} ${r} 0 0 0 ${x0 - r} ${t} Z`
                }
            }
        }
    }

    // swallow clicks on the panel
    MouseArea { x: d.x0; y: d.barH; width: d.panelW; height: d.h; enabled: d.expanded }

    // content slides down with the panel (anchored to its bottom edge)
    Item {
        x: d.cx0; y: d.barH
        width: d.cx1 - d.cx0; height: d.h
        clip: true
        Loader {
            id: body
            x: d.pad
            width: parent.width - d.pad * 2
            y: d.h - (item ? item.implicitHeight : 0) - d.pad
            active: d._alive && d.panel !== null
            sourceComponent: d.panel
            opacity: d.expanded ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: d.expanded ? 220 : 120 } }
        }
    }
}
