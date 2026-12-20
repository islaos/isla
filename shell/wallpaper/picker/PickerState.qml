pragma ComponentBehavior: Bound

// The Wallpaper picker's state: the source kind, the monitors it sets, the derived lists and labels, which buttons work, and the pick and step actions. The views that supply the grid, the search and the switches are set by WallpaperPicker.
import QtQuick
import qs.services.wallpaper
import qs.services.workshop
import qs.ui
import qs.wallpaper.shader
import qs.wallpaper.video

// Behaviour is unchanged from the picker it was split from; see
// WallpaperPicker for the keys and the Workshop notes.
Reveal {
    id: picker

    property string target: ""
    property string focusStop: ""
    readonly property var outputs: Wallpaper.outputs

    onOutputsChanged: {
        if (target !== "" && !outputs.includes(target))
            target = "";
    }

    readonly property bool owner: Wallpaper.enabled
    readonly property bool canShade: owner && ShaderKit.ok
    readonly property bool canPlay: owner && VideoKit.ok
    // "images", "shaders", "videos" or "workshop"; it opens on what the
    // first output shows.
    property string kind: {
        const motion = Wallpaper.motionFor(Wallpaper.outputs[0]);
        if (motion?.kind === "shader" && canShade)
            return "shaders";
        if (motion?.kind === "video" && canPlay)
            return WorkshopSource.owns(motion.source) ? "workshop" : "videos";
        return "images";
    }
    // A Features row asked for a source (Wallpaper.startKind): taken once.
    Component.onCompleted: {
        const asked = Wallpaper.startKind;
        Wallpaper.startKind = "";
        if (asked === "shaders" && canShade || asked === "videos" && canPlay)
            kind = asked;
    }
    readonly property bool shading: canShade && kind === "shaders"
    readonly property bool playingVideos: canPlay && kind === "videos"
    readonly property bool workshop: canPlay && kind === "workshop"
    readonly property bool moving: shading || playingVideos || workshop
    readonly property var images: Wallpaper.images
    readonly property var videos: Wallpaper.videos
    readonly property var all: shading ? Shaders.list : playingVideos ? videos : workshop ? WorkshopSource.items : images
    property string query: ""
    // The tiles shown: those of `all` the search matches.
    property int count: 0
    readonly property real tileWidth: Math.floor((picker.width - 16) / 3)
    readonly property string current: Wallpaper.pathFor(target || Wallpaper.outputs[0])
    readonly property string currentMotion: canShade || canPlay ? (Wallpaper.motionFor(target || Wallpaper.outputs[0])?.source ?? "") : ""
    // The moving sources Previous, Next and Random step through.
    readonly property var steps: shading ? Shaders.list.map(s => "shader:" + s.name) : playingVideos ? videos.map(v => v.path) : WorkshopSource.playable.map(i => i.path)
    // The buttons that work now, by their place: Previous, Next, Random,
    // then Browse Wallhaven (images) or Browse Workshop.
    readonly property var buttons: moving ? (steps.length > 0 ? [0, 1, 2] : []).concat(workshop ? [3] : []) : owner && images.length > 0 ? [0, 1, 2, 3] : [3]
    // Set by the picker that owns the search, the grid and the playback group.
    property var playback: null
    property var findField: null
    property var gridView: null
    property var sourceSwitch: null
    property var targetSwitch: null
    readonly property string label: {
        const noun = shading ? "shader" : playingVideos ? "video" : workshop ? "item" : "image";
        const n = all.length;
        const count = query !== "" ? picker.count + " of " + n + " " + noun + "s" : n === 1 ? "1 " + noun : n + " " + noun + "s";
        if (shading)
            return count + ", drawn on the GPU";
        if (workshop)
            return "Steam Workshop" + (WorkshopSource.loaded && n > 0 ? ", " + count : "");
        return Wallpaper.dirLabel + ", " + count;
    }

    // Browse Wallhaven ("wallhaven") or Browse Workshop ("workshop").
    signal browse(string page)

    function stepTarget(dir) {
        targetSwitch.move(dir);
    }

    function stepSource(dir) {
        sourceSwitch.move(dir);
    }

    function reveal(i) {
        gridView.positionViewAtIndex(i, GridView.Contain);
    }

    // Tile `i` of the grid shown.
    function pick(i) {
        const entry = gridView.entry(i);
        if (!entry)
            return;
        if (shading)
            Wallpaper.setMotion("shader:" + entry.name, target);
        else if (playingVideos || (workshop && entry.playable))
            Wallpaper.setMotion(entry.path, target);
        else if (!workshop)
            Wallpaper.set(entry.path, target);
    }

    // Previous, Next, Random, or the Browse button (0 to 3).
    function press(button) {
        if (button === 3)
            browse(workshop ? "workshop" : "wallhaven");
        else if (moving)
            Wallpaper.stepAmong(steps, target, [-1, 1, 0][button]);
        else if (button === 0)
            Wallpaper.previous(target);
        else if (button === 1)
            Wallpaper.next(target);
        else
            Wallpaper.random(target);
    }

}
