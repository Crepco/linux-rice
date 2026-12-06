import QtQuick
import "../" as Theme

// Dynamic-island style bar pill. Collapsed it hugs its header (the bar row);
// when `expanded` it morphs — width, height and corner radius spring out —
// into a panel that shows `panel` below the header. The header never moves:
//   side -1 → grows rightwards, 0 → grows both ways, 1 → grows leftwards.
Rectangle {
    id: isl

    property int side: 0
    property bool expanded: false
    property int expandedWidth: 400
    property Component panel: null
    default property alias header: headerHolder.data

    readonly property real headerW: headerHolder.children.length ? headerHolder.children[0].implicitWidth : 0
    readonly property real collapsedW: headerW + 8   // 4px inset each side = concentric with 13px inner pills
    readonly property real bodyW: expandedWidth - 32

    // keep the body alive while collapsing so it can fade out
    property bool _alive: false
    onExpandedChanged: if (expanded) _alive = true; else aliveTimer.restart()
    Timer { id: aliveTimer; interval: 240; onTriggered: isl._alive = isl.expanded }

    // Concentric corners: inner pills are 26px tall / 13px radius, so the outer
    // radius is always 13 + inset. Inset (and with it the radius) grows as the
    // island opens, so header pills stay concentric through the whole morph.
    property real inset: expanded ? 11 : 4
    Behavior on inset { NumberAnimation { duration: isl.expanded ? 260 : 200; easing.type: Easing.OutCubic } }
    readonly property real headerY: inset - 4   // header row is 34 tall with 26px pills centered

    y: 8
    width: expanded ? Math.max(expandedWidth, collapsedW) : collapsedW
    height: expanded ? headerY + 34 + 10 + (body.item ? body.item.implicitHeight : 0) + 18 : 34
    radius: 13 + inset
    color: Theme.Yoake.alpha(Theme.Yoake.bg, expanded ? 0.9 : 0.78)
    border.color: Theme.Yoake.alpha(Theme.Yoake.peach, expanded ? 0.28 : 0.16)
    border.width: 1
    clip: true

    // springy morph: overshoot on open, softer settle on close
    Behavior on width  { NumberAnimation { duration: isl.expanded ? 300 : 210; easing.type: isl.expanded ? Easing.OutBack : Easing.OutCubic; easing.overshoot: 1.0 } }
    Behavior on height { NumberAnimation { duration: isl.expanded ? 320 : 210; easing.type: isl.expanded ? Easing.OutBack : Easing.OutCubic; easing.overshoot: 0.8 } }
    Behavior on color  { ColorAnimation { duration: 160 } }

    // swallow clicks inside the expanded island (so the click-away catcher doesn't fire)
    MouseArea { anchors.fill: parent; enabled: isl.expanded }

    // ── header (bar content) — pinned where it sits in the bar ──
    Item {
        id: headerHolder
        y: isl.headerY
        height: 34
        width: isl.headerW
        x: isl.side < 0 ? isl.inset
         : isl.side > 0 ? isl.width - width - isl.inset
         : (isl.width - width) / 2
    }

    // ── divider + panel body ──
    Rectangle {
        x: 18; y: isl.headerY + 40
        width: isl.width - 36; height: 1
        color: Theme.Yoake.alpha(Theme.Yoake.peach, 0.14)
        opacity: body.opacity
    }

    Loader {
        id: body
        y: isl.headerY + 34 + 10
        width: isl.bodyW
        x: isl.side < 0 ? 16
         : isl.side > 0 ? isl.width - width - 16
         : (isl.width - width) / 2
        active: isl._alive && isl.panel !== null
        sourceComponent: isl.panel

        opacity: isl.expanded ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: isl.expanded ? 200 : 100; easing.type: Easing.OutCubic } }
        // content drifts in slightly as the island opens
        transform: Translate {
            y: isl.expanded ? 0 : -10
            Behavior on y { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        }
    }
}
