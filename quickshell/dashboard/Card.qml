import QtQuick
import "../" as Theme

Rectangle {
    radius: 12
    color: Theme.Shizuku.alpha(Theme.Shizuku.surface, 0.45)
    border.width: 1
    border.color: Theme.Shizuku.alpha(Theme.Shizuku.border, 0.55)
}
