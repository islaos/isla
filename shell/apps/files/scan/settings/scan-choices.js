// Segmented-control options for the scan settings: resolutions, colors and file formats.
.pragma library

// The usual steps only; a scanner listing every step would not fit the column.
function resolutionOptions(caps, resolution) {
    if (!caps)
        return [];
    return (caps.resolutions || []).filter(r => [100, 150, 200, 300, 600].includes(r) || r === resolution).slice(-5).map(r => ({
                "value": r,
                "label": String(r)
            }));
}

const colorLabels = {
    "color": "Color",
    "gray": "Gray",
    "bw": "Black and white"
};

function colorOptions(caps) {
    if (!caps)
        return [];
    return (caps.colors || []).map(c => ({
                "value": c,
                "label": colorLabels[c] || c
            }));
}

function formatOptions() {
    return [
        {
            "value": "pdf",
            "label": "PDF"
        },
        {
            "value": "jpeg",
            "label": "JPEG"
        },
        {
            "value": "png",
            "label": "PNG"
        }
    ];
}
