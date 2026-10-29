// The Mail page's data: the notification modes and categories it offers, copies of the saved settings with one rule changed, added or removed, and an account's state line.
.pragma library

const MODES = [["off", "Off"], ["rules", "Matching rules"], ["all", "All new mail"]];
const CATEGORIES = [["", "Any"], ["primary", "Primary"], ["social", "Social"], ["promotions", "Promotions"], ["updates", "Updates"], ["forums", "Forums"]];

// The Segmented options: [[value, label], ...].
function modes() {
    return MODES;
}

function categories() {
    return CATEGORIES;
}

function blank() {
    return {
        category: "",
        from: "",
        query: ""
    };
}

// `settings` ({mode, rules}) with rule `i`'s `key` set to `value`.
function setRule(settings, i, key, value) {
    const rules = settings.rules.map((r, n) => {
        if (n !== i)
            return r;
        const next = Object.assign(blank(), r);
        next[key] = value;
        return next;
    });
    return {
        mode: settings.mode,
        rules: rules
    };
}

function add(settings) {
    return {
        mode: settings.mode,
        rules: settings.rules.concat([blank()])
    };
}

function remove(settings, i) {
    return {
        mode: settings.mode,
        rules: settings.rules.filter((r, n) => n !== i)
    };
}

function setMode(settings, mode) {
    return {
        mode: mode,
        rules: settings.rules
    };
}

// The line under the mode choice.
function modeHint(settings) {
    if (settings.mode === "off")
        return "No banners for new mail, and no count on Home's Mail button.";
    if (settings.mode === "all")
        return "A banner for every new message in the Inbox. Home's Mail button counts every unread one.";
    if (settings.rules.length === 0)
        return "No rules yet: add one, or nothing shows a banner.";
    return "A banner only for new messages in the Inbox that match a rule below. Home's Mail button counts the unread ones that match.";
}

// What a rule matches, in words ("Primary, from ana@example.com").
function ruleLine(rule) {
    const parts = [];
    const cat = CATEGORIES.find(c => c[0] === rule.category);
    if (rule.category)
        parts.push(cat ? cat[1] : rule.category);
    if (rule.from)
        parts.push("from " + rule.from);
    if (rule.query)
        parts.push("matching " + rule.query);
    return parts.length ? parts.join(", ") : "Every new message";
}

const STATES = {
    ok: "Connected",
    reauth: "Sign in again in Online Accounts",
    mailOff: "Mail is off for this account in Online Accounts",
    offline: "Offline"
};

function stateLine(account) {
    return STATES[account.state] || ("Not working" + (account.reason ? ": " + account.reason : ""));
}
