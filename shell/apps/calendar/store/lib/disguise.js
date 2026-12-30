// Demo mode's calendar: invented titles, people, places and addresses over the island's shapes, stable per real id.
.pragma library
.import "disguise-words.js" as Words
.import "disguise-events.js" as Events

// The accounts with invented addresses (you@work.example,
// you@personal.example, you2@...) and labels; "Work" and "Personal" stay.
function accounts(list) {
    const count = {};
    let other = 0;
    return list.map((a) => {
        const kind = a.kind === "workspace" ? "work" : "personal";
        count[kind] = (count[kind] || 0) + 1;
        const user = count[kind] > 1 ? "you" + count[kind] : "you";
        const generic = a.generic || a.label === "Work" || a.label === "Personal"; // i18n: not text
        return Object.assign({}, a, {
            email: user + "@" + kind + ".example",
            label: generic ? a.label : Words.LABELS[other++ % Words.LABELS.length],
        });
    });
}

// What the events need: invented address and name per real account
// address, and each account's real address (links open as it).
function mask(real, shown) {
    const emails = {},
        owners = {};
    real.forEach((a, i) => {
        emails[a.email.toLowerCase()] = shown[i].email;
        owners[a.id] = a.email;
    });
    return {
        emails: emails,
        owners: owners,
    };
}

// A calendar named after its account (Google's primary is the address)
// or with an invented name; birthdays and holidays keep theirs.
function calendar(c, account) {
    if (Words.GENERIC.test(c.id) || Words.GENERIC.test(c.name)) return c;
    return Object.assign({}, c, {
        name: c.primary ? account.label : Words.pick(Words.CALENDARS, c.id),
    });
}

// People to invite (the guests autocomplete), none of them real.
function guests() {
    return Words.PEOPLE.map((name) => ({
        name: name,
        email: Words.mailOf(name),
    }));
}

function event(e, m) {
    return Events.event(e, m);
}

function spread(events) {
    return Events.spread(events);
}
