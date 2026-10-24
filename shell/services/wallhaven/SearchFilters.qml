// The Wallhaven search's words and filters: categories, ratings, size, ratio, sort and order, as isla-system's search arguments and as the page's summary line.
import QtQuick
import Quickshell

// Kept for the session, never in state.json. Ratings start at safe for
// work only; NSFW needs the API key, so without one it is never sent
// (isla-system clears it too). The size starts at the largest output
// ("2560x1440 and up") until the user types another.
QtObject {
    id: filters

    property string query: ""
    // toplist, date_added, random (the field's three), relevance, views,
    // favorites, hot (the filters' others).
    property string sorting: "toplist"
    property string order: "desc"
    property bool general: true
    property bool anime: true
    property bool people: true
    property bool sfw: true
    property bool sketchy: false
    property bool nsfw: false
    // any, atleast, exact.
    property string sizeMode: "atleast"
    // "WIDTHxHEIGHT" typed by the user, "" for the largest output's.
    property string sizeText: ""
    // Wallhaven's `ratios`: "" any, else a comma list of landscape,
    // portrait and "16x9" style ratios.
    property string ratio: ""

    readonly property string largest: {
        let best = null;
        for (const s of Quickshell.screens) {
            if (!best || s.width * s.height > best.width * best.height)
                best = s;
        }
        return best ? Math.round(best.width) + "x" + Math.round(best.height) : "1920x1080";
    }
    readonly property string size: sizeText !== "" ? sizeText : largest

    function bits(a, b, c) {
        return (a ? "1" : "0") + (b ? "1" : "0") + (c ? "1" : "0");
    }

    // isla-system's wallhavenSearch arguments (PROTOCOL.md, "Wallhaven").
    function args(page, seed) {
        const purity = bits(sfw, sketchy, nsfw);
        return {
            q: query.trim(),
            sorting: sorting,
            order: order,
            categories: bits(general, anime, people),
            purity: purity === "000" ? "100" : purity,
            atleast: sizeMode === "atleast" ? size : "",
            resolutions: sizeMode === "exact" ? size : "",
            ratios: ratio,
            seed: sorting === "random" ? seed : "",
            page: page
        };
    }

    // The head's line: "wallhaven.cc, safe for work, 2560x1440 and up".
    function summary(keyed) {
        const rated = [sfw ? "safe for work" : "", sketchy ? "sketchy" : "", nsfw && keyed ? "NSFW" : ""].filter(w => w);
        const parts = ["wallhaven.cc", rated.length > 0 ? rated.join(" and ") : "safe for work"];
        if (sizeMode === "atleast")
            parts.push(size + " and up");
        else if (sizeMode === "exact")
            parts.push(size + " only");
        const ratios = ratio === "" ? [] : ratio.split(",");
        if (ratios.length === 1)
            parts.push(ratio === "landscape" ? "wide" : ratio === "portrait" ? "portrait" : ratio.replace("x", ":"));
        else if (ratios.length > 1)
            parts.push(ratios.length + " ratios");
        return parts.join(", ");
    }
}
