// The list's row heights and what fits in them: the steps, the preview box and the glyph.
.pragma library

const steps = [40, 64, 96, 144, 216, 320];
const usual = 64;
const compact = steps[0];
const largest = steps[steps.length - 1];

function hasPreview(entry) {
    return entry.kind === "image" || entry.kind === "video" || entry.kind === "pdf";
}

// One step "in" or "out" from `height`, held at the ends; `usual` for "reset".
function stepped(height, way) {
    if (way === "reset") return usual;
    if (way === "in") return steps.find((s) => s > height) ?? largest;
    return steps.filter((s) => s < height).pop() ?? compact;
}

// The preview's box in a row: 4:3, never past 40% of the list's width, so
// the name keeps its room. A folder with no previews keeps the 20 px glyph.
function box(height, listWidth, previews) {
    if (!previews) return { w: 20, h: 20 };
    const h = height - 8;
    return { w: Math.round(Math.min((h * 4) / 3, listWidth * 0.4)), h };
}

// The kind's glyph grows less than the row, so folders stay quiet beside pictures.
function glyph(height) {
    return Math.min(44, Math.round(height * 0.45));
}
