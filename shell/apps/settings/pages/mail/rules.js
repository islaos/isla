// The Mail page's data: the notification modes and categories it offers, copies of the saved settings with one rule changed, added or removed, and an account's state line.
.pragma library

const MODES = [
    ["off", QT_TRID_NOOP("settings.rules.off")],
    ["rules", QT_TRID_NOOP("settings.rules.matchingRules")],
    ["all", QT_TRID_NOOP("settings.rules.allNewMail")],
];
const CATEGORIES = [
    ["", QT_TRID_NOOP("settings.rules.any")],
    ["primary", QT_TRID_NOOP("settings.rules.primary")],
    ["social", QT_TRID_NOOP("settings.rules.social")],
    ["promotions", QT_TRID_NOOP("settings.rules.promotions")],
    ["updates", QT_TRID_NOOP("settings.rules.updates")],
    ["forums", QT_TRID_NOOP("settings.rules.forums")],
];

// The Segmented options: [[value, label], ...].
function modes() {
    return MODES.map(named);
}

function categories() {
    return CATEGORIES.map(named);
}

function named(option) {
    return [option[0], qsTrId(option[1])];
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
    if (settings.mode === "off") return qsTrId("settings.rules.noBannersForNewMail");
    if (settings.mode === "all") return qsTrId("settings.rules.aBannerForEveryNew");
    if (settings.rules.length === 0) return qsTrId("settings.rules.noRulesYetAddOne");
    return qsTrId("settings.rules.aBannerOnlyForNew");
}

// What a rule matches, in words ("Primary, from ana@example.com").
function ruleLine(rule) {
    const parts = [];
    const cat = CATEGORIES.find((c) => c[0] === rule.category);
    if (rule.category) parts.push(cat ? qsTrId(cat[1]) : rule.category);
    if (rule.from) parts.push(qsTrId("settings.rules.from").arg(rule.from));
    if (rule.query) parts.push(qsTrId("settings.rules.matching").arg(rule.query));
    return parts.length ? parts.join(", ") : qsTrId("settings.rules.everyNewMessage");
}

const STATES = {
    ok: QT_TRID_NOOP("settings.rules.connected"),
    reauth: QT_TRID_NOOP("settings.rules.signInAgainInOnline"),
    mailOff: QT_TRID_NOOP("settings.rules.mailIsOffForThis"),
    offline: QT_TRID_NOOP("settings.rules.offline"),
};

function stateLine(account) {
    if (STATES[account.state]) return qsTrId(STATES[account.state]);
    return account.reason
        ? qsTrId("settings.rules.notWorking").arg(account.reason)
        : qsTrId("settings.rules.notWorking2");
}
