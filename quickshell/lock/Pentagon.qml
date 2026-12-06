import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Widgets
import "../" as Theme

Shape {
    id: pg
    property color fill: "white"
    property color stroke: "transparent"
    property real strokeW: 0
    property real corner: 34
    preferredRendererType: Shape.CurveRenderer
    readonly property string svg: {
        const w = width, h = height, cx = w / 2, cy = h / 2 + h * 0.04, R = Math.min(w, h) / 2
        const pts = []
        for (let i = 0; i < 5; i++) {
            const a = -Math.PI / 2 + i * 2 * Math.PI / 5
            pts.push([cx + R * Math.cos(a), cy + R * Math.sin(a)])
        }
        const lerp = (p, q, t) => [p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t]
        const side = Math.hypot(pts[1][0] - pts[0][0], pts[1][1] - pts[0][1])
        const t = Math.min(0.45, corner / side)
        let d = ""
        for (let i = 0; i < 5; i++) {
            const prev = pts[(i + 4) % 5], p = pts[i], next = pts[(i + 1) % 5]
            const a = lerp(p, prev, t), b = lerp(p, next, t)
            d += (i ? " L" : "M") + a[0].toFixed(1) + " " + a[1].toFixed(1)
            d += " Q" + p[0].toFixed(1) + " " + p[1].toFixed(1) + " " + b[0].toFixed(1) + " " + b[1].toFixed(1)
        }
        return d + " Z"
    }
    ShapePath {
        fillColor: pg.fill
        strokeColor: pg.stroke
        strokeWidth: pg.strokeW > 0 ? pg.strokeW : -1
        PathSvg { path: pg.svg }
    }
}
