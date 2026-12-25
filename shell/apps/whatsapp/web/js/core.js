/*
 * WhatsApp Web script, first partial: setup and finders for WhatsApp's parts.
 *
 * WhatsApp Web, reshaped for the island: the behavior half of the
 * stylesheet in ../css.
 *
 * The script partials in this folder share one function scope: WhatsApp.qml
 * joins them, in the order it lists, inside one (() => { ... })() wrapper,
 * injects the result into every load of the page, and runs it again when
 * they change (the previous run is disposed first). It only adds
 * classes to <html> (and WhatsApp's own `dark` to <body>, see Scheme), a
 * few small elements of its own (prefixed isla-) and
 * key handling; everything it reads is found by id, data-testid, role or
 * aria-* attributes, never by WhatsApp's hashed class names. Whatever it
 * cannot find it leaves alone, so WhatsApp stays usable as it ships.
 *
 *   Drawer   The chat list is a card on the left. The button at the start
 *            of the conversation header, or Ctrl+B, folds it away so the
 *            chat takes the whole panel (html.isla-folded). WhatsApp.qml
 *            keeps the state: it sets window.__islaFolded before this runs,
 *            and saves what the "isla:folded:N" console messages report.
 *   Palette  Ctrl+K shows WhatsApp's own search box and results as a sheet
 *            over the dimmed chat (html.isla-palette). Arrows move, Enter
 *            opens, Esc closes.
 *   Recents  While the list is folded the conversation header carries the
 *            four most recent other chats, with their unread counts.
 *   History  Back and Forward (the mouse's side buttons, which
 *            AppWebView passes on, or Alt+Left and Alt+Right) reopen the
 *            chats opened before and after, like a browser's history.
 *   Menu     The nav rail is hidden; the chat list menu gains a Settings
 *            entry that presses the rail's profile button, and Quit
 *            WhatsApp ("isla:quit"), which stops the background page.
 *   Scheme   WhatsApp's legacy `dark` class on <body> follows the
 *            island's mode (--isla-scheme), live on a restyle.
 */
if (window.__isla) window.__isla.dispose();

const root = document.documentElement;
const RECENT_COUNT = 4;
const cleanups = [];

const listen = (target, type, handler, options) => {
    target.addEventListener(type, handler, options);
    cleanups.push(() => target.removeEventListener(type, handler, options));
};

const svg = (paths) =>
    `<svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${paths}</svg>`;
const ICON_SIDEBAR = svg('<rect x="3.5" y="5" width="17" height="14" rx="3.5"/><path d="M9.5 5v14"/>');
const ICON_QUIT = svg('<path d="M12 3v8"/><path d="M6.3 6.8a8 8 0 1 0 11.4 0"/>');
const ICON_SETTINGS = svg(
    '<circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.7 1.7 0 0 0 .3 1.8l.1.1a2 2 0 1 1-2.8 2.8l-.1-.1a1.7 1.7 0 0 0-1.8-.3 1.7 1.7 0 0 0-1 1.5V21a2 2 0 1 1-4 0v-.1a1.7 1.7 0 0 0-1.1-1.5 1.7 1.7 0 0 0-1.8.3l-.1.1a2 2 0 1 1-2.8-2.8l.1-.1a1.7 1.7 0 0 0 .3-1.8 1.7 1.7 0 0 0-1.5-1H3a2 2 0 1 1 0-4h.1a1.7 1.7 0 0 0 1.5-1.1 1.7 1.7 0 0 0-.3-1.8l-.1-.1a2 2 0 1 1 2.8-2.8l.1.1a1.7 1.7 0 0 0 1.8.3H9a1.7 1.7 0 0 0 1-1.5V3a2 2 0 1 1 4 0v.1a1.7 1.7 0 0 0 1 1.5 1.7 1.7 0 0 0 1.8-.3l.1-.1a2 2 0 1 1 2.8 2.8l-.1.1a1.7 1.7 0 0 0-.3 1.8V9a1.7 1.7 0 0 0 1.5 1H21a2 2 0 1 1 0 4h-.1a1.7 1.7 0 0 0-1.5 1z"/>'
);

const side = () => document.getElementById("side");
const pane = () => document.getElementById("pane-side");
const chatHeader = () => document.querySelector("#main header[data-testid=conversation-header]");
const searchInput = () => document.querySelector("#side input[role=textbox]");
// The column that holds the list header and #side.
const listColumn = () => side()?.parentElement ?? null;
// The list header's overflow menu button (not the nav rail's header).
const listMenuButton = () => listColumn()?.querySelector(":scope > header button[aria-haspopup=menu]") ?? null;
// The rail's last footer button: the profile, which opens Settings.
const settingsButton = () => {
    const buttons = document.querySelectorAll("[data-testid=navbar-footer-section] button");
    return buttons.length > 0 ? buttons[buttons.length - 1] : null;
};

// Rows of the list, or of the search results (chats, messages,
// contacts), in list order. A row is gridcell > focusable > cell; the
// section headings ("Chats", "Messages") have no focusable part.
const rowIndex = (row) => Number((row.dataset.testid || "").replace("list-item-", ""));
const rowCell = (row) => row.querySelector(":scope > [role=gridcell] > [tabindex] > div");
const chatRows = () =>
    Array.from(pane()?.querySelectorAll("[role=row]") ?? [])
        .filter((row) => rowCell(row) && !Number.isNaN(rowIndex(row)))
        .sort((a, b) => rowIndex(a) - rowIndex(b));

// WhatsApp opens a chat on mousedown of the cell inside the row.
const openRow = (row) => {
    const cell = rowCell(row);
    if (!cell) return false;
    const init = {
        bubbles: true,
        cancelable: true,
        view: window,
        button: 0,
        buttons: 1,
    };
    cell.dispatchEvent(new MouseEvent("mousedown", init));
    cell.dispatchEvent(new MouseEvent("mouseup", init));
    cell.dispatchEvent(new MouseEvent("click", init));
    return true;
};

const rowName = (row) => {
    const title = row.querySelector("[data-testid=cell-frame-title] span[title]");
    return (title?.getAttribute("title") || title?.textContent || "").trim();
};

// Writes the search box the way typing would, so WhatsApp's own state
// follows.
const setSearch = (text) => {
    const input = searchInput();
    if (!input || input.value === text) return;
    Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, "value").set.call(input, text);
    input.dispatchEvent(
        new Event("input", {
            bubbles: true,
        })
    );
};

const focusComposer = () => document.querySelector("#main footer [contenteditable=true]")?.focus();
