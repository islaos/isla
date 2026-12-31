// Sunrise and sunset for a day and a place, computed locally (the sunrise equation, NOAA's approximations), for night light's schedule.
.pragma library

const rad = Math.PI / 180;

function julianOf(ms) {
    return ms / 86400000 + 2440587.5;
}

function msOf(julian) {
    return (julian - 2440587.5) * 86400000;
}

// The sunrise and sunset (ms since the epoch) of the solar day nearest to
// `dayMs` at latitude `lat`, longitude `lon` (degrees, east positive).
// Accurate to a minute or two. In a polar day or night the sun never
// crosses the horizon: `{ polar: "day" }` or `{ polar: "night" }`.
function times(dayMs, lat, lon) {
    const n = Math.round(julianOf(dayMs) - 2451545.0 + 0.0008);
    const mean = n - lon / 360;
    const anomaly = (357.5291 + 0.98560028 * mean) % 360;
    const m = anomaly * rad;
    const center = 1.9148 * Math.sin(m) + 0.02 * Math.sin(2 * m) + 0.0003 * Math.sin(3 * m);
    const ecliptic = ((anomaly + center + 180 + 102.9372) % 360) * rad;
    const transit = 2451545.0 + mean + 0.0053 * Math.sin(m) - 0.0069 * Math.sin(2 * ecliptic);
    const declination = Math.asin(Math.sin(ecliptic) * Math.sin(23.4397 * rad));
    const phi = lat * rad;
    const cosHour =
        (Math.sin(-0.833 * rad) - Math.sin(phi) * Math.sin(declination)) / (Math.cos(phi) * Math.cos(declination));
    if (cosHour < -1) return { polar: "day" }; // i18n: not text
    if (cosHour > 1) return { polar: "night" }; // i18n: not text
    const hour = Math.acos(cosHour) / rad;
    return {
        sunrise: msOf(transit - hour / 360),
        sunset: msOf(transit + hour / 360),
    };
}
