import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Mpris
import "../" as Theme

// Media tab: spinning album art inside a radial cava visualizer, track info,
// transport controls, seek bar and a player switcher.
RowLayout {
    id: root
    spacing: 22
    implicitHeight: 300

    // ── cava (only runs while this tab exists) ──
    readonly property var bars: cava.bars
    Cava { id: cava }

    // ── Left: radial visualizer + art ──
    Item {
        id: viz
        Layout.preferredWidth: 300
        Layout.preferredHeight: 300
        readonly property int n: root.bars.length
        readonly property real artR: 86

        // bars mirrored left/right so lows sit at the top and highs meet at the bottom
        Repeater {
            model: viz.n * 2
            Item {
                required property int index
                readonly property int bi: index < viz.n ? index : (viz.n * 2 - 1 - index)
                readonly property real v: (root.bars[bi] ?? 0) / 100
                x: viz.width / 2; y: viz.height / 2
                rotation: (index + 0.5) * 360 / (viz.n * 2)
                Rectangle {
                    x: -width / 2
                    y: -(viz.artR + 10) - height
                    width: 4
                    height: 4 + parent.v * 52
                    radius: 2
                    color: Qt.tint(Theme.Shizuku.peach, Theme.Shizuku.alpha(Theme.Shizuku.cream, parent.bi / Math.max(1, viz.n)))
                    opacity: 0.45 + parent.v * 0.55
                }
            }
        }

        // progress ring just outside the art
        Ring {
            anchors.centerIn: parent
            width: viz.artR * 2 + 12; height: width
            thickness: 3
            value: Theme.Media.progress
            track: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.08)
        }

        // vinyl-style spinning art
        ClippingRectangle {
            id: art
            anchors.centerIn: parent
            width: viz.artR * 2; height: width; radius: width / 2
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
                text: "󰎈"
                color: Theme.Shizuku.muted
                font.family: Theme.Fonts.family
                font.pixelSize: 48
            }
            // spindle
            Rectangle {
                anchors.centerIn: parent
                width: 18; height: 18; radius: 9
                color: Theme.Shizuku.bg
                border.width: 2
                border.color: Theme.Shizuku.alpha(Theme.Shizuku.cream, 0.5)
            }
            RotationAnimator on rotation {
                from: 0; to: 360; duration: 14000
                loops: Animation.Infinite
                running: Theme.Media.playing
            }
        }
    }

    // ── Right: info + controls ──
    ColumnLayout {
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignVCenter
        spacing: 10

        Text {
            Layout.fillWidth: true
            text: Theme.Media.title
            color: Theme.Shizuku.peach
            font.family: Theme.Fonts.family
            font.pixelSize: 24
            font.weight: Font.Bold
            elide: Text.ElideRight
        }
        Text {
            Layout.fillWidth: true
            text: Theme.Media.artist || "Unknown artist"
            color: Theme.Shizuku.fg
            font.family: Theme.Fonts.family
            font.pixelSize: Theme.Fonts.sizeLg
            elide: Text.ElideRight
        }
        Text {
            Layout.fillWidth: true
            text: Theme.Media.album || "Unknown album"
            color: Theme.Shizuku.muted
            font.family: Theme.Fonts.family
            font.pixelSize: Theme.Fonts.sizeSm
            elide: Text.ElideRight
        }

        // controls
        RowLayout {
            Layout.topMargin: 10
            spacing: 10
            Btn {
                glyph: "󰒝"
                visible: Theme.Media.player?.shuffleSupported ?? false
                on: Theme.Media.player?.shuffle ?? false
                onTapped: Theme.Media.player.shuffle = !Theme.Media.player.shuffle
            }
            Btn { glyph: "󰒮"; onTapped: Theme.Media.player?.previous() }
            Btn { glyph: Theme.Media.playing ? "󰏤" : "󰐊"; big: true; onTapped: Theme.Media.player?.togglePlaying() }
            Btn { glyph: "󰒭"; onTapped: Theme.Media.player?.next() }
            Btn {
                readonly property var ls: Theme.Media.player?.loopState ?? MprisLoopState.None
                glyph: ls === MprisLoopState.Track ? "󰑘" : "󰑖"
                visible: Theme.Media.player?.loopSupported ?? false
                on: ls !== MprisLoopState.None
                onTapped: Theme.Media.player.loopState =
                    ls === MprisLoopState.None ? MprisLoopState.Playlist
                  : ls === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None
            }
        }

        // seek bar
        ColumnLayout {
            Layout.fillWidth: true
            Layout.topMargin: 6
            spacing: 4
            Item {
                id: seek
                Layout.fillWidth: true
                implicitHeight: 16
                readonly property bool canSeek: (Theme.Media.player?.canSeek ?? false) && Theme.Media.length > 0
                property real dragFrac: -1
                readonly property real frac: dragFrac >= 0 ? dragFrac : Theme.Media.progress
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width; height: 6; radius: 3
                    color: Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.1)
                    Rectangle {
                        width: parent.width * seek.frac; height: parent.height; radius: 3
                        color: Theme.Shizuku.peach
                    }
                }
                Rectangle {
                    x: seek.frac * (seek.width - width)
                    anchors.verticalCenter: parent.verticalCenter
                    width: 14; height: 14; radius: 4
                    color: Theme.Shizuku.cream
                    visible: seek.canSeek
                }
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -6
                    enabled: seek.canSeek
                    cursorShape: Qt.PointingHandCursor
                    function f(x) { return Math.min(1, Math.max(0, (x - 6) / seek.width)) }
                    onPressed: m => seek.dragFrac = f(m.x)
                    onPositionChanged: m => { if (pressed) seek.dragFrac = f(m.x) }
                    onReleased: {
                        Theme.Media.player.position = seek.dragFrac * Theme.Media.length
                        seek.dragFrac = -1
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Text { text: Theme.Media.fmt(seek.frac * Theme.Media.length); color: Theme.Shizuku.muted; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm - 1 }
                Item { Layout.fillWidth: true }
                Text { text: Theme.Media.fmt(Theme.Media.length); color: Theme.Shizuku.muted; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeSm - 1 }
            }
        }

        // player switcher
        Flow {
            Layout.fillWidth: true
            Layout.topMargin: 4
            spacing: 6
            visible: Theme.Media.players.length > 1
            Repeater {
                model: Theme.Media.players
                Rectangle {
                    required property var modelData
                    readonly property bool cur: Theme.Media.player === modelData
                    implicitWidth: pl.implicitWidth + 18; implicitHeight: 26; radius: 7
                    color: cur ? Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.2) : pma.containsMouse ? Theme.Shizuku.surface : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.05)
                    border.width: cur ? 1 : 0
                    border.color: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.4)
                    Text {
                        id: pl
                        anchors.centerIn: parent
                        text: (parent.modelData.isPlaying ? "󰐊 " : "") + (parent.modelData.identity || "Player")
                        color: parent.cur ? Theme.Shizuku.peach : Theme.Shizuku.fgDim
                        font.family: Theme.Fonts.family
                        font.pixelSize: Theme.Fonts.sizeSm - 1
                    }
                    MouseArea { id: pma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Theme.Media.chosenId = parent.modelData.identity }
                }
            }
        }
    }

    component Btn: Rectangle {
        property string glyph: ""
        property bool big: false
        property bool on: false
        signal tapped()
        implicitWidth: big ? 54 : 38; implicitHeight: implicitWidth
        radius: big ? 16 : 10
        color: big ? Theme.Shizuku.peach
             : on ? Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.2)
             : bma.containsMouse ? Theme.Shizuku.surface : Theme.Shizuku.alpha(Theme.Shizuku.fg, 0.06)
        scale: bma.pressed ? 0.92 : 1
        Behavior on scale { NumberAnimation { duration: 110 } }
        Text {
            anchors.centerIn: parent
            text: parent.glyph
            color: parent.big ? Theme.Shizuku.bg : parent.on ? Theme.Shizuku.peach : Theme.Shizuku.fg
            font.family: Theme.Fonts.family
            font.pixelSize: parent.big ? 26 : 18
        }
        MouseArea { id: bma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.tapped() }
    }
}
