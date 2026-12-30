// The line over the picker's grid: how many tiles of a source it shows, and where they come from.
.pragma library
.import "../../services/i18n/fill.js" as Fill

// "12 images", or "3 of 12 images" while a search shows `shown` of them (-1 without one).
function counted(noun, n, shown) {
    const all = {
        shader: () => qsTr("%n shader(s)", "", n),
        video: () => qsTr("%n video(s)", "", n),
        item: () => qsTr("%n item(s)", "", n),
        image: () => qsTr("%n image(s)", "", n),
    };
    const some = {
        shader: () => qsTr("%1 of %n shader(s)", "", n),
        video: () => qsTr("%1 of %n video(s)", "", n),
        item: () => qsTr("%1 of %n item(s)", "", n),
        image: () => qsTr("%1 of %n image(s)", "", n),
    };
    return shown < 0 ? all[noun]() : Fill.fill(some[noun](), [shown]);
}

// `noun` is "shader", "video", "item" (the Workshop's) or "image".
function label(noun, n, shown, workshopListed, dir) {
    const count = counted(noun, n, shown);
    if (noun === "shader") return Fill.fill(qsTr("%1, drawn on the GPU"), [count]);
    if (noun === "item") return "Steam Workshop" + (workshopListed && n > 0 ? ", " + count : ""); // i18n: not text
    return dir + ", " + count;
}
