import QtQuick
import "../" as Theme

// Floating glass island used by the bar. Sizes itself to its single child.
Rectangle {
    anchors.top: parent.top
    anchors.topMargin: 8
    height: 34
    implicitWidth: (children.length ? children[children.length - 1].implicitWidth : 0) + 14
    width: implicitWidth
    radius: Theme.Yoake.radiusMd + 2
    color: Theme.Yoake.alpha(Theme.Yoake.bg, 0.78)
    border.color: Theme.Yoake.alpha(Theme.Yoake.peach, 0.16)
    border.width: 1
}
