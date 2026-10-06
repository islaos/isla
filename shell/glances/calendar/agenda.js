// Agenda copy for the Calendário glance: pt-BR day names, "em 18 min", the day's summary line.
.pragma library

const DAYS = ["domingo", "segunda", "terça", "quarta", "quinta", "sexta", "sábado"];
const MONTHS = ["janeiro", "fevereiro", "março", "abril", "maio", "junho", "julho", "agosto", "setembro", "outubro", "novembro", "dezembro"];

function pad(n) {
    return String(n).padStart(2, "0");
}

function hm(date) {
    return date ? pad(date.getHours()) + ":" + pad(date.getMinutes()) : "";
}

// "TER".
function dayShort(date) {
    return DAYS[date.getDay()].slice(0, 3).toUpperCase();
}

// "quarta".
function dayName(date) {
    return DAYS[date.getDay()];
}

// "Terça, 6 de outubro".
function longDate(date) {
    const d = DAYS[date.getDay()];
    return d.charAt(0).toUpperCase() + d.slice(1) + ", " + date.getDate() + " de " + MONTHS[date.getMonth()];
}

// How far `e` is from `now` (ms): "em 18 min", "em 2 h", "agora", "amanhã".
function until(e, now) {
    if (!e)
        return "";
    const left = e.start.getTime() - now;
    if (left <= 0)
        return "agora";
    const start = e.start;
    const today = new Date(now);
    if (start.getDate() !== today.getDate() || start.getMonth() !== today.getMonth())
        return "amanhã";
    const min = Math.max(1, Math.ceil(left / 60000));
    return min < 60 ? "em " + min + " min" : "em " + Math.floor(min / 60) + " h";
}

// Today's line under the date: "3 pela frente, livre depois das 18:45".
function summary(today, now) {
    const ahead = today.filter(e => !e.allDay && e.end.getTime() > now);
    if (ahead.length === 0)
        return "nada mais hoje";
    const last = ahead.reduce((a, e) => e.end > a ? e.end : a, ahead[0].end);
    return ahead.length + " pela frente, livre depois das " + hm(last);
}

// "Entrar na Daily": the first word of the title.
function joinLabel(e) {
    const word = (e.title || "").split(/\s+/)[0] || "reunião";
    return "Entrar na " + word;
}

function isMeet(e) {
    return !!(e && (e.meetUrl || e.meetCode));
}
