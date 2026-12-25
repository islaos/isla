/*
 * Selector health check, the run: the boot check, the record of hooks seen and __isla.health().
 *
 * Dev only (state.dev, ISLA_SLACK_DEV=1): without it nothing below runs.
 * Once the client is there and its first render has settled, the boot
 * hooks (health/hooks.js) are checked; one that misses at two checks in a
 * row is reported once, as "isla:health:{"missing":[...]}" (Slack.qml
 * logs it to quickshell.log). Then a slow timer records which of the
 * stylesheet's hooks have matched at least once, one querySelector per
 * hook not seen yet. Timers only, no observer. window.__isla.health()
 * returns {boot: {missing}, seen, unseen} as the page stands now.
 */
const HEALTH_POLL = 2000;
const HEALTH_SETTLE = 10000;
const HEALTH_CONFIRM = 5000;
const HEALTH_SLOW = 30000;

const healthRun = {
    timer: 0,
    ticks: 0,
    css: "",
    // Stylesheet hook -> whether it has matched once.
    seen: new Map(),
    // Boot selector -> "ok", "suspect" (one miss) or "missing".
    boot: new Map(),
    reported: new Set(),
};

const healthApplies = (entry, conversation) => !entry.conversation || conversation;

// The stylesheet's hooks, again when it changed (a partial edited live);
// what was seen stays seen.
function healthRefreshHooks() {
    const text = document.getElementById("isla-css")?.textContent || "";
    if (text === healthRun.css) return;
    healthRun.css = text;
    const before = healthRun.seen;
    healthRun.seen = new Map(healthStyleHooks(text).map((hook) => [hook, before.get(hook) === true]));
}

function healthRecordSeen() {
    for (const [hook, seen] of healthRun.seen)
        if (!seen && document.querySelector(hook)) healthRun.seen.set(hook, true);
}

// The boot hooks that apply now: found once is ok; a miss makes a
// suspect, a second one in a row a missing hook.
function healthCheckBoot() {
    const conversation = healthInConversation();
    for (const entry of HEALTH_BOOT) {
        const status = healthRun.boot.get(entry.selector);
        if (status === "ok" || !healthApplies(entry, conversation)) continue;
        if (document.querySelector(entry.selector)) healthRun.boot.set(entry.selector, "ok");
        else healthRun.boot.set(entry.selector, status === undefined ? "suspect" : "missing");
    }
}

// Once per missing hook: the whole list, when it has a new one.
function healthReport() {
    const missing = HEALTH_BOOT.map((entry) => entry.selector).filter(
        (selector) => healthRun.boot.get(selector) === "missing"
    );
    if (missing.every((selector) => healthRun.reported.has(selector))) return;
    for (const selector of missing) healthRun.reported.add(selector);
    console.log(
        `isla:health:${JSON.stringify({
            missing,
        })}`
    );
}

function healthTick() {
    healthRefreshHooks();
    healthCheckBoot();
    healthReport();
    healthRecordSeen();
    healthRun.ticks++;
    healthRun.timer = setTimeout(healthTick, healthRun.ticks === 1 ? HEALTH_CONFIRM : HEALTH_SLOW);
}

// Until the client shows, then its first render's time.
function healthWait() {
    const ready = !!client();
    healthRun.timer = setTimeout(ready ? healthTick : healthWait, ready ? HEALTH_SETTLE : HEALTH_POLL);
}

// The page as it stands: the boot hooks that miss now, and the
// stylesheet's hooks never matched this session.
function healthSnapshot() {
    healthRefreshHooks();
    healthRecordSeen();
    const conversation = healthInConversation();
    const missing = HEALTH_BOOT.filter(
        (entry) => healthApplies(entry, conversation) && !document.querySelector(entry.selector)
    ).map((entry) => entry.selector);
    const unseen = Array.from(healthRun.seen)
        .filter(([, seen]) => !seen)
        .map(([hook]) => hook);
    return {
        boot: {
            missing,
        },
        seen: healthRun.seen.size - unseen.length,
        unseen,
    };
}

if (state.dev) {
    healthWait();
    cleanups.push(() => clearTimeout(healthRun.timer));
}
