// One wallpaper: still image, animated gif or looping video.
// Emits ready() once there is something to show, so the swap can fade in.
import QtQuick

Item {
    id: root
    property string path: ""
    property string kind: "image"
    property string still: ""
    property bool playing: true
    signal ready()
    anchors.fill: parent

    Image {
        anchors.fill: parent
        visible: root.kind === "image" || (root.kind === "video" && video.status !== Loader.Ready)
        source: root.kind === "image" ? "file://" + root.path
              : root.kind === "video" && video.status !== Loader.Ready ? "file://" + root.still : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        sourceSize.width: root.width; sourceSize.height: root.height
        onStatusChanged: if (status === Image.Ready && root.kind === "image") root.ready()
    }

    AnimatedImage {
        anchors.fill: parent
        visible: root.kind === "gif"
        source: visible ? "file://" + root.path : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        playing: root.playing
        onStatusChanged: if (status === Image.Ready) root.ready()
    }

    Loader {
        id: video
        anchors.fill: parent
        active: root.kind === "video"
        source: "VideoLayer.qml"
        onLoaded: { item.path = root.path; item.playing = Qt.binding(() => root.playing) }
        onStatusChanged: if (status === Loader.Error) root.ready()   // no QtMultimedia → still frame
        Connections { target: video.item; ignoreUnknownSignals: true; function onReady() { root.ready() } }
    }
    Timer { running: root.kind === "video"; interval: 1500; onTriggered: root.ready() }   // never hang on a slow decode
}
