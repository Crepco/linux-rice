import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import "../" as Theme

Page {
    id: page
    title: "Sound"
    subtitle: "Pick devices and set each app's volume."

    readonly property var nodes: Pipewire.nodes.values.filter(n => n.audio)
    readonly property var outputs: nodes.filter(n => !n.isStream && n.isSink)
    readonly property var inputs: nodes.filter(n => !n.isStream && !n.isSink)
    readonly property var apps: nodes.filter(n => n.isStream && n.properties["media.class"] === "Stream/Output/Audio")
    PwObjectTracker { objects: page.nodes }

    function nameOf(n) { return n.description || n.nickname || n.name }

    component Volume: Slide {
        property var node
        to: 100
        value: Math.round((node?.audio?.volume ?? 0) * 100)
        format: v => v + "%"
        onPicked: v => { if (node?.audio) { node.audio.volume = v / 100; node.audio.muted = false } }
    }
    component Mute: Chip {
        property var node
        text: node?.audio?.muted ? "\u{F075F}" : "\u{F057E}"
        current: node?.audio?.muted ?? false
        onTapped: if (node?.audio) node.audio.muted = !node.audio.muted
    }

    Section { text: "OUTPUT  ·  speakers and headphones" }
    Repeater {
        model: page.outputs
        Card {
            id: out
            required property var modelData
            readonly property bool current: Pipewire.defaultAudioSink === modelData
            icon: current ? "\u{F012C}" : "\u{F04C3}"
            title: page.nameOf(modelData)
            Mute { node: out.modelData }
            Volume { node: out.modelData }
            Chip { text: out.current ? "In use" : "Use"; current: out.current; onTapped: Pipewire.preferredDefaultAudioSink = out.modelData }
        }
    }
    Section { text: "INPUT  ·  microphones" }
    Repeater {
        model: page.inputs
        Card {
            id: mic
            required property var modelData
            readonly property bool current: Pipewire.defaultAudioSource === modelData
            icon: current ? "\u{F012C}" : "\u{F036C}"
            title: page.nameOf(modelData)
            Mute { node: mic.modelData }
            Volume { node: mic.modelData }
            Chip { text: mic.current ? "In use" : "Use"; current: mic.current; onTapped: Pipewire.preferredDefaultAudioSource = mic.modelData }
        }
    }
    Section { text: "APPS PLAYING SOUND" }
    Repeater {
        model: page.apps
        Card {
            id: app
            required property var modelData
            icon: "\u{F075A}"
            title: modelData.properties["application.name"] || page.nameOf(modelData)
            hint: modelData.properties["media.name"] || ""
            Mute { node: app.modelData }
            Volume { node: app.modelData }
        }
    }
    Text {
        visible: page.apps.length === 0
        text: "Nothing is playing"
        color: Theme.Shizuku.muted
        font.family: Theme.Fonts.family
        font.pixelSize: Theme.Fonts.sizeSm
    }
}
