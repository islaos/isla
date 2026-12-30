// Demo mode's word lists and the stable picks over them: names, places, rooms, a Meet like code.
.pragma library

const TITLES = [
    "Daily standup", // i18n: not text
    "Design review", // i18n: not text
    "1:1 with Ana", // i18n: not text
    "Sprint planning", // i18n: not text
    "Product sync", // i18n: not text
    "Roadmap review", // i18n: not text
    "Customer call", // i18n: not text
    "Weekly planning", // i18n: not text
    "Retro", // i18n: not text
    "Coffee with Marina", // i18n: not text
    "Hiring sync", // i18n: not text
    "Demo prep", // i18n: not text
    "Budget review", // i18n: not text
    "Onboarding session", // i18n: not text
    "Interview", // i18n: not text
    "Marketing sync", // i18n: not text
    "Launch checklist", // i18n: not text
    "Office hours", // i18n: not text
    "Quarterly review", // i18n: not text
    "Brainstorm", // i18n: not text
];
const MIDDAY = ["Lunch with Lucas", "Team lunch", "Lunch and learn", "Walk and talk"]; // i18n: not text
const ALL_DAY = ["Team offsite", "Conference", "Release day", "Day off", "Hackathon", "Workshop"]; // i18n: not text
const PEOPLE = [
    "Ana Souza", // i18n: not text
    "Lucas Prado", // i18n: not text
    "Marina Costa", // i18n: not text
    "Rafael Lima", // i18n: not text
    "Beatriz Alves", // i18n: not text
    "Pedro Rocha", // i18n: not text
    "Julia Martins", // i18n: not text
    "Thiago Nunes", // i18n: not text
    "Camila Dias", // i18n: not text
    "Bruno Teixeira", // i18n: not text
    "Larissa Melo", // i18n: not text
    "Diego Freitas", // i18n: not text
    "Sofia Ramos", // i18n: not text
    "Gabriel Pinto", // i18n: not text
    "Helena Barros", // i18n: not text
    "Mateus Cardoso", // i18n: not text
];
const PLACES = ["Cafe Central", "Main office", "Coworking Vila", "Studio 3", "Auditorium", "Library"]; // i18n: not text
const ROOMS = ["Room 2", "Room 4", "Board room", "Focus room", "Room 7"]; // i18n: not text
const CALENDARS = ["Team", "Projects", "Family", "Gym", "Travel", "Side project"]; // i18n: not text
const LABELS = ["Studio", "Side project", "Club", "Family"]; // i18n: not text
const GENERIC = /birthday|holiday|feriado|anivers|#contacts@|#holiday@/i;
const ME = "Alex Morgan"; // i18n: not text

// FNV-1a, the same as Demo.pick.
function hash(seed) {
    let h = 0x811c9dc5;
    const s = String(seed);
    for (let i = 0; i < s.length; i++) h = Math.imul(h ^ s.charCodeAt(i), 0x01000193) >>> 0;
    return h;
}

function pick(list, seed) {
    return list[hash(seed) % list.length];
}

function mailOf(name) {
    return name.split(" ")[0].toLowerCase() + "@example.com";
}

// A Meet like code ("abc-defg-hij") for `seed`.
function code(seed) {
    const letters = "abcdefghijkmnopqrstuvwxyz";
    let h = hash(seed),
        out = "";
    for (const n of [3, 4, 3]) {
        for (let i = 0; i < n; i++) {
            out += letters[h % letters.length];
            h = (Math.imul(h, 0x01000193) + 7) >>> 0;
        }
        out += "-";
    }
    return out.slice(0, -1);
}
