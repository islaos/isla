pragma Singleton

// PipeWire for the Sound page: the outputs, inputs and app streams, choosing the defaults, and moving an app to another output.
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.services.desktop
import "audio.js" as Words

// Lists of nodes as PipeWire has them; a view that shows their volumes
// tracks them itself (PwObjectTracker) while it is on screen, or their
// volumes read 0. The lists change only when a node comes or goes.
Singleton {
    id: root

    readonly property var nodes: Pipewire.nodes.values
    readonly property var outputs: nodes.filter(n => n.audio && n.isSink && !n.isStream)
    readonly property var inputs: nodes.filter(n => n.audio && !n.isSink && !n.isStream)
    // Apps playing (Stream/Output/Audio); capture streams are not listed.
    readonly property var streams: nodes.filter(n => n.audio && n.isSink && n.isStream)
    readonly property var output: Pipewire.defaultAudioSink
    readonly property var input: Pipewire.defaultAudioSource

    function setOutput(node) {
        if (node)
            Pipewire.preferredDefaultAudioSink = node;
    }

    function setInput(node) {
        if (node)
            Pipewire.preferredDefaultAudioSource = node;
    }

    // The output after `sink` in `outputs`, wrapping (the routing chip).
    function nextOutput(sink) {
        if (outputs.length === 0)
            return null;
        return outputs[(outputs.indexOf(sink) + 1) % outputs.length];
    }

    // The output `stream` plays into now: its link group's target, or null
    // before it links. Pipewire.linkGroups changes only when links come or
    // go, so a binding on it does no work in between.
    function targetOf(stream) {
        const g = Pipewire.linkGroups.values.find(l => l.source === stream && outputs.includes(l.target));
        return g ? g.target : null;
    }

    // Moves `stream` to `sink`. WirePlumber relinks a stream when its
    // `target.object` metadata changes (as pavucontrol's move does through
    // pipewire-pulse). The default output clears it instead, so the app
    // follows the default again; `target.node` is pavucontrol's older key.
    // Only by the sink's serial: a node name may start with "-" and read
    // as one of pw-metadata's options.
    function route(stream, sink) {
        const serial = sink ? Words.prop(sink, "object.serial") : "";
        if (!stream || serial === "")
            return;
        const id = String(stream.id);
        Quickshell.execDetached(["pw-metadata", "-d", id, "target.node"]);
        if (sink === output)
            Quickshell.execDetached(["pw-metadata", "-d", id, "target.object"]);
        else
            Quickshell.execDetached(["pw-metadata", id, "target.object", serial, "Spa:Id"]); // i18n: not text
    }

    function name(node) {
        return Words.deviceName(node);
    }

    function detail(node, input) {
        return Words.deviceDetail(node, input);
    }

    // A Theme.glyph key for a device.
    function glyph(node, input) {
        return Words.deviceGlyph(node, input);
    }

    function appName(stream) {
        return Words.appName(stream);
    }

    // The app's icon from the Isla icon theme, else the one it names.
    function appIcon(stream) {
        const labels = Words.appLabels(stream);
        const themed = AppIcons.lookup(labels);
        if (themed)
            return themed;
        const named = labels.find(l => l !== "" && Quickshell.iconPath(l, true) !== "");
        return named ? Quickshell.iconPath(named, true) : "";
    }
}
