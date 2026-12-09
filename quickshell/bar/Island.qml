import QtQuick
import QtQuick.Shapes
import "../" as Theme

// Dynamic island hanging from the top screen edge (notch-style): square top
// corners flush with the edge, small inward-curved fillets where it meets the
// edge, rounded bottom corners. When `expanded` it drops down — width, height
// and bottom radius spring out — revealing `panel` under the header.
//   side -1 → grows rightwards, 0 → grows both ways, 1 → grows leftwards.
Item {
    id: isl

    property int side: 0
    property bool flush: false      // glued to the screen corner on its `side`
    property bool expanded: false
    property int expandedWidth: 400
    property Component panel: null
    property Component peek: null
    property int peekWidth: 400

    // hover peek: a short delay in so passing the mouse across doesn't flicker it,
    // a slightly longer one out so moving down into the card keeps it open
    property bool peeking: false
    readonly property bool open: expanded || peeking
    HoverHandler { id: hov; onHoveredChanged: hovered ? peekIn.restart() : peekOut.restart() }
    Timer { id: peekIn; interval: 220; onTriggered: isl.peeking = hov.hovered && !isl.expanded && isl.peek !== null }
    Timer { id: peekOut; interval: 260; onTriggered: if (!hov.hovered) isl.peeking = false }
    onExpandedChanged: if (expanded) peeking = false
    // live while open; what was showing (and its width) sticks while the island
    // closes, so the content fades with the shrink instead of vanishing
    property Component _lastShown: null
    property real _lastW: peekWidth
    readonly property Component shown: expanded ? panel : peeking ? peek : _lastShown
    readonly property real shownW: expanded ? expandedWidth : peeking ? peekWidth : _lastW
    onShownChanged: if (open) _lastShown = shown
    onShownWChanged: if (open) _lastW = shownW
    default property alias header: headerHolder.data

    // Concentric bottom corners: inner pills are 26px tall / 6px radius, so the
    // outer radius is always 6 + inset. Inset grows as the island opens.
    readonly property real innerRadius: 6
    property real inset: open ? 11 : 4
    Behavior on inset { NumberAnimation { duration: isl.open ? 260 : 200; easing.type: Easing.OutCubic } }
    readonly property real fillet: 10
    readonly property color fill: Theme.Shizuku.alpha(Theme.Shizuku.bg, open ? 0.92 : 0.85)

    readonly property real headerW: headerHolder.children.length ? headerHolder.children[0].implicitWidth : 0
    readonly property real collapsedW: headerW + 8
    readonly property real openW: shownW
    readonly property real bodyW: openW - 32

    property bool _alive: false
    onOpenChanged: if (open) _alive = true; else aliveTimer.restart()
    Timer { id: aliveTimer; interval: 240; onTriggered: isl._alive = isl.open }

    y: 0
    // login entrance: drop from above the screen edge with a small overshoot
    readonly property real enterT: Theme.Shizuku.stage(0.30 + (side + 1) * 0.09, 0.40)
    transform: Translate { y: -(1 - Theme.Shizuku.outBack(isl.enterT)) * 52 }
    opacity: Math.min(1, isl.enterT * 3)
    width: open ? Math.max(openW, collapsedW) : collapsedW
    height: open ? 34 + 10 + (body.item ? body.item.implicitHeight : 0) + (expanded ? 20 : 14) : 34

    // drop: height bounces at the bottom, width settles a touch quicker
    Behavior on width  { NumberAnimation { duration: isl.open ? 280 : 200; easing.type: Easing.OutCubic } }
    Behavior on height { NumberAnimation { duration: isl.open ? 380 : 220; easing.type: isl.open ? Easing.OutBack : Easing.InOutCubic; easing.overshoot: 1.3 } }

    // ── body ──
    Rectangle {
        id: bg
        anchors.fill: parent
        color: isl.fill
        topLeftRadius: 0
        topRightRadius: 0
        bottomLeftRadius: isl.flush && isl.side < 0 ? 0 : isl.innerRadius + isl.inset
        bottomRightRadius: isl.flush && isl.side > 0 ? 0 : isl.innerRadius + isl.inset
        clip: true
        Behavior on color { ColorAnimation { duration: 160 } }

        // swallow clicks inside the expanded island (so the click-away catcher doesn't fire)
        MouseArea { anchors.fill: parent; enabled: isl.open }

        Item {
            id: headerHolder
            y: 0
            height: 34
            width: isl.headerW
            x: isl.side < 0 ? isl.inset
             : isl.side > 0 ? isl.width - width - isl.inset
             : (isl.width - width) / 2
        }

        Rectangle {
            x: 18; y: 40
            width: isl.width - 36; height: 1
            color: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.14)
            opacity: body.opacity
        }

        Loader {
            id: body
            y: 34 + 10
            width: isl.bodyW
            x: isl.side < 0 ? 16
             : isl.side > 0 ? isl.width - width - 16
             : (isl.width - width) / 2
            active: isl._alive && isl.shown !== null
            sourceComponent: isl.shown

            opacity: isl.open ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: isl.open ? 220 : 100; easing.type: Easing.OutCubic } }
            // content falls in from above with the drop
            transform: Translate {
                y: isl.open ? 0 : -18
                Behavior on y { NumberAnimation { duration: 340; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
            }
        }
    }

    // ── inward fillets joining the screen edges ──
    // top-left (hidden when flush against the left edge)
    Shape {
        visible: !(isl.flush && isl.side < 0)
        x: -isl.fillet; y: 0
        width: isl.fillet; height: isl.fillet
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: isl.fill; strokeWidth: -1
            PathSvg { path: `M0 0 H${isl.fillet} V${isl.fillet} A${isl.fillet} ${isl.fillet} 0 0 0 0 0 Z` }
        }
    }
    // top-right (hidden when flush against the right edge)
    Shape {
        visible: !(isl.flush && isl.side > 0)
        x: isl.width; y: 0
        width: isl.fillet; height: isl.fillet
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: isl.fill; strokeWidth: -1
            PathSvg { path: `M0 0 H${isl.fillet} A${isl.fillet} ${isl.fillet} 0 0 0 0 ${isl.fillet} Z` }
        }
    }
    // under a corner-flush island: curve down into the left / right screen edge
    Shape {
        visible: isl.flush && isl.side < 0
        x: 0; y: isl.height
        width: isl.fillet; height: isl.fillet
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: isl.fill; strokeWidth: -1
            PathSvg { path: `M0 0 H${isl.fillet} A${isl.fillet} ${isl.fillet} 0 0 0 0 ${isl.fillet} Z` }
        }
    }
    Shape {
        visible: isl.flush && isl.side > 0
        x: isl.width - isl.fillet; y: isl.height
        width: isl.fillet; height: isl.fillet
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: isl.fill; strokeWidth: -1
            PathSvg { path: `M0 0 H${isl.fillet} V${isl.fillet} A${isl.fillet} ${isl.fillet} 0 0 0 0 0 Z` }
        }
    }
}
