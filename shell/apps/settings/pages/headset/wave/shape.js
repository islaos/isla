// The drawn voice: 28 bar heights (0..1); the quiet ones are the background noise.
.pragma library

const HEIGHTS = [
    0.1, 0.14, 0.5, 0.9, 0.7, 1, 0.6, 0.3, 0.12, 0.1, 0.16, 0.45, 0.8, 0.55, 0.95, 0.7, 0.4, 0.15, 0.1, 0.12, 0.1, 0.6,
    0.85, 0.5, 0.7, 0.35, 0.18, 0.1,
];

// Muted, all flat; noise reduction takes the quiet bars down.
function level(i, muted, noiseCut) {
    if (muted) return 0.06;
    const height = HEIGHTS[i];
    if (height >= 0.2) return height;
    return noiseCut ? 0.06 : 0.28;
}
