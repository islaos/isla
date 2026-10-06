/*
 * Selector health check, the hooks: what our stylesheet relies on and what the client must show.
 *
 * Dev only (state.dev, ISLA_SLACK_DEV=1); health/check.js runs it. The
 * stylesheet's hooks are read off the injected <style id="isla-css"> text:
 * Slack's .p-* and .c-* classes, [data-qa] values and the [class*="foo__"]
 * prefixes of hashed names, each as a selector of its own. Our isla-*
 * classes and every pseudo-class are left out. HEALTH_BOOT is the curated
 * set that must match once the client has rendered; `conversation` entries
 * only while a conversation is open.
 */
const HEALTH_BOOT = [
    // The client and its frame.
    {selector: ".p-ia4_client"},
    {selector: ".p-ia4_client .p-ia4_top_nav"},
    {selector: ".p-client_workspace"},
    // Slack's tab rail (Home, DMs, Activity) and the workspace switcher.
    {selector: ".p-tab_rail"},
    {selector: ".p-tab_rail .p-tab_rail__button--active"},
    {selector: "[data-qa='tab_rail_home_button']"},
    {selector: "[data-qa='account_switcher_team_icon']"},
    {selector: "[data-qa='user-button']"},
    // The sidebar card and its rows (the recents bar reads them).
    {selector: ".p-ia4_client .p-view_contents--sidebar"},
    {selector: ".p-channel_sidebar"},
    {selector: "[data-qa='channel-sidebar-channel']"},
    // The primary view and, in a conversation, its messages and composer.
    {selector: ".p-view_contents--primary"},
    {selector: ".p-view_contents--primary .p-view_header"},
    {selector: ".p-message_pane", conversation: true},
    {selector: ".c-message_list", conversation: true},
    {selector: ".c-wysiwyg_container", conversation: true},
    {selector: ".p-view_contents--primary .ql-editor", conversation: true}
];

// A conversation is open when the address names one after the workspace:
// /client/<team>/<C, D or G id>.
const healthInConversation = () => /^\/client\/[TE][A-Z0-9]+\/[CDG][A-Z0-9]+/.test(location.pathname);

const healthValid = selector => {
    try {
        document.createDocumentFragment().querySelector(selector);
        return true;
    } catch (e) {
        return false;
    }
};

// The selector preludes of a stylesheet's text: what stands before each
// "{" back to the previous "{", "}" or ";" (nested rules included),
// at-rules (@media, @keyframes...) left out.
function healthPreludes(text) {
    const clean = text.replace(/\/\*[\s\S]*?\*\//g, "");
    const out = [];
    for (const m of clean.matchAll(/([^{};]*)\{/g)) {
        const prelude = m[1].trim();
        if (prelude && !prelude.startsWith("@"))
            out.push(prelude);
    }
    return out;
}

// Slack's hooks in one selector prelude, each as a selector of its own.
function healthHooksOf(prelude) {
    const hooks = [];
    for (const m of prelude.matchAll(/\.((?:p|c)-[\w-]+)/g))
        hooks.push("." + m[1]);
    for (const m of prelude.matchAll(/\[\s*(data-qa|class)\s*([~|^$*]?=)\s*(["']?)([^"'\]]+)\3\s*\]/g))
        if (m[1] === "data-qa" || !/^isla-/.test(m[4]))
            hooks.push(`[${m[1]}${m[2]}"${m[4]}"]`);
    return hooks;
}

// Every hook the injected stylesheet uses, sorted, without duplicates.
function healthStyleHooks(text) {
    const hooks = new Set();
    for (const prelude of healthPreludes(text))
        for (const hook of healthHooksOf(prelude))
            hooks.add(hook);
    return Array.from(hooks).filter(healthValid).sort();
}
