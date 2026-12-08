import QtQuick
import QtQuick.Layouts
import "../" as Theme

// Display settings: a live preview of the screen, then rotation, refresh rate,
// size and (with several monitors) position. Logic is in ../Displays.qml.
ColumnLayout {
    id: root
    spacing: 12

    property bool showBack: false
    property string selected: ""
    readonly property var mons: Theme.Displays.monitors
    readonly property var mon: mons.find(m => m.name === selected) ?? mons[0] ?? null

    Component.onCompleted: Theme.Displays.refresh()

    // ── Header ──
    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        IconButton { visible: root.showBack; icon: "\u{F004D}"; onTapped: Theme.Controls.go("main") }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Text {
                text: "Displays"
                color: Theme.Shizuku.fg
                font.family: Theme.Fonts.family
                font.pixelSize: Theme.Fonts.sizeLg
                font.weight: Font.Bold
            }
            Text {
                visible: root.mon !== null
                text: root.mon ? root.mon.name + "  ·  " + root.mon.width + "×" + root.mon.height
                                 + "  ·  " + Math.round(root.mon.refresh) + " Hz" : ""
                color: Theme.Shizuku.muted
                font.family: Theme.Fonts.family
                font.pixelSize: Theme.Fonts.sizeSm - 1
            }
        }
        IconButton { icon: "\u{F0450}"; onTapped: Theme.Displays.refresh() }
    }

    // ── Preview: the monitors as laid out, each turned the way it is set ──
    Rectangle {
        id: stage
        Layout.fillWidth: true
        implicitHeight: 170
        radius: 14
        color: Theme.Shizuku.alpha(Theme.Shizuku.surfaceAlt, 0.6)

        readonly property real minX: Math.min(0, ...root.mons.map(m => m.x))
        readonly property real minY: Math.min(0, ...root.mons.map(m => m.y))
        readonly property real spanW: Math.max(1, ...root.mons.map(m => m.x + Theme.Displays.logicalW(m))) - minX
        readonly property real spanH: Math.max(1, ...root.mons.map(m => m.y + Theme.Displays.logicalH(m))) - minY
        readonly property real k: Math.min((width - 40) / Math.max(spanW, 1), 140 / Math.max(spanH, 1))

        Repeater {
            model: root.mons
            Rectangle {
                id: screenBox
                required property var modelData
                readonly property bool current: root.mon?.name === modelData.name
                x: (stage.width - stage.spanW * stage.k) / 2 + (modelData.x - stage.minX) * stage.k
                y: (stage.height - stage.spanH * stage.k) / 2 + (modelData.y - stage.minY) * stage.k
                width: Theme.Displays.logicalW(modelData) * stage.k
                height: Theme.Displays.logicalH(modelData) * stage.k
                radius: 8
                color: Theme.Shizuku.bg
                border.width: 2
                border.color: current ? Theme.Shizuku.peach : Theme.Shizuku.borderMid
                Behavior on width  { NumberAnimation { duration: 320; easing.type: Easing.OutBack } }
                Behavior on height { NumberAnimation { duration: 320; easing.type: Easing.OutBack } }

                // the wallpaper, rotated like the real screen
                Item {
                    anchors.fill: parent
                    anchors.margins: 4
                    clip: true
                    Image {
                        anchors.centerIn: parent
                        readonly property bool sideways: screenBox.modelData.transform % 2 === 1
                        width: sideways ? parent.height : parent.width
                        height: sideways ? parent.width : parent.height
                        rotation: -screenBox.modelData.transform * 90
                        source: "file://" + Theme.Shizuku.wallStill
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        sourceSize.width: 320
                        Behavior on rotation { RotationAnimation { duration: 320; direction: RotationAnimation.Shortest } }
                        // a little bar along the picture's top edge shows which way is up
                        Rectangle {
                            anchors { top: parent.top; horizontalCenter: parent.horizontalCenter; topMargin: 4 }
                            width: parent.width * 0.3; height: 4; radius: 2
                            color: Theme.Shizuku.peach
                        }
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.selected = screenBox.modelData.name
                }
            }
        }
    }

    // ── Keep / revert ──
    Rectangle {
        Layout.fillWidth: true
        visible: Theme.Displays.previous !== null
        implicitHeight: 52
        radius: 12
        color: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.16)
        border.width: 1
        border.color: Theme.Shizuku.peach
        clip: true
        Rectangle {   // time left
            anchors { left: parent.left; bottom: parent.bottom }
            height: 3
            width: parent.width * Theme.Displays.countdown / 10
            color: Theme.Shizuku.peach
            Behavior on width { NumberAnimation { duration: 1000 } }
        }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14; anchors.rightMargin: 10
            spacing: 8
            Text {
                Layout.fillWidth: true
                text: "Keep this? Reverting in " + Theme.Displays.countdown + "s"
                color: Theme.Shizuku.fg
                font.family: Theme.Fonts.family
                font.pixelSize: Theme.Fonts.sizeSm
                elide: Text.ElideRight
            }
            PillButton { text: "Revert"; onTapped: Theme.Displays.revert() }
            PillButton { text: "Keep"; active: true; onTapped: Theme.Displays.keep() }
        }
    }

    Text {
        Layout.fillWidth: true
        visible: Theme.Displays.error !== ""
        text: "Couldn't apply: " + Theme.Displays.error
        color: Theme.Shizuku.rose
        font.family: Theme.Fonts.family
        font.pixelSize: Theme.Fonts.sizeSm
        wrapMode: Text.Wrap
    }

    // ── Rotation ──
    Label { text: "ROTATION" }
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Repeater {
            model: ["Normal", "Left", "Flipped", "Right"]
            Choice {
                required property string modelData
                required property int index
                // Hyprland's transform turns counter-clockwise: 1 = top points left
                active: root.mon?.transform === index
                label: modelData
                glyphRotation: -index * 90
                onTapped: if (!active) Theme.Displays.change(root.mon.name, { transform: index })
            }
        }
    }

    // ── Refresh rate ──
    Label { text: "REFRESH RATE" }
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Repeater {
            model: root.mon ? Theme.Displays.rates(root.mon) : []
            Choice {
                required property real modelData
                active: Math.round(root.mon?.refresh ?? 0) === Math.round(modelData)
                label: Math.round(modelData) + " Hz"
                hint: modelData > 100 ? "Smoother" : "Saves battery"
                onTapped: if (!active) Theme.Displays.change(root.mon.name, { refresh: modelData })
            }
        }
    }

    // ── Size ──
    Label { text: "SIZE OF THINGS" }
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Repeater {
            model: [{ s: 1, l: "100%", h: "Most space" }, { s: 1.25, l: "125%", h: "Bigger" }, { s: 1.5, l: "150%", h: "Biggest" }]
            Choice {
                required property var modelData
                active: Math.abs((root.mon?.scale ?? 1) - modelData.s) < 0.01
                label: modelData.l
                hint: modelData.h
                onTapped: if (!active) Theme.Displays.change(root.mon.name, { scale: modelData.s })
            }
        }
    }

    // ── Position ──
    Label { text: "POSITION"; visible: root.mons.length > 1 }
    RowLayout {
        Layout.fillWidth: true
        visible: root.mons.length > 1
        spacing: 8
        Repeater {
            model: [{ l: "← Left", s: "left" }, { l: "Right →", s: "right" }, { l: "↑ Above", s: "above" }, { l: "↓ Below", s: "below" }]
            Choice {
                required property var modelData
                label: modelData.l
                onTapped: Theme.Displays.place(root.mon.name, modelData.s)
            }
        }
    }

    component Label: Text {
        color: Theme.Shizuku.muted
        font.family: Theme.Fonts.family
        font.pixelSize: Theme.Fonts.sizeSm - 2
        font.weight: Font.DemiBold
        font.letterSpacing: 1.2
        Layout.bottomMargin: -6
    }

    // one selectable tile: optional turned-screen glyph, label, optional hint
    component Choice: Rectangle {
        id: tile
        property bool active: false
        property string label: ""
        property string hint: ""
        property real glyphRotation: NaN
        signal tapped()
        readonly property bool hasGlyph: !isNaN(glyphRotation)

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: hasGlyph ? 66 : 48
        radius: 12
        color: active ? Theme.Shizuku.peach : ma.containsMouse ? Theme.Shizuku.surface : Theme.Shizuku.surfaceAlt
        border.width: 1
        border.color: active ? Theme.Shizuku.peach : Theme.Shizuku.alpha(Theme.Shizuku.border, 0.6)
        scale: ma.pressed ? 0.95 : 1
        Behavior on color { ColorAnimation { duration: 160 } }
        Behavior on scale { NumberAnimation { duration: 100 } }
        readonly property color ink: active ? Theme.Shizuku.bg : Theme.Shizuku.fg

        Column {
            anchors.centerIn: parent
            spacing: 4
            Item {
                visible: tile.hasGlyph
                width: 28; height: 28
                anchors.horizontalCenter: parent.horizontalCenter
                Rectangle {
                    anchors.centerIn: parent
                    width: 28; height: 18; radius: 3
                    rotation: tile.hasGlyph ? tile.glyphRotation : 0
                    color: "transparent"
                    border.width: 2
                    border.color: tile.ink
                    Rectangle { x: 8; y: 3; width: 12; height: 3; radius: 1; color: tile.ink }   // "top"
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: tile.label
                color: tile.ink
                font.family: Theme.Fonts.family
                font.pixelSize: Theme.Fonts.sizeSm
                font.weight: Font.DemiBold
            }
            Text {
                visible: tile.hint !== ""
                anchors.horizontalCenter: parent.horizontalCenter
                text: tile.hint
                color: tile.active ? Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.75) : Theme.Shizuku.muted
                font.family: Theme.Fonts.family
                font.pixelSize: Theme.Fonts.sizeSm - 3
            }
        }
        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tile.tapped() }
    }
}
