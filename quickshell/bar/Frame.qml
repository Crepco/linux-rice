import QtQuick
import QtQuick.Shapes
import "../" as Theme

// Solid screen frame: thick top edge (the bar) + thin sides/bottom, with a
// rounded inner cut-out that windows live inside.
Shape {
    id: f
    property real barH: 40
    property real border: 8
    property real innerRadius: 20
    property color fill: Theme.Shizuku.bg

    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        fillColor: f.fill
        strokeWidth: -1
        fillRule: ShapePath.OddEvenFill
        PathSvg {
            path: {
                const W = f.width, H = f.height, b = f.border, t = f.barH, F = f.innerRadius
                return `M0 0 H${W} V${H} H0 Z ` +
                       `M${b + F} ${t} H${W - b - F} A${F} ${F} 0 0 1 ${W - b} ${t + F} ` +
                       `V${H - b - F} A${F} ${F} 0 0 1 ${W - b - F} ${H - b} ` +
                       `H${b + F} A${F} ${F} 0 0 1 ${b} ${H - b - F} ` +
                       `V${t + F} A${F} ${F} 0 0 1 ${b + F} ${t} Z`
            }
        }
    }
}
