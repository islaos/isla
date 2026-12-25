// Demo mode's word lists and the stable picks over them: names, places, rooms, a Meet like code.
.pragma library

const TITLES = [
    "Daily standup",
    "Design review",
    "1:1 with Ana",
    "Sprint planning",
    "Product sync",
    "Roadmap review",
    "Customer call",
    "Weekly planning",
    "Retro",
    "Coffee with Marina",
    "Hiring sync",
    "Demo prep",
    "Budget review",
    "Onboarding session",
    "Interview",
    "Marketing sync",
    "Launch checklist",
    "Office hours",
    "Quarterly review",
    "Brainstorm",
];
const MIDDAY = ["Lunch with Lucas", "Team lunch", "Lunch and learn", "Walk and talk"];
const ALL_DAY = ["Team offsite", "Conference", "Release day", "Day off", "Hackathon", "Workshop"];
const PEOPLE = [
    "Ana Souza",
    "Lucas Prado",
    "Marina Costa",
    "Rafael Lima",
    "Beatriz Alves",
    "Pedro Rocha",
    "Julia Martins",
    "Thiago Nunes",
    "Camila Dias",
    "Bruno Teixeira",
    "Larissa Melo",
    "Diego Freitas",
    "Sofia Ramos",
    "Gabriel Pinto",
    "Helena Barros",
    "Mateus Cardoso",
];
const PLACES = ["Cafe Central", "Main office", "Coworking Vila", "Studio 3", "Auditorium", "Library"];
const ROOMS = ["Room 2", "Room 4", "Board room", "Focus room", "Room 7"];
const CALENDARS = ["Team", "Projects", "Family", "Gym", "Travel", "Side project"];
const LABELS = ["Studio", "Side project", "Club", "Family"];
const GENERIC = /birthday|holiday|feriado|anivers|#contacts@|#holiday@/i;
const ME = "Alex Morgan";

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
