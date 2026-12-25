// Scan caps: keeps the resolution and color when the chosen scanner supports them.

// Takes a scanner's caps, keeping the resolution and color if it has them.
function apply(ctrl, result) {
    ctrl.caps = result;
    const resolutions = result.resolutions || [];
    if (!resolutions.includes(ctrl.resolution) && resolutions.length > 0)
        ctrl.resolution = resolutions.reduce(
            (best, r) => (Math.abs(r - 300) < Math.abs(best - 300) ? r : best),
            resolutions[0]
        );
    const colors = result.colors || [];
    if (!colors.includes(ctrl.color) && colors.length > 0) ctrl.color = colors[0];
}
