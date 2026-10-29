// A reply, reply all or forward draft prefilled from the message it answers: recipients without the account itself, Re: or Fwd: subject.
.pragma library
.import "../mail-format.js" as F

function same(a, b) {
    return String(a || "").toLowerCase() === String(b || "").toLowerCase();
}

function without(list, emails) {
    const out = [];
    for (const p of list || []) {
        if (!p || !p.email || emails.some(e => same(e, p.email)) || out.some(o => same(o.email, p.email)))
            continue;
        out.push({
            name: p.name || "",
            email: p.email
        });
    }
    return out;
}

// Who a reply goes to: Reply-To, else the sender; a message the account
// sent itself is answered to its own recipients.
function replyTo(msg, me) {
    if (msg.from && same(msg.from.email, me))
        return without(msg.to, [me]);
    const to = msg.replyTo && msg.replyTo.length ? msg.replyTo : [msg.from];
    return without(to, [me]);
}

// mode "reply" | "replyAll" | "forward"; msg the Message answered; me the account's address.
function make(mode, msg, me) {
    const to = mode === "forward" ? [] : replyTo(msg, me);
    const cc = mode === "replyAll" ? without((msg.to || []).concat(msg.cc || []), [me].concat(to.map(p => p.email))) : [];
    return {
        mode: mode,
        source: msg.id,
        to: to,
        cc: cc,
        bcc: [],
        subject: F.subjectFor(mode, msg.subject),
        text: ""
    };
}

// A typed address worth sending to.
function isAddress(text) {
    return /^[^\s@<>]+@[^\s@<>]+\.[^\s@<>]+$/.test(String(text || "").trim());
}
