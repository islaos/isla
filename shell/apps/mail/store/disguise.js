// Demo mode's mail: invented addresses, people, subjects, snippets, bodies and labels over the store's shapes, stable per real id.
.pragma library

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
const SUBJECTS = [
    "Weekly update",
    "Notes from today's call",
    "Quick question",
    "Draft for review",
    "Plans for Friday",
    "Your order has shipped",
    "Invoice for October",
    "Welcome aboard",
    "Photos from the trip",
    "Agenda for Monday",
    "Feedback on the proposal",
    "Lunch next week?",
    "Reminder: team offsite",
    "New comment on the doc",
    "Your receipt",
    "Tickets confirmed",
];
const SNIPPETS = [
    "Here is the summary we talked about, with the next steps at the end.",
    "Could you take a look before Thursday? Happy to chat if anything is unclear.",
    "Thanks again for your help, it made a big difference.",
    "Attached is the latest version with the changes from the review.",
    "Let me know what works for you and I'll send an invite.",
    "Your package is on its way and should arrive in two days.",
];
const LABELS = ["Projects", "Travel", "Receipts", "Family", "Club", "Newsletters"];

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

// An invented person for a real one; "me" stays "me".
function person(p) {
    if (!p || p.name === "me") return p;
    const name = pick(PEOPLE, String(p.email || p.name).toLowerCase());
    return {
        name: name,
        email: name.split(" ")[0].toLowerCase() + "@example.com",
    };
}

function label(name) {
    return pick(LABELS, name);
}

// The accounts with invented addresses (you@personal.example, ...).
function accounts(list) {
    const count = {};
    return list.map((a) => {
        const kind = a.kind === "workspace" ? "work" : "personal";
        count[kind] = (count[kind] || 0) + 1;
        return Object.assign({}, a, {
            email: (count[kind] > 1 ? "you" + count[kind] : "you") + "@" + kind + ".example",
            reason: "",
        });
    });
}

function boxes(list) {
    return list.map((b) =>
        b.role === "label"
            ? Object.assign({}, b, {
                  name: label(b.name),
              })
            : b
    );
}

function thread(t) {
    return Object.assign({}, t, {
        subject: pick(SUBJECTS, t.id),
        snippet: pick(SNIPPETS, t.id),
        people: t.people.map(person),
        labels: t.labels.map(label),
    });
}

function threads(list) {
    return list.map(thread);
}

function message(m, subject) {
    const text = pick(SNIPPETS, m.id);
    return Object.assign({}, m, {
        from: person(m.from),
        to: m.to.map(person),
        cc: m.cc.map(person),
        replyTo: m.replyTo.map(person),
        subject: subject,
        snippet: text,
        text: text + "\n\n" + pick(PEOPLE, m.id).split(" ")[0],
        html: "",
        remoteImages: false,
        attachments: m.attachments.map((a) =>
            Object.assign({}, a, {
                name: "Attachment " + (a.index + 1),
            })
        ),
        unsubscribe: "",
    });
}

// The reader's {thread, messages}.
function open(o) {
    const t = thread(o.thread);
    return {
        thread: t,
        messages: o.messages.map((m) => message(m, t.subject)),
    };
}

function contacts(list) {
    return list.map(person);
}
