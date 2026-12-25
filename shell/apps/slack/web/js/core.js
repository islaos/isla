/*
 * Slack's page script setup: previous run, shared state, icons, Slack's parts.
 *
 * Slack's web client, reshaped for the island: the behavior half of the
 * css/ partials. This is the first of the js/ partials; SlackSources.qml lists
 * their order and runs them together in one function scope, so they share
 * every declaration.
 *
 * Injected by Slack.qml into every load of the page, and run again when
 * one of these files changes (the previous run is disposed first). It only
 * adds classes to <html>, a few elements of its own (prefixed isla-) and key
 * handling; everything it reads is found by Slack's stable class names and
 * data-qa attributes, never by hashed class names. Whatever it cannot find
 * it leaves alone, so Slack stays usable as it ships.
 *
 *   Drawer   The sidebar is a card beside Slack's tab rail (Home, DMs,
 *            Activity, the workspace switcher). The button at the start of
 *            the top bar, or Ctrl+B, folds it away (html.isla-folded).
 *            Slack.qml keeps the state: it sets window.__islaState before
 *            this runs and saves what "isla:folded:N" reports.
 *   Recents  While folded, the top bar carries the conversations with
 *            something new (mentions first), read off the sidebar.
 *   Status   The avatar at the end of the top bar opens Slack's own user
 *            menu under it: status, away, pause notifications, Preferences.
 *            The island adds presets (they open Slack's status dialog
 *            filled in; Slack's Save sets it), its own toggles ("isla:pref:
 *            pillCount:N", "isla:pref:channelBanners:N") and Quit Slack
 *            ("isla:quit").
 *   Badge    Mentions waiting in the other signed-in workspaces, for the
 *            pill and the hover panel ("isla:others:N"); the current
 *            workspace's count is in the page title, which Slack.qml reads.
 *   History  back() and forward() press Slack's history arrows, for the
 *            mouse's side buttons (apps/web/AppWebView.qml).
 *   Teams    Every signed-in workspace (Slack's one client keeps them all
 *            connected) with its icon and counts, read off Slack's own
 *            workspace rail, which renders even while hidden: the island
 *            draws its rail from it ("isla:teams:<json>") and switches with
 *            switchTeam. Ctrl+1..9 opens a workspace, Ctrl+Shift+[ and ]
 *            the one before or after.
 */
if (window.__isla) window.__isla.dispose();

const root = document.documentElement;
const state = Object.assign(
    {
        folded: false,
        pillCount: true,
        channelBanners: true,
    },
    window.__islaState || {}
);
const RECENT_COUNT = 4;
const cleanups = [];

const listen = (target, type, handler, options) => {
    target.addEventListener(type, handler, options);
    cleanups.push(() => target.removeEventListener(type, handler, options));
};

const svg = (paths, size = 18) =>
    `<svg viewBox="0 0 24 24" width="${size}" height="${size}" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${paths}</svg>`;
const ICON_SIDEBAR = svg('<rect x="3.5" y="5" width="17" height="14" rx="3.5"/><path d="M9.5 5v14"/>', 20);
const ICON_QUIT = svg('<path d="M12 3v8"/><path d="M6.3 6.8a8 8 0 1 0 11.4 0"/>');
const ICON_MEETING = svg('<rect x="4" y="5" width="16" height="15" rx="3"/><path d="M8 3v4M16 3v4M4 10h16"/>');
const ICON_FOCUS = svg(
    '<path d="M4 15v-3a8 8 0 0 1 16 0v3"/><rect x="3" y="14" width="4" height="6" rx="1.5"/><rect x="17" y="14" width="4" height="6" rx="1.5"/>'
);
const ICON_PILL = svg('<rect x="3" y="8" width="18" height="8" rx="4"/><circle cx="16" cy="12" r="1.5"/>');
const ICON_BELL = svg('<path d="M6 16V11a6 6 0 0 1 12 0v5l1.5 2h-15z"/><path d="M10 20a2 2 0 0 0 4 0"/>');
const ICON_MOON = svg('<path d="M19 14.5A7.5 7.5 0 0 1 9.5 5a7.5 7.5 0 1 0 9.5 9.5z"/>');
const ICON_SNOOZE = svg(
    '<path d="M6 16V11a6 6 0 0 1 9-5.2"/><path d="M18 11v5l1.5 2h-15"/><path d="M10 20a2 2 0 0 0 4 0"/><path d="M16 3h4l-4 5h4"/>'
);
const ICON_PERSON = svg('<circle cx="12" cy="8" r="4"/><path d="M4.5 20a7.5 7.5 0 0 1 15 0"/>');
const ICON_GEAR = svg(
    '<circle cx="12" cy="12" r="3"/><path d="M12 2.5v3M12 18.5v3M2.5 12h3M18.5 12h3M5.3 5.3l2.1 2.1M16.6 16.6l2.1 2.1M5.3 18.7l2.1-2.1M16.6 7.4l2.1-2.1"/>'
);
const ICON_LOGOUT = svg(
    '<path d="M10 4H6a2 2 0 0 0-2 2v12a2 2 0 0 0 2 2h4"/><path d="M15 16l4-4-4-4"/><path d="M19 12H9"/>'
);

// Presets: Slack's own entry of the same name in its status dialog
// when there is one (it brings the emoji and duration), else the text.
const PRESETS = [
    {
        id: "isla-preset-meeting",
        label: "In a meeting",
        icon: ICON_MEETING,
    },
    {
        id: "isla-preset-focus",
        label: "Focusing",
        icon: ICON_FOCUS,
    },
];

// --- Slack's parts ---------------------------------------------------

const client = () => document.querySelector(".p-ia4_client");
const topNav = () => document.querySelector(".p-ia4_client .p-ia4_top_nav");
const sidebar = () => document.querySelector(".p-ia4_client .p-view_contents--sidebar");
const userButton = () => document.querySelector("[data-qa='user-button']");
const switcherButton = () => document.querySelector("[data-qa='account_switcher_team_icon']");
const homeTab = () => document.querySelector("[data-qa='tab_rail_home_button']");
const rows = () => Array.from(document.querySelectorAll("[data-qa='channel-sidebar-channel']"));
const statusItem = () => document.querySelector("[data-qa='main-menu-custom-status-item']");
const teamItems = () => Array.from(document.querySelectorAll("[data-qa='team_sidebar_item']"));

// A class on <html>, written only when it changes: classList writes the
// attribute even when nothing changes, which the observer in sync.js
// would take as a render and run the sync again, forever.
const setRootClass = (name, on) => {
    if (root.classList.contains(name) !== on) root.classList.toggle(name, on);
};

// Inline styles that must win over Slack's own (popover positions it
// rewrites on every measure): only what differs is written, so an
// observer on the style attribute settles.
const pinStyles = (el, wanted) => {
    for (const [name, value] of Object.entries(wanted))
        if (el.style.getPropertyValue(name) !== value || el.style.getPropertyPriority(name) !== "important")
            el.style.setProperty(name, value, "important");
};

const focusComposer = () => document.querySelector(".p-view_contents--primary .ql-editor")?.focus();

const digits = (el) => {
    const m = /\d+/.exec(el?.textContent || "");
    return m ? Number(m[0]) : 0;
};

// Slack titles the page "<view> - <N new items> - Slack" while
// something waits in this workspace: the segment before the client
// name, when it starts with a number.
const titleCount = () => {
    const parts = document.title.split(" - ");
    const m = parts.length >= 3 ? /^(\d+)\s+\D/.exec(parts[parts.length - 2].trim()) : null;
    return m ? Number(m[1]) : 0;
};

// Mentions in the other workspaces: their icons on the workspace rail
// when it shows, else the badge on the switcher.
const otherCount = () => {
    const teams = teamItems();
    if (teams.length > 0) {
        let total = 0;
        for (const team of teams)
            if (team.getAttribute("data-team-active") !== "true")
                total += digits(team.querySelector(".p-team_sidebar__mentions_badge"));
        return total;
    }
    return digits(switcherButton()?.querySelector(".c-badge"));
};
