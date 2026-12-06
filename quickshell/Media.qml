pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// Active MPRIS player shared by the dashboard. Prefers the one you picked,
// then whatever is playing, then any controllable player.
Singleton {
    id: root
    property string chosenId: ""
    readonly property var players: Mpris.players.values
    readonly property var player: players.find(p => p.identity === chosenId)
        ?? players.find(p => p.isPlaying)
        ?? players.find(p => p.canControl)
        ?? players[0] ?? null

    readonly property bool playing: player?.isPlaying ?? false
    readonly property string title: player?.trackTitle || "No media"
    readonly property string artist: player?.trackArtist || ""
    readonly property string album: player?.trackAlbum || ""
    readonly property string art: player?.trackArtUrl || ""
    readonly property real length: player?.length ?? 0
    readonly property real position: player?.position ?? 0
    readonly property real progress: length > 0 ? Math.min(1, position / length) : 0

    // MPRIS doesn't push position updates — poke it while playing
    Timer {
        interval: 1000; repeat: true
        running: root.playing
        onTriggered: if (root.player) root.player.positionChanged()
    }

    function fmt(s) {
        if (!isFinite(s) || s < 0) s = 0
        const m = Math.floor(s / 60), x = Math.floor(s % 60)
        return m + ":" + String(x).padStart(2, "0")
    }
}
