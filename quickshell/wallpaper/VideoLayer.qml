// Looping, muted video. Loaded through a Loader so the shell still starts
// when QtMultimedia (qt6-multimedia) isn't installed.
import QtQuick
import QtMultimedia

Item {
    id: root
    property string path: ""
    property bool playing: true
    signal ready()

    MediaPlayer {
        id: mp
        source: root.path ? "file://" + root.path : ""
        loops: MediaPlayer.Infinite
        videoOutput: out
        onMediaStatusChanged: if (mediaStatus === MediaPlayer.BufferedMedia || mediaStatus === MediaPlayer.LoadedMedia) root.ready()
    }
    // path arrives after creation (set by the Loader), so start playback then
    onPathChanged: if (path && playing) Qt.callLater(mp.play)
    onPlayingChanged: playing ? mp.play() : mp.pause()

    VideoOutput {
        id: out
        anchors.fill: parent
        fillMode: VideoOutput.PreserveAspectCrop
    }
}
