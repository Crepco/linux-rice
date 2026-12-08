import QtQuick
import QtQuick.Shapes
import "../" as Theme

// Circular gauge: track + value arc (starts at the top, clockwise), content in the middle.
Item {
    id: root
    property real value: 0          // 0..1
    property real thickness: 6
    property color accent: Theme.Shizuku.peach
    property color track: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.1)
    property real startAngle: -90
    property real sweep: 360        // total arc span (e.g. 270 for a gap at the bottom)
    default property alias content: inner.data

    implicitWidth: 72; implicitHeight: 72

    property real _v: value
    Behavior on _v { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: root.track; strokeWidth: root.thickness
            fillColor: "transparent"; capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: root.width / 2; centerY: root.height / 2
                radiusX: (root.width - root.thickness) / 2; radiusY: radiusX
                startAngle: root.startAngle; sweepAngle: root.sweep
            }
        }
        ShapePath {
            strokeColor: root.accent; strokeWidth: root.thickness
            fillColor: "transparent"; capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: root.width / 2; centerY: root.height / 2
                radiusX: (root.width - root.thickness) / 2; radiusY: radiusX
                startAngle: root.startAngle; sweepAngle: Math.max(0.1, root.sweep * Math.min(1, Math.max(0, root._v)))
            }
        }
    }
    Item { id: inner; anchors.fill: parent }
}
