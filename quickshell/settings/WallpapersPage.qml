import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import "../" as Theme

// Wallpaper library: click to use, add with the button or by dropping files,
// remove (to the bin) with the corner button.
ColumnLayout {
    id: root
    spacing: 14

    readonly property string script: Quickshell.env("HOME") + "/.config/quickshell/scripts/wallpaper.py"
    property var walls: []
    property string note: ""
    property bool busy: false
    property string arming: ""      // path waiting for a second click to remove

    Component.onCompleted: lister.running = true

    function add(paths) {
        if (!paths.length || adder.running) return
        busy = true
        note = "Adding…"
        adder.command = [script, "add"].concat(paths)
        adder.running = true
    }

    Process {
        id: lister
        command: [root.script, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.walls = JSON.parse(text) } catch (e) { console.warn("wallpaper list:", e) }
                root.busy = false
            }
        }
    }
    Process {
        id: adder
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const r = JSON.parse(text)
                    root.note = "Added " + r.added + (r.skipped ? ", skipped " + r.skipped + " (not a picture or video)" : "")
                } catch (e) { root.note = "Couldn't add those files" }
                lister.running = true
            }
        }
    }
    Process {
        id: chooser
        command: ["zenity", "--file-selection", "--multiple", "--separator=\n", "--title=Add wallpapers",
                  "--file-filter=Pictures and videos | *.png *.jpg *.jpeg *.webp *.gif *.mp4 *.webm *.mkv *.mov *.PNG *.JPG"]
        stdout: StdioCollector { onStreamFinished: root.add(text.split("\n").filter(s => s !== "")) }
    }
    Process {
        id: remover
        onExited: code => { root.note = code === 0 ? "Moved to the bin" : "Couldn't remove it"; lister.running = true }
    }
    Timer { id: disarm; interval: 3000; onTriggered: root.arming = "" }

    RowLayout {
        Layout.fillWidth: true
        PageTitle {
            Layout.fillWidth: true
            title: "Wallpapers"
            subtitle: root.note || "Click one to use it. Drop pictures, gifs or videos anywhere here to add them."
        }
        Rectangle {
            implicitWidth: addText.implicitWidth + 30; implicitHeight: 38; radius: 10
            color: Theme.Shizuku.peach
            scale: addMa.pressed ? 0.96 : 1
            Text {
                id: addText
                anchors.centerIn: parent
                text: "\u{F0415}  Add wallpapers"
                color: Theme.Shizuku.bg
                font.family: Theme.Fonts.family
                font.pixelSize: Theme.Fonts.sizeMd
                font.weight: Font.DemiBold
            }
            MouseArea { id: addMa; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: chooser.running = true }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 6
        Text { text: "Slideshow"; color: Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: Theme.Fonts.sizeMd; Layout.rightMargin: 8 }
        Repeater {
            model: [0, 5, 15, 30, 60]
            Chip {
                required property int modelData
                text: modelData === 0 ? "Off" : modelData + " min"
                current: Theme.Prefs.slideMinutes === modelData
                onTapped: Theme.Prefs.set("slideshow", "minutes", modelData, false)
            }
        }
        Item { Layout.fillWidth: true }
        Chip { text: "\u{F049D}  Shuffle"; current: Theme.Prefs.get("slideshow", "shuffle", false); onTapped: Theme.Prefs.set("slideshow", "shuffle", !current, false) }
        Chip { text: "\u{F04AD}  Next"; onTapped: Theme.Prefs.nextWallpaper() }
    }

    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true

        GridView {
            id: grid
            anchors.fill: parent
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            cellWidth: Math.floor(width / Math.max(1, Math.floor(width / 230)))
            cellHeight: Math.round(cellWidth * 0.6)
            model: root.walls

            delegate: Item {
                id: cell
                required property var modelData
                readonly property bool current: modelData.path === Theme.Shizuku.wallpaper
                width: grid.cellWidth
                height: grid.cellHeight

                ClippingRectangle {
                    anchors.fill: parent
                    anchors.margins: 6
                    radius: 12
                    color: Theme.Shizuku.surface
                    border.width: cell.current ? 3 : 0
                    border.color: Theme.Shizuku.peach
                    Image {
                        anchors.fill: parent
                        source: "file://" + cell.modelData.thumb
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        sourceSize.width: 460
                        scale: pick.containsMouse ? 1.05 : 1
                        Behavior on scale { NumberAnimation { duration: 180 } }
                    }
                    MouseArea {
                        id: pick
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (!cell.current) Theme.Shizuku.setWallpaper(cell.modelData.path)
                    }
                    Row {
                        x: 10; y: 10; spacing: 6
                        Badge { visible: cell.current; text: "CURRENT"; filled: true }
                        Badge { visible: cell.modelData.kind !== "image"; text: cell.modelData.kind === "video" ? "LIVE" : "GIF" }
                    }
                    Rectangle {   // remove: first click arms, second moves to the bin
                        readonly property bool armed: root.arming === cell.modelData.path
                        visible: !cell.current && (pick.containsMouse || binMa.containsMouse || armed)
                        anchors { right: parent.right; top: parent.top; margins: 8 }
                        height: 28; radius: 8
                        width: armed ? binText.implicitWidth + 18 : 28
                        color: armed ? Theme.Shizuku.rose : Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.8)
                        Text {
                            id: binText
                            anchors.centerIn: parent
                            text: parent.armed ? "Remove?" : "\u{F0A7A}"
                            color: parent.armed ? Theme.Shizuku.bg : Theme.Shizuku.fg
                            font.family: Theme.Fonts.family
                            font.pixelSize: Theme.Fonts.sizeSm
                        }
                        MouseArea {
                            id: binMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (!parent.armed) { root.arming = cell.modelData.path; disarm.restart(); return }
                                root.arming = ""
                                remover.command = [root.script, "remove", cell.modelData.path]
                                remover.running = true
                            }
                        }
                    }
                }
            }
        }

        Text {
            anchors.centerIn: parent
            visible: root.walls.length === 0
            text: lister.running ? "Loading…" : "No wallpapers yet"
            color: Theme.Shizuku.muted
            font.family: Theme.Fonts.family
            font.pixelSize: Theme.Fonts.sizeMd
        }

        DropArea {
            id: drop
            anchors.fill: parent
            onDropped: d => root.add(d.urls.map(u => u.toString()).filter(u => u.startsWith("file://"))
                                       .map(u => decodeURIComponent(u.slice(7))))
        }
        Rectangle {
            anchors.fill: parent
            visible: drop.containsDrag
            radius: 14
            color: Theme.Shizuku.alpha(Theme.Shizuku.peach, 0.18)
            border.width: 2
            border.color: Theme.Shizuku.peach
            Text { anchors.centerIn: parent; text: "Drop to add"; color: Theme.Shizuku.fg; font.family: Theme.Fonts.family; font.pixelSize: 20 }
        }
    }

    component Badge: Rectangle {
        property string text: ""
        property bool filled: false
        width: label.implicitWidth + 14; height: 20; radius: 6
        color: filled ? Theme.Shizuku.peach : Theme.Shizuku.alpha(Theme.Shizuku.bg, 0.8)
        Text {
            id: label
            anchors.centerIn: parent
            text: parent.text
            color: parent.filled ? Theme.Shizuku.bg : Theme.Shizuku.peach
            font.family: Theme.Fonts.family
            font.pixelSize: 10
            font.weight: Font.Bold
            font.letterSpacing: 1.2
        }
    }
}
