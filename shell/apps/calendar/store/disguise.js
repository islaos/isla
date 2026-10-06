// Demo mode's calendar: invented titles, people, places and addresses over the island's shapes, stable per real id.
.pragma library

const TITLES = ["Daily standup", "Design review", "1:1 with Ana", "Sprint planning", "Product sync", "Roadmap review", "Customer call", "Weekly planning", "Retro", "Coffee with Marina", "Hiring sync", "Demo prep", "Budget review", "Onboarding session", "Interview", "Marketing sync", "Launch checklist", "Office hours", "Quarterly review", "Brainstorm"];
const MIDDAY = ["Lunch with Lucas", "Team lunch", "Lunch and learn", "Walk and talk"];
const ALL_DAY = ["Team offsite", "Conference", "Release day", "Day off", "Hackathon", "Workshop"];
const PEOPLE = ["Ana Souza", "Lucas Prado", "Marina Costa", "Rafael Lima", "Beatriz Alves", "Pedro Rocha", "Julia Martins", "Thiago Nunes", "Camila Dias", "Bruno Teixeira", "Larissa Melo", "Diego Freitas", "Sofia Ramos", "Gabriel Pinto", "Helena Barros", "Mateus Cardoso"];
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
    for (let i = 0; i < s.length; i++)
        h = Math.imul(h ^ s.charCodeAt(i), 0x01000193) >>> 0;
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
    let h = hash(seed), out = "";
    for (const n of [3, 4, 3]) {
        for (let i = 0; i < n; i++) {
            out += letters[h % letters.length];
            h = Math.imul(h, 0x01000193) + 7 >>> 0;
        }
        out += "-";
    }
    return out.slice(0, -1);
}

// The accounts with invented addresses (you@work.example,
// you@personal.example, you2@...) and labels; "Work" and "Personal" stay.
function accounts(list) {
    const count = {};
    let other = 0;
    return list.map(a => {
        const kind = a.kind === "workspace" ? "work" : "personal";
        count[kind] = (count[kind] || 0) + 1;
        const user = count[kind] > 1 ? "you" + count[kind] : "you";
        const generic = a.label === "Work" || a.label === "Personal";
        return Object.assign({}, a, {
            email: user + "@" + kind + ".example",
            label: generic ? a.label : LABELS[other++ % LABELS.length]
        });
    });
}

// What the events need: invented address and name per real account
// address, and each account's real address (links open as it).
function mask(real, shown) {
    const emails = {}, owners = {};
    real.forEach((a, i) => {
        emails[a.email.toLowerCase()] = shown[i].email;
        owners[a.id] = a.email;
    });
    return {
        emails: emails,
        owners: owners
    };
}

// A calendar named after its account (Google's primary is the address)
// or with an invented name; birthdays and holidays keep theirs.
function calendar(c, account) {
    if (GENERIC.test(c.id) || GENERIC.test(c.name))
        return c;
    return Object.assign({}, c, {
        name: c.primary ? account.label : pick(CALENDARS, c.id)
    });
}

// Invented people for one event: the same real address always gets the
// same one, two people never share one, the accounts are "you".
function people(m) {
    const seen = {}, used = {};
    return function rename(p) {
        const key = String(p.email || p.name || "").toLowerCase();
        if (!key)
            return p;
        if (!seen[key]) {
            const own = m.emails[key];
            let i = hash(key) % PEOPLE.length;
            for (let n = 0; !own && used[i] && n < PEOPLE.length; n++)
                i = (i + 1) % PEOPLE.length;
            used[i] = true;
            seen[key] = own ? {
                name: ME,
                email: own
            } : {
                name: PEOPLE[i],
                email: mailOf(PEOPLE[i])
            };
        }
        return Object.assign({}, p, seen[key], p.comment ? {
            comment: "See you there"
        } : {});
    };
}

function place(real, list, seed) {
    return real ? pick(list, seed) : "";
}

// The call's invented code and address; `real` keeps what Join opens.
function meet(e) {
    if (!e.meetUrl)
        return {};
    const fake = code(e.meetUrl);
    const google = /meet\.google\.com/.test(e.meetUrl);
    return {
        meetCode: e.meetCode ? fake : "",
        meetUrl: (google ? "https://meet.google.com/" : "https://call.example/") + fake
    };
}

// Lunch only at midday, "Focus time" for focus blocks, birthdays of
// invented people.
function title(e, seed) {
    if (e.focus)
        return "Focus time";
    if (/birthday|anivers/i.test(e.calendar))
        return pick(PEOPLE, seed).split(" ")[0] + "'s birthday";
    const h = e.start.getHours();
    return pick(e.allDay ? ALL_DAY : h >= 12 && h < 14 ? MIDDAY : TITLES, seed);
}

// One shaped event (Shape.event over the disguised calendar and account)
// with invented text; times, colours, answers and counts stay.
function event(e, m) {
    const seed = e.recurringEventId || e.id;
    const rename = people(m);
    return Object.assign({}, e, {
        title: title(e, seed),
        location: place(e.location, PLACES, seed + "l"),
        room: place(e.room, ROOMS, seed + "r"),
        description: e.description ? "Agenda and notes in the doc." : "",
        organizer: rename(e.organizer),
        attendees: e.attendees.map(rename),
        invitedAs: rename({
            email: e.invitedAs
        }).email,
        real: {
            account: m.owners[e.accountId] || e.account,
            meetUrl: e.meetUrl,
            meetCode: e.meetCode
        }
    }, meet(e));
}

// Two events of one day never share a title while the list has others
// (the next free one in it); the first of a day keeps its pick.
function spread(events) {
    const used = {};
    for (const e of events) {
        const list = [ALL_DAY, MIDDAY, TITLES].find(l => l.includes(e.title));
        if (!list)
            continue;
        const day = used[e.start.toDateString()] = used[e.start.toDateString()] || {};
        let i = list.indexOf(e.title);
        for (let n = 0; day[list[i]] && n < list.length; n++)
            i = (i + 1) % list.length;
        e.title = list[i];
        day[e.title] = true;
    }
    return events;
}

// People to invite (the guests autocomplete), none of them real.
function guests() {
    return PEOPLE.map(name => ({
                name: name,
                email: mailOf(name)
            }));
}
