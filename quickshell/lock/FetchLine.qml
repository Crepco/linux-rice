import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Widgets
import "../" as Theme

Text {
    property string k: ""
    property string v: ""
    textFormat: Text.StyledText
    text: "<font color='" + Theme.Shizuku.peach + "'>" + k + "</font> : " + v
    color: Theme.Shizuku.fg
    font.family: Theme.Fonts.family
    font.pixelSize: Theme.Fonts.sizeSm + 1
}
