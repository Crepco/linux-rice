import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import "../" as Theme

// Compact now-playing card for the control center: spinning art with a
// progress ring, title/artist, controls, a live cava spectrum and a seek bar.
Rectangle {
    id: root
    implicitHeight: col.implicitHeight + 24
    radius: 12
    color: Theme.Shizuku.alpha(Theme.Shizuku.surface, 0.45)
    border.width: 1
    border.color: Theme.Shizuku.alpha(Theme.Shizuku.border, 0.55)
    clip: true

    Cava { id: cava }

    // blurred-ish art wash behind everything
    Image {
        anchors.fill: parent
        source: Theme.Media.art
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        opacity: 0.12
        visible: status === Image.Ready
    }

    ColumnLayout {
        id: col
        anchors.left: parent.left; anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 12
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Ring {
                implicitWidth: 66; implicitHeight: 66
                thickness: 3
                value: Theme.Media.progress
                ClippingRectangle {
                    anchors.centerIn: parent
                    width: 56; height: 56; radius: 28
                    color: Theme.Shizuku.surface
                    Image {
                        anchors.fill: parent
                        source: Theme.Media.art
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        visible: status === Image.Ready
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: Theme.Media.art === ""
                        text: "󰎈"; color: Theme.Shizuku.muted
                        font.family: Theme.Fonts.family; font.pixelSize: 22
                    }
                    Rectangle { anchors.centerIn: parent; width: 10; height: 10; radius: 5; color: Theme.Shizuku.bg; opacity: 0.85 }
                    RotationAnimator on rotation { from: 0; to: 360; duration: 12000; loops: Animation.Infinite; running: Theme.Media.playing }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    Layout.fillWidth: true
                    text: Theme.Media.title
                    color: Theme.Shizuku.peach
                    font.family: Theme.Fonts.family
                    font.pixelSize: Theme.Fonts.sizeMd
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                }
                Text {
                    Layout.fillWidth: true
                    text: Theme.Media.artist || " "
                    color: Theme.Shizuku.fgDim
                    font.family: Theme.Fonts.family
                    font.pixelSize: Theme.Fonts.sizeSm
                    elide: Text.ElideRight
                }
                Text {
                    Layout.fillWidth: true
                    text: (Theme.Media.player?.identity ?? "")
                    color: Theme.Shizuku.muted
                    font.family: Theme.Fonts.family
                    font.pixelSize: Theme.Fonts.sizeSm - 2
                    elide: Text.ElideRight
                }
            }

            RowLayout {
                spacing: 4
                Btn { glyph: "󰒮"; onTapped: Theme.Media.player?.previous() }
                Btn { glyph: Theme.Media.playing ? "󰏤" : "󰐊"; big: true; onTapped: Theme.Media.player?.togglePlaying() }
                Btn { glyph: "󰒭"; onTapped: Theme.Media.player?.next() }
            }
        }

        // mirrored spectrum
        Row {
            id: spec
            Layout.fillWidth: true
            Layout.preferredHeight: 34
            spacing: 2
            readonly property int n: 40
            readonly property real bw: (width - (n - 1) * spacing) / n
            Repeater {
                model: spec.n
                Item {
                    required property int index
                    readonly property int half: spec.n / 2
                    readonly property int bi: index < half ? (half - 1 - index) : (index - half)
                    readonly property real v: Math.min(1, (cava.bars[Math.floor(bi * 0.6 * (cava.bars.length || 1) / half)] ?? 0) / 85)
                    width: spec.bw; height: spec.height
                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.width
                        height: Math.max(3, parent.v * parent.height)
                        radius: 1.5
                        color: Qt.tint(Theme.Shizuku.peach, Theme.Shizuku.alpha(Theme.Shizuku.cream, parent.bi / parent.half))
                        opacity: 0.5 + parent.v * 0.5
                    }
                }
            }
        }

        // seek bar
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Text { text: Theme.Media.fmt(Theme.Media.position); color: Theme.Shizuku.muted; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm - 2 }
            Item {
                id: seek
                Layout.fillWidth: true
                implicitHeight: 12
                readonly property bool canSeek: (Theme.Media.player?.canSeek ?? false) && Theme.Media.length > 0
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width; height: 4; radius: 2
                    color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.1)
                    Rectangle { width: parent.width * Theme.Media.progress; height: parent.height; radius: 2; color: Theme.Shizuku.peach }
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: seek.canSeek
                    cursorShape: Qt.PointingHandCursor
                    onClicked: m => Theme.Media.player.position = Math.min(1, Math.max(0, m.x / width)) * Theme.Media.length
                }
            }
            Text { text: Theme.Media.fmt(Theme.Media.length); color: Theme.Shizuku.muted; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm - 2 }
        }
    }

    component Btn: Rectangle {
        property string glyph: ""
        property bool big: false
        signal tapped()
        implicitWidth: big ? 38 : 30; implicitHeight: implicitWidth
        radius: big ? 11 : 8
        color: big ? Theme.Shizuku.peach : (bma.containsMouse ? Theme.Shizuku.surface : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.06))
        scale: bma.pressed ? 0.92 : 1
        Behavior on scale { NumberAnimation { duration: 110 } }
        Text { anchors.centerIn: parent; text: parent.glyph; color: parent.big ? Theme.Shizuku.bg : Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: parent.big ? 18 : 15 }
        MouseArea { id: bma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.tapped() }
    }
}
