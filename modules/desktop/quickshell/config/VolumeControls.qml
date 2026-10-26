pragma ComponentBehavior: Bound

import Quickshell.Services.Pipewire
import QtQuick

// Loopbacks expose a sink and a <name>_playback stream; follow the Default
// playback links to find its hardware sink. Only unbound-safe fields are read,
// since the playback node is never bound and its properties are unavailable.
Column {
    id: root

    // Playback streams can also report isSink and share the sink description.
    function sinkByName(wanted) {
        const nodes = Pipewire.nodes.values;
        for (let i = 0; i < nodes.length; i++) {
            const nd = nodes[i];
            if (nd.isSink && !nd.isStream && (nd.name === wanted || nd.description === wanted || nd.nickname === wanted))
                return nd;
        }
        return null;
    }

    // Module-loopback names the playback sibling <sink name>_playback.
    function loopbackPlayback(sink) {
        if (!sink)
            return null;
        const wanted = sink.name + "_playback";
        const nodes = Pipewire.nodes.values;
        for (let i = 0; i < nodes.length; i++) {
            const nd = nodes[i];
            if (nd.isStream && nd.name === wanted)
                return nd;
        }
        return null;
    }

    readonly property var defaultSink: root.sinkByName("Default")
    readonly property var playback: root.loopbackPlayback(root.defaultSink)

    readonly property var masterSink: {
        const p = root.playback;
        if (!p)
            return null;
        const lgs = Pipewire.linkGroups.values;
        for (let i = 0; i < lgs.length; i++) {
            const lg = lgs[i];
            if (lg.source && lg.source.id === p.id && lg.target && lg.target.isSink)
                return lg.target;
        }
        return null;
    }

    // Hardware master followed by Chat, Music, and Default virtual outputs.
    readonly property var rows: [
        {
            node: root.masterSink,
            icon: "\uf028"
        },
        {
            node: root.sinkByName("Chat"),
            icon: "\uf075"
        },
        {
            node: root.sinkByName("Music"),
            icon: "\uf001"
        },
        {
            node: root.defaultSink,
            icon: "\uf11b"
        }
    ]

    // Keep audio properties live for each slider.
    PwObjectTracker {
        objects: root.rows.map(r => r.node).filter(n => n)
    }

    padding: Style.volPopupPad
    spacing: Style.volSliderSpacing

    Repeater {
        model: root.rows

        delegate: VolumeSlider {
            required property var modelData

            visible: modelData.node !== null
            node: modelData.node
            icon: modelData.icon
        }
    }

    OutputSelector {
        current: root.masterSink
        rowWidth: Style.volRowWidth
    }
}
