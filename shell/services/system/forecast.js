// Open-Meteo hourly forecast into the island's shape: the next hours, today's range, when rain comes; pt-BR condition names.
.pragma library

// pt-BR condition names for WMO codes (the Clima glance's copy), as
// [first code, last code, name] spans.
const NAMES = [
    [0, 0, "Céu limpo"], [1, 1, "Poucas nuvens"], [2, 2, "Parcialmente nublado"], [3, 3, "Nublado"],
    [45, 48, "Neblina"], [51, 57, "Garoa"], [61, 67, "Chuva"], [71, 77, "Neve"], [80, 82, "Chuva"],
    [85, 86, "Neve"], [95, 99, "Tempestade"]
];

function conditionPt(code) {
    const hit = NAMES.find(n => code >= n[0] && code <= n[1]);
    return hit ? hit[2] : "";
}

// Rain-ish codes: drizzle, rain, showers, thunderstorms.
function rainy(code) {
    return (code >= 51 && code <= 67) || (code >= 80 && code <= 82) || code >= 95;
}

// `data` is Open-Meteo's answer with hourly temperature_2m, weather_code,
// precipitation_probability, is_day and daily min and max. Returns
// { hours: [{ hour, code, day, temp, chance }] (the next `count` hours),
//   rainHour (-1 when none in the next 12 h), rainChance (max % over the
//   next 12 h), min, max }.
function parse(data, count) {
    const h = data.hourly;
    const now = data.current ? data.current.time : "";
    let first = h.time.findIndex(t => t > now);
    if (first < 0)
        first = 0;
    const hours = [];
    let rainHour = -1;
    let rainChance = 0;
    for (let i = first; i < Math.min(h.time.length, first + 12); i++) {
        const chance = h.precipitation_probability ? (h.precipitation_probability[i] || 0) : 0;
        const hour = parseInt(h.time[i].slice(11, 13));
        rainChance = Math.max(rainChance, chance);
        if (rainHour < 0 && (chance >= 50 || rainy(h.weather_code[i])))
            rainHour = hour;
        if (hours.length < count)
            hours.push({ hour: hour, code: h.weather_code[i], day: h.is_day ? h.is_day[i] === 1 : true, temp: h.temperature_2m[i], chance: chance });
    }
    const d = data.daily;
    return {
        hours: hours,
        rainHour: rainHour,
        rainChance: rainChance,
        min: d && d.temperature_2m_min ? d.temperature_2m_min[0] : NaN,
        max: d && d.temperature_2m_max ? d.temperature_2m_max[0] : NaN
    };
}
