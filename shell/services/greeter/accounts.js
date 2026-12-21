// The accounts a person can sign in as, from /etc/passwd's text: ordinary users (uid 1000 to 59999) with a real shell. The name shown is the GECOS name when there is one, else the login capitalised.
.pragma library

function display(login, gecos) {
    const full = (gecos || "").split(",")[0].trim();
    return full !== "" ? full : login.charAt(0).toUpperCase() + login.slice(1);
}

function parse(text) {
    const out = [];
    for (const line of text.split("\n")) {
        const f = line.split(":");
        const uid = parseInt(f[2], 10);
        if (f.length < 7 || !(uid >= 1000 && uid < 60000))
            continue;
        if (/(nologin|false)$/.test(f[6].trim()))
            continue;
        out.push({
            id: f[0],
            name: display(f[0], f[4]),
            handle: f[0]
        });
    }
    return out;
}

// Who is shown first: the one the machine asked for (`forced`), else the last one to sign in, else the first account.
function pick(people, forced, last) {
    for (const want of [forced, last]) {
        if (want && people.some(p => p.id === want))
            return want;
    }
    return people.length > 0 ? people[0].id : (forced || last || "");
}
