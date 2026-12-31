pragma Singleton
pragma ComponentBehavior: Bound

// Apps reading a camera or a screen share through PipeWire: the nodes fed by a Video/Source, each with its app's name; for the in-use dots and the Control center's "In use" group.
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.services.privacy.grants
import qs.share
import "../audio/audio.js" as Words
import "apps.js" as Apps

// Follows PipeWire's node and link lists like Captures, never polls: a
// change schedules one update after the event (Qt.callLater). A
// Video/Source is a screen share when xdg-desktop-portal-hyprland made
// it, else a camera (a V4L2 or libcamera node, or a virtual camera).
// xdph 1.4 names its stream through pw_stream_new, which PipeWire puts in
// `media.name` (`xdph-streaming-<random>`), and leaves `node.name` its
// own (`xdg-desktop-portal-hyprland`): either says share. Whoever is
// linked from one reads it: an app's video stream (Stream/Input/Video),
// which Quickshell leaves untyped. Sources and readers are bound
// (PwObjectTracker), since Quickshell fills a node's properties only once
// something binds it, and their properties arriving schedule another
// update.
Singleton {
    id: root

    // Every Video/Source with a reader, and every reader.
    property var sources: []
    property var consumers: []
    // [{key, app}], one per reader: `key` is "pw:<node id>", `app` its
    // name made safe to show.
    property var cameras: []
    property var screens: []

    function isShare(source) {
        return Words.prop(source, "media.name").startsWith("xdph-streaming-") || String(source.name).includes("xdg-desktop-portal-hyprland");
    }

    // The reader's app. Isla's own process reading is one of its web apps:
    // a share is named by the share picker's grant, a camera by the web
    // app given the camera (WebCamera).
    function appOf(node, share) {
        const own = Number(Words.prop(node, "application.process.id")) === Quickshell.processId;
        if (own && share)
            return SharePicker.shared && SharePicker.shared.app ? SharePicker.shared.app : "Isla"; // i18n: not text
        if (own)
            return WebCamera.app;
        return Apps.safe(Words.appName(node));
    }

    function same(a, b) {
        return a.length === b.length && a.every((n, i) => n === b[i]);
    }

    function update() {
        const groups = Pipewire.linkGroups.values.filter(g => g.source && g.target && g.source.type === PwNodeType.VideoSource);
        const srcs = [];
        const all = [];
        const cams = [];
        const shares = [];
        for (const g of groups) {
            if (!srcs.includes(g.source))
                srcs.push(g.source);
            if (all.includes(g.target))
                continue;
            all.push(g.target);
            const share = isShare(g.source);
            (share ? shares : cams).push({
                key: "pw:" + g.target.id,
                app: appOf(g.target, share)
            });
        }
        if (!same(srcs, sources))
            sources = srcs;
        if (!same(all, consumers))
            consumers = all;
        if (JSON.stringify(cams) !== JSON.stringify(cameras))
            cameras = cams;
        if (JSON.stringify(shares) !== JSON.stringify(screens))
            screens = shares;
    }

    function schedule() {
        Qt.callLater(update);
    }

    Component.onCompleted: schedule()

    Connections {
        target: Pipewire.nodes

        function onValuesChanged() {
            root.schedule();
        }
    }

    Connections {
        target: Pipewire.linkGroups

        function onValuesChanged() {
            root.schedule();
        }
    }

    Connections {
        target: SharePicker

        function onSharedChanged() {
            root.schedule();
        }
    }

    Connections {
        target: WebCamera

        function onAppChanged() {
            root.schedule();
        }
    }

    PwObjectTracker {
        objects: root.sources.concat(root.consumers)
    }

    // One per list, each on its own property as in Captures: an
    // Instantiator over a list built in its binding (a concat) crashed Qt
    // creating a delegate's required properties while PipeWire changed.
    Instantiator {
        model: root.sources

        delegate: Connections {
            id: sourceWatch

            required property var modelData

            target: sourceWatch.modelData

            function onPropertiesChanged() {
                root.schedule();
            }
        }
    }

    Instantiator {
        model: root.consumers

        delegate: Connections {
            id: readerWatch

            required property var modelData

            target: readerWatch.modelData

            function onPropertiesChanged() {
                root.schedule();
            }
        }
    }
}
