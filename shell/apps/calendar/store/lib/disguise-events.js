// Demo mode's events: invented title, place, people and call per event, stable per real id.
.pragma library
.import "disguise-words.js" as Words

// Invented people for one event: the same real address always gets the
// same one, two people never share one, the accounts are "you".
function people(m) {
    const seen = {},
        used = {};
    return function rename(p) {
        const key = String(p.email || p.name || "").toLowerCase();
        if (!key) return p;
        if (!seen[key]) {
            const own = m.emails[key];
            let i = Words.hash(key) % Words.PEOPLE.length;
            for (let n = 0; !own && used[i] && n < Words.PEOPLE.length; n++) i = (i + 1) % Words.PEOPLE.length;
            used[i] = true;
            seen[key] = own
                ? {
                      name: Words.ME,
                      email: own,
                  }
                : {
                      name: Words.PEOPLE[i],
                      email: Words.mailOf(Words.PEOPLE[i]),
                  };
        }
        return Object.assign(
            {},
            p,
            seen[key],
            p.comment
                ? {
                      comment: "See you there", // i18n: not text
                  }
                : {}
        );
    };
}

function place(real, list, seed) {
    return real ? Words.pick(list, seed) : "";
}

// The call's invented code and address; `real` keeps what Join opens.
function meet(e) {
    if (!e.meetUrl) return {};
    const fake = Words.code(e.meetUrl);
    const google = /meet\.google\.com/.test(e.meetUrl);
    return {
        meetCode: e.meetCode ? fake : "",
        meetUrl: (google ? "https://meet.google.com/" : "https://call.example/") + fake,
    };
}

// Lunch only at midday, "Focus time" for focus blocks, birthdays of
// invented people.
function title(e, seed) {
    if (e.focus) return "Focus time"; // i18n: not text
    if (/birthday|anivers/i.test(e.calendar)) return Words.pick(Words.PEOPLE, seed).split(" ")[0] + "'s birthday"; // i18n: not text
    const h = e.start.getHours();
    return Words.pick(e.allDay ? Words.ALL_DAY : h >= 12 && h < 14 ? Words.MIDDAY : Words.TITLES, seed);
}

// One shaped event (Shape.event over the disguised calendar and account)
// with invented text; times, colours, answers and counts stay.
function event(e, m) {
    const seed = e.recurringEventId || e.id;
    const rename = people(m);
    return Object.assign(
        {},
        e,
        {
            title: title(e, seed),
            location: place(e.location, Words.PLACES, seed + "l"),
            room: place(e.room, Words.ROOMS, seed + "r"),
            description: e.description ? "Agenda and notes in the doc." : "", // i18n: not text
            organizer: rename(e.organizer),
            attendees: e.attendees.map(rename),
            invitedAs: rename({
                email: e.invitedAs,
            }).email,
            real: {
                account: m.owners[e.accountId] || e.account,
                meetUrl: e.meetUrl,
                meetCode: e.meetCode,
            },
        },
        meet(e)
    );
}

// Two events of one day never share a title while the list has others
// (the next free one in it); the first of a day keeps its pick.
function spread(events) {
    const used = {};
    for (const e of events) {
        const list = [Words.ALL_DAY, Words.MIDDAY, Words.TITLES].find((l) => l.includes(e.title));
        if (!list) continue;
        const day = (used[e.start.toDateString()] = used[e.start.toDateString()] || {});
        let i = list.indexOf(e.title);
        for (let n = 0; day[list[i]] && n < list.length; n++) i = (i + 1) % list.length;
        e.title = list[i];
        day[e.title] = true;
    }
    return events;
}
