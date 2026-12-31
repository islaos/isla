// The line over the picker's grid: how many tiles of a source it shows, and where they come from.
.pragma library
.import "../../services/i18n/fill.js" as Fill

// "12 images", or "3 of 12 images" while a search shows `shown` of them (-1 without one).
function counted(noun, n, shown) {
    const all = {
        shader: () => qsTrId("wallpaper.count.nShaderS", n),
        video: () => qsTrId("wallpaper.count.nVideoS", n),
        item: () => qsTrId("wallpaper.count.nItemS", n),
        image: () => qsTrId("wallpaper.count.nImageS", n),
    };
    const some = {
        shader: () => qsTrId("wallpaper.count.ofNShaderS", n),
        video: () => qsTrId("wallpaper.count.ofNVideoS", n),
        item: () => qsTrId("wallpaper.count.ofNItemS", n),
        image: () => qsTrId("wallpaper.count.ofNImageS", n),
    };
    return shown < 0 ? all[noun]() : Fill.fill(some[noun](), [shown]);
}

// `noun` is "shader", "video", "item" (the Workshop's) or "image".
function label(noun, n, shown, workshopListed, dir) {
    const count = counted(noun, n, shown);
    if (noun === "shader") return Fill.fill(qsTrId("wallpaper.count.drawnOnTheGpu"), [count]);
    if (noun === "item") return "Steam Workshop" + (workshopListed && n > 0 ? ", " + count : ""); // i18n: not text
    return dir + ", " + count;
}
