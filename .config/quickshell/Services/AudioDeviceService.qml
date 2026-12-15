pragma Singleton

import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root

    readonly property bool ready: Pipewire.ready
    readonly property var nodes: Pipewire.nodes

    function isMonitorSource(node) {
        if (!node)
            return false;
        const name = String(node.name || "").toLowerCase();
        const description = String(node.description || "").toLowerCase();
        return name.endsWith(".monitor") || description.startsWith("monitor of ");
    }

    function isSelectable(node, output) {
        if (!node || node.isStream || node.audio === null)
            return false;
        if (output)
            return node.isSink;
        return !node.isSink && !isMonitorSource(node);
    }

    function displayName(node) {
        if (!node)
            return "No audio device";
        return node.description || node.nickname || node.name || "Audio device";
    }

    function setDefault(node, output) {
        if (!ready || !isSelectable(node, output))
            return false;
        if (output)
            Pipewire.preferredDefaultAudioSink = node;
        else
            Pipewire.preferredDefaultAudioSource = node;
        return true;
    }

    function toggleMute(node) {
        if (!node || !node.audio)
            return false;
        node.audio.muted = !node.audio.muted;
        return true;
    }
}
