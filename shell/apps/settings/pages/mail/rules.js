// The Mail page's data: the notification modes and categories it offers, copies of the saved settings with one rule changed, added or removed, and an account's state line.
.pragma library

const MODES = [
    ["off", QT_TR_NOOP("Off")],
    ["rules", QT_TR_NOOP("Matching rules")],
    ["all", QT_TR_NOOP("All new mail")],
];
const CATEGORIES = [
    ["", QT_TR_NOOP("Any")],
    ["primary", QT_TR_NOOP("Primary")],
    ["social", QT_TR_NOOP("Social")],
    ["promotions", QT_TR_NOOP("Promotions")],
    ["updates", QT_TR_NOOP("Updates")],
    ["forums", QT_TR_NOOP("Forums")],
];

// The Segmented options: [[value, label], ...].
function modes() {
    return MODES.map(named);
}

function categories() {
    return CATEGORIES.map(named);
}

function named(option) {
    return [option[0], qsTr(option[1])];
}

function blank() {
    return {
        category: "",
        from: "",
        query: "",
    };
}

// `settings` ({mode, rules}) with rule `i`'s `key` set to `value`.
function setRule(settings, i, key, value) {
    const rules = settings.rules.map((r, n) => {
        if (n !== i) return r;
        const next = Object.assign(blank(), r);
        next[key] = value;
        return next;
    });
    return {
        mode: settings.mode,
        rules: rules,
    };
}

function add(settings) {
    return {
        mode: settings.mode,
        rules: settings.rules.concat([blank()]),
    };
}

function remove(settings, i) {
    return {
        mode: settings.mode,
        rules: settings.rules.filter((r, n) => n !== i),
    };
}

function setMode(settings, mode) {
    return {
        mode: mode,
        rules: settings.rules,
    };
}

// The line under the mode choice.
function modeHint(settings) {
    if (settings.mode === "off") return qsTr("No banners for new mail, and no count on Home's Mail button.");
    if (settings.mode === "all")
        return qsTr("A banner for every new message in the Inbox. Home's Mail button counts every unread one.");
    if (settings.rules.length === 0) return qsTr("No rules yet: add one, or nothing shows a banner.");
    return qsTr(
        "A banner only for new messages in the Inbox that match a rule below. Home's Mail button counts the unread ones that match."
    );
}

// What a rule matches, in words ("Primary, from ana@example.com").
function ruleLine(rule) {
    const parts = [];
    const cat = CATEGORIES.find((c) => c[0] === rule.category);
    if (rule.category) parts.push(cat ? qsTr(cat[1]) : rule.category);
    if (rule.from) parts.push(qsTr("from %1").arg(rule.from));
    if (rule.query) parts.push(qsTr("matching %1").arg(rule.query));
    return parts.length ? parts.join(", ") : qsTr("Every new message");
}

const STATES = {
    ok: QT_TR_NOOP("Connected"),
    reauth: QT_TR_NOOP("Sign in again in Online Accounts"),
    mailOff: QT_TR_NOOP("Mail is off for this account in Online Accounts"),
    offline: QT_TR_NOOP("Offline"),
};

function stateLine(account) {
    if (STATES[account.state]) return qsTr(STATES[account.state]);
    return account.reason ? qsTr("Not working: %1").arg(account.reason) : qsTr("Not working");
}
