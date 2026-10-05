/*
 * WhatsApp Web, reshaped for the island: the behavior half of isla.css.
 *
 * Injected by WhatsApp.qml into every load of the page, and run again when
 * this file changes (the previous run is disposed first). It only adds
 * classes to <html>, a few small elements of its own (prefixed isla-) and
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
 *            WhatsApp.qml passes on, or Alt+Left and Alt+Right) reopen the
 *            chats opened before and after, like a browser's history.
 *   Menu     The nav rail is hidden; the chat list menu gains a Settings
 *            entry that presses the rail's profile button, and Quit
 *            WhatsApp ("isla:quit"), which stops the background page.
 */
(() => {
    if (window.__isla)
        window.__isla.dispose();

    const root = document.documentElement;
    const RECENT_COUNT = 4;
    const cleanups = [];

    const listen = (target, type, handler, options) => {
        target.addEventListener(type, handler, options);
        cleanups.push(() => target.removeEventListener(type, handler, options));
    };

    const svg = (paths) => `<svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${paths}</svg>`;
    const ICON_SIDEBAR = svg('<rect x="3.5" y="5" width="17" height="14" rx="3.5"/><path d="M9.5 5v14"/>');
    const ICON_QUIT = svg('<path d="M12 3v8"/><path d="M6.3 6.8a8 8 0 1 0 11.4 0"/>');
    const ICON_SETTINGS = svg('<circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.7 1.7 0 0 0 .3 1.8l.1.1a2 2 0 1 1-2.8 2.8l-.1-.1a1.7 1.7 0 0 0-1.8-.3 1.7 1.7 0 0 0-1 1.5V21a2 2 0 1 1-4 0v-.1a1.7 1.7 0 0 0-1.1-1.5 1.7 1.7 0 0 0-1.8.3l-.1.1a2 2 0 1 1-2.8-2.8l.1-.1a1.7 1.7 0 0 0 .3-1.8 1.7 1.7 0 0 0-1.5-1H3a2 2 0 1 1 0-4h.1a1.7 1.7 0 0 0 1.5-1.1 1.7 1.7 0 0 0-.3-1.8l-.1-.1a2 2 0 1 1 2.8-2.8l.1.1a1.7 1.7 0 0 0 1.8.3H9a1.7 1.7 0 0 0 1-1.5V3a2 2 0 1 1 4 0v.1a1.7 1.7 0 0 0 1 1.5 1.7 1.7 0 0 0 1.8-.3l.1-.1a2 2 0 1 1 2.8 2.8l-.1.1a1.7 1.7 0 0 0-.3 1.8V9a1.7 1.7 0 0 0 1.5 1H21a2 2 0 1 1 0 4h-.1a1.7 1.7 0 0 0-1.5 1z"/>');

    // --- WhatsApp's parts ------------------------------------------------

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
    const rowIndex = row => Number((row.dataset.testid || "").replace("list-item-", ""));
    const rowCell = row => row.querySelector(":scope > [role=gridcell] > [tabindex] > div");
    const chatRows = () => Array.from(pane()?.querySelectorAll("[role=row]") ?? []).filter(row => rowCell(row) && !Number.isNaN(rowIndex(row))).sort((a, b) => rowIndex(a) - rowIndex(b));

    // WhatsApp opens a chat on mousedown of the cell inside the row.
    const openRow = row => {
        const cell = rowCell(row);
        if (!cell)
            return false;
        const init = {
            bubbles: true,
            cancelable: true,
            view: window,
            button: 0,
            buttons: 1
        };
        cell.dispatchEvent(new MouseEvent("mousedown", init));
        cell.dispatchEvent(new MouseEvent("mouseup", init));
        cell.dispatchEvent(new MouseEvent("click", init));
        return true;
    };

    const rowName = row => {
        const title = row.querySelector("[data-testid=cell-frame-title] span[title]");
        return (title?.getAttribute("title") || title?.textContent || "").trim();
    };

    // Writes the search box the way typing would, so WhatsApp's own state
    // follows.
    const setSearch = text => {
        const input = searchInput();
        if (!input || input.value === text)
            return;
        Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, "value").set.call(input, text);
        input.dispatchEvent(new Event("input", {
            bubbles: true
        }));
    };

    const focusComposer = () => document.querySelector("#main footer [contenteditable=true]")?.focus();

    // --- Drawer ----------------------------------------------------------

    const setFolded = folded => {
        root.classList.toggle("isla-folded", folded);
        window.__islaFolded = folded;
        console.info(`isla:folded:${folded ? 1 : 0}`);
        // Focus must not stay in a list that just went away. The folded list
        // goes back to its top, where the recent chats the header shows are
        // the rows it renders.
        if (folded && !root.classList.contains("isla-palette")) {
            if (listColumn()?.contains(document.activeElement))
                focusComposer();
            pane()?.scrollTo(0, 0);
        }
        sync();
        schedule();
    };

    // Only a fold the user asked for slides; restoring the state on load or
    // closing the switcher over a folded list just snaps.
    let slideTimer = 0;
    const toggleFolded = () => {
        root.classList.add("isla-sliding");
        clearTimeout(slideTimer);
        slideTimer = setTimeout(() => root.classList.remove("isla-sliding"), 300);
        setFolded(!root.classList.contains("isla-folded"));
    };

    const toggleButton = () => {
        const button = document.createElement("button");
        button.id = "isla-drawer-toggle";
        button.type = "button";
        button.innerHTML = ICON_SIDEBAR + '<span class="isla-badge" hidden></span>';
        button.addEventListener("click", event => {
            event.stopPropagation();
            toggleFolded();
        });
        return button;
    };

    // WhatsApp keeps the total of unread chats in the title: "(3) WhatsApp".
    const unreadTotal = () => {
        const m = /^\((\d+)\)/.exec(document.title);
        return m ? Number(m[1]) : 0;
    };

    // --- Palette ---------------------------------------------------------

    // The highlighted result, by its list index; -1 is "the first one".
    let active = -1;
    let paletteFocus = null;

    // Marks the highlighted row; when it is gone (a new query, the list
    // scrolled it out of the render) the next rendered one takes over.
    const paintActive = () => {
        const rows = chatRows();
        let current = rows.find(row => rowIndex(row) === active);
        if (!current && rows.length > 0) {
            current = rows.find(row => rowIndex(row) >= active) || rows[0];
            active = rowIndex(current);
        }
        for (const row of pane()?.querySelectorAll("[role=row][data-isla-active]") ?? [])
            if (row !== current)
                row.removeAttribute("data-isla-active");
        if (current && !current.hasAttribute("data-isla-active"))
            current.setAttribute("data-isla-active", "");
        return current;
    };

    const moveActive = step => {
        const rows = chatRows();
        if (rows.length === 0)
            return;
        const at = rows.findIndex(row => rowIndex(row) === active);
        const next = rows[Math.max(0, Math.min(rows.length - 1, at < 0 ? 0 : at + step))];
        active = rowIndex(next);
        paintActive()?.scrollIntoView({
            block: "nearest"
        });
    };

    const openPalette = () => {
        const input = searchInput();
        if (!input)
            return;
        paletteFocus = document.activeElement;
        setSearch("");
        active = -1;
        root.classList.add("isla-palette");
        pane()?.scrollTo(0, 0);
        input.focus();
        paintActive();
    };

    // WhatsApp's own Esc in the search box: it clears the query, closes
    // the recent searches the empty box shows and leaves the box.
    const clearSearch = () => {
        const input = searchInput();
        if (!input)
            return;
        input.dispatchEvent(new KeyboardEvent("keydown", {
            key: "Escape",
            code: "Escape",
            keyCode: 27,
            which: 27,
            bubbles: true,
            cancelable: true
        }));
        setSearch("");
        if (document.activeElement === input)
            input.blur();
    };

    const closePalette = (refocus = true) => {
        if (!root.classList.contains("isla-palette"))
            return;
        root.classList.remove("isla-palette");
        for (const row of document.querySelectorAll("[data-isla-active]"))
            row.removeAttribute("data-isla-active");
        // The class is gone, so the key handler below lets this Esc through.
        clearSearch();
        const input = searchInput();
        if (refocus && paletteFocus && paletteFocus.isConnected && paletteFocus !== document.body && paletteFocus !== input)
            paletteFocus.focus();
        paletteFocus = null;
        sync();
    };

    const togglePalette = () => root.classList.contains("isla-palette") ? closePalette() : openPalette();

    const openActive = () => {
        const row = paintActive();
        if (row && openRow(row))
            // WhatsApp moves focus to the chat it opened.
            setTimeout(() => closePalette(false), 0);
    };

    // --- Recents ---------------------------------------------------------

    // How long ago a row's timestamp is, in days (today is negative, later
    // times first). Unknown formats rank after a week and keep list order.
    const WEEKDAYS = ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"];
    const age = text => {
        const t = text.trim().toLowerCase();
        const time = /^(\d{1,2}):(\d{2})\s*([ap])?\.?\s*m?\.?$/.exec(t);
        if (time) {
            let hours = Number(time[1]);
            if (time[3])
                hours = hours % 12 + (time[3] === "p" ? 12 : 0);
            return -(hours * 60 + Number(time[2])) / 1440;
        }
        if (t === "yesterday")
            return 1;
        const day = WEEKDAYS.indexOf(t);
        if (day >= 0)
            return (new Date().getDay() - day + 7) % 7 || 7;
        return 8;
    };

    let recents = [];
    let recentsKey = "";

    const readRecents = () => {
        // Chats only (the plain list), without the open one.
        const all = chatRows().filter(row => row.querySelector("[aria-selected=false]")).map((row, order) => {
            const badge = row.querySelector("[data-testid=icon-unread-count]");
            const img = rowCell(row).querySelector("img");
            return {
                name: rowName(row),
                image: img && img.complete && img.naturalWidth > 0 ? (img.currentSrc || img.src) : "",
                unread: badge ? (badge.textContent.trim() || " ") : "",
                muted: !!row.querySelector("[data-testid^=mute]"),
                age: age(row.querySelector("[data-testid=cell-frame-primary-detail]")?.textContent || ""),
                order
            };
        }).filter(chat => chat.name);
        all.sort((a, b) => a.age - b.age || a.order - b.order);
        return all.slice(0, RECENT_COUNT);
    };

    const initials = name => {
        const words = name.replace(/[^\p{L}\p{N}\s]/gu, "").trim().split(/\s+/).filter(Boolean);
        return ((words[0]?.[0] || "") + (words[1]?.[0] || "")).toUpperCase() || "?";
    };

    const recentsBar = () => {
        const bar = document.createElement("div");
        bar.id = "isla-recents";
        bar.setAttribute("role", "toolbar");
        bar.setAttribute("aria-label", "Recent chats");
        bar.addEventListener("click", event => {
            const item = event.target.closest(".isla-recent");
            if (!item)
                return;
            event.stopPropagation();
            const name = item.dataset.name;
            const row = chatRows().find(r => rowName(r) === name);
            if (row)
                openRow(row);
        });
        return bar;
    };

    const renderRecents = bar => {
        bar.replaceChildren(...recents.map(chat => {
            const item = document.createElement("button");
            item.type = "button";
            item.className = "isla-recent";
            item.dataset.name = chat.name;
            item.title = chat.name;
            item.setAttribute("aria-label", chat.unread.trim() ? `${chat.name}, ${chat.unread} unread` : chat.name);
            if (chat.image) {
                const img = document.createElement("img");
                img.src = chat.image;
                img.alt = "";
                img.draggable = false;
                item.append(img);
            } else {
                const letters = document.createElement("span");
                letters.className = "isla-initials";
                letters.textContent = initials(chat.name);
                item.append(letters);
            }
            if (chat.unread) {
                const badge = document.createElement("span");
                badge.className = chat.muted ? "isla-badge isla-muted" : "isla-badge";
                badge.textContent = chat.unread.trim();
                item.append(badge);
            }
            return item;
        }));
    };

    // The list shows something else than the chats while searching or
    // filtered; the last plain reading stays until it comes back.
    const refreshRecents = () => {
        const searching = !!searchInput()?.value || root.classList.contains("isla-palette");
        const filtered = document.querySelector("#all-filter[aria-selected=false]");
        if (searching || filtered)
            return;
        const next = readRecents();
        const key = JSON.stringify(next.map(({
                    name,
                    image,
                    unread,
                    muted
                }) => [name, image, unread, muted]));
        if (key === recentsKey)
            return;
        recents = next;
        recentsKey = key;
        const bar = document.getElementById("isla-recents");
        if (bar)
            renderRecents(bar);
    };

    // --- History ---------------------------------------------------------

    // WhatsApp's URL never changes, so the page's own history has nothing
    // to walk. The island keeps one: the chats opened, by the name their
    // header shows (the name their row in the list shows too).
    const HISTORY_LIMIT = 50;
    const backStack = [];
    const forwardStack = [];
    // The chat open now, or the last one while none is (closed with Esc).
    let currentChat = "";
    // Back or Forward is opening a chat: that is no new step.
    let walking = false;

    const openChatName = () => chatHeader()?.querySelector("[data-testid=conversation-info-header-chat-title]")?.textContent.trim() || "";

    // Every chat opened, however (a click, the switcher, the recents, a
    // notification), is a step.
    const trackChat = () => {
        const name = openChatName();
        if (walking || !name || name === currentChat)
            return;
        if (currentChat) {
            backStack.push(currentChat);
            if (backStack.length > HISTORY_LIMIT)
                backStack.shift();
        }
        forwardStack.length = 0;
        currentChat = name;
    };

    // Resolves with test()'s first truthy value, or a falsy one after ms.
    const waitFor = (test, ms) => new Promise(resolve => {
        const end = Date.now() + ms;
        const tick = () => {
            const value = test();
            if (value || Date.now() > end)
                resolve(value);
            else
                setTimeout(tick, 50);
        };
        tick();
    });

    const rowNamed = name => chatRows().find(row => rowName(row) === name);

    // Opens the chat by its row, the way a click does. The list is
    // virtual (only the rows around the scroll position exist) and may be
    // filtered, so a chat without a row is found through WhatsApp's
    // search, as the switcher does, out of sight.
    const openChat = async name => {
        const opened = () => openChatName() === name;
        const listed = !searchInput()?.value && rowNamed(name);
        if (listed) {
            openRow(listed);
            return await waitFor(opened, 1500);
        }
        setSearch(name);
        const found = await waitFor(() => rowNamed(name), 3000);
        if (found)
            openRow(found);
        const ok = !!found && await waitFor(opened, 1500);
        clearSearch();
        return ok;
    };

    // direction -1 is Back, 1 is Forward. A chat that no longer opens
    // (left, deleted, renamed) drops out and the next one is tried.
    const walk = async direction => {
        if (walking)
            return;
        walking = true;
        try {
            closePalette(false);
            // With no chat open, Back first reopens the last one.
            if (direction < 0 && !openChatName() && currentChat) {
                await openChat(currentChat);
                return;
            }
            const from = direction < 0 ? backStack : forwardStack;
            const to = direction < 0 ? forwardStack : backStack;
            while (from.length > 0) {
                const name = from.pop();
                if (await openChat(name)) {
                    if (currentChat)
                        to.push(currentChat);
                    currentChat = name;
                    return;
                }
            }
        } finally {
            walking = false;
        }
    };

    const back = () => walk(-1);
    const forward = () => walk(1);

    // --- Settings and Quit entries in the list menu ----------------------

    // A copy of the menu's last item, relabelled.
    const menuItemLike = (last, id, text, icon, onClick) => {
        const item = last.cloneNode(true);
        item.id = id;
        item.setAttribute("aria-label", text);
        item.tabIndex = -1;
        const glyph = item.querySelector("svg");
        if (glyph)
            glyph.outerHTML = icon;
        const label = Array.from(item.querySelectorAll("span, div")).reverse().find(el => el.children.length === 0 && el.textContent.trim());
        if (label)
            label.textContent = text;
        item.addEventListener("click", event => {
            event.preventDefault();
            event.stopPropagation();
            listMenuButton()?.click();
            onClick();
        });
        return item;
    };

    const addMenuItems = () => {
        const button = listMenuButton();
        if (!button || button.getAttribute("aria-expanded") !== "true")
            return;
        const menu = document.querySelector("[role=menu]");
        const items = menu ? menu.querySelectorAll("button[role=menuitem]:not([id^=isla-])") : [];
        if (items.length === 0 || menu.querySelector("#isla-quit-item"))
            return;
        const last = items[items.length - 1];
        if (settingsButton())
            last.before(menuItemLike(last, "isla-settings-item", "Settings", ICON_SETTINGS, () => settingsButton()?.click()));
        // Stops the background page (and its notifications) until the next
        // Super+W; the shell owns that, so it is only told.
        last.after(menuItemLike(last, "isla-quit-item", "Quit WhatsApp", ICON_QUIT, () => console.info("isla:quit")));
    };

    // --- Keeping up with WhatsApp's renders ------------------------------

    let scheduled = false;
    let recentsTimer = 0;

    function sync() {
        trackChat();
        const header = chatHeader();
        root.classList.toggle("isla-has-chat", !!header);
        if (header) {
            let toggle = document.getElementById("isla-drawer-toggle");
            if (!toggle || toggle.parentElement !== header) {
                toggle?.remove();
                toggle = toggleButton();
                header.prepend(toggle);
            }
            const folded = root.classList.contains("isla-folded");
            const label = folded ? "Show chat list (Ctrl+B)" : "Hide chat list (Ctrl+B)";
            if (toggle.title !== label) {
                toggle.title = label;
                toggle.setAttribute("aria-label", label);
            }
            const badge = toggle.querySelector(".isla-badge");
            const total = unreadTotal();
            const text = folded && total > 0 ? String(total) : "";
            if (badge.textContent !== text) {
                badge.textContent = text;
                badge.hidden = !text;
            }
            let bar = document.getElementById("isla-recents");
            const actions = header.lastElementChild;
            if (!bar || bar.parentElement !== header) {
                bar?.remove();
                bar = recentsBar();
                renderRecents(bar);
                if (actions && actions !== toggle)
                    actions.before(bar);
                else
                    header.append(bar);
            }
        }
        if (root.classList.contains("isla-palette")) {
            if (!searchInput())
                closePalette(false);
            else
                paintActive();
        }
        addMenuItems();
    }

    const schedule = () => {
        if (!scheduled) {
            scheduled = true;
            requestAnimationFrame(() => {
                scheduled = false;
                sync();
            });
        }
        clearTimeout(recentsTimer);
        recentsTimer = setTimeout(refreshRecents, 300);
    };

    const observer = new MutationObserver(schedule);
    observer.observe(document, {
        childList: true,
        subtree: true,
        characterData: true,
        attributes: true,
        attributeFilter: ["aria-selected", "aria-expanded", "src"]
    });
    cleanups.push(() => observer.disconnect(), () => clearTimeout(recentsTimer));

    // --- Keys ------------------------------------------------------------

    const plainCtrl = event => event.ctrlKey && !event.altKey && !event.shiftKey && !event.metaKey;
    const swallow = event => {
        event.preventDefault();
        event.stopImmediatePropagation();
    };

    // Capture on window runs before WhatsApp's own handlers (and before the
    // composer sees Ctrl+B as bold).
    listen(window, "keydown", event => {
        // Back and Forward, as in a browser.
        if (event.altKey && !event.ctrlKey && !event.shiftKey && !event.metaKey && (event.key === "ArrowLeft" || event.key === "ArrowRight")) {
            swallow(event);
            walk(event.key === "ArrowLeft" ? -1 : 1);
            return;
        }
        const key = event.key.toLowerCase();
        if (plainCtrl(event) && (key === "k" || event.code === "KeyK")) {
            swallow(event);
            togglePalette();
            return;
        }
        if (plainCtrl(event) && (key === "b" || event.code === "KeyB")) {
            swallow(event);
            toggleFolded();
            return;
        }
        if (!root.classList.contains("isla-palette"))
            return;
        if (event.key === "Escape") {
            swallow(event);
            closePalette();
        } else if (event.key === "ArrowDown" || event.key === "ArrowUp") {
            swallow(event);
            moveActive(event.key === "ArrowDown" ? 1 : -1);
        } else if (event.key === "Enter" && !event.shiftKey) {
            swallow(event);
            openActive();
        }
    }, true);

    // Typing a new query highlights its first result again.
    listen(document, "input", event => {
        if (root.classList.contains("isla-palette") && event.target === searchInput()) {
            active = -1;
            pane()?.scrollTo(0, 0);
            schedule();
        }
    }, true);

    listen(document, "mouseover", event => {
        if (!root.classList.contains("isla-palette"))
            return;
        const row = event.target.closest?.("#pane-side [role=row]");
        if (row && rowCell(row) && rowIndex(row) !== active) {
            active = rowIndex(row);
            paintActive();
        }
    }, true);

    listen(document, "mousedown", event => {
        if (!root.classList.contains("isla-palette") || !event.isTrusted)
            return;
        const column = listColumn();
        // The dimmed backdrop is the list column's ::before.
        if (event.target === column) {
            swallow(event);
            closePalette();
            return;
        }
        // A result picked with the pointer: WhatsApp opens it on this very
        // mousedown, then the sheet goes.
        const row = event.target.closest?.("#pane-side [role=row]");
        if (row && rowCell(row))
            setTimeout(() => closePalette(false), 0);
    }, true);

    root.classList.toggle("isla-folded", window.__islaFolded === true);
    sync();
    refreshRecents();

    window.__isla = {
        dispose() {
            closePalette(false);
            for (const cleanup of cleanups.splice(0))
                cleanup();
            root.classList.remove("isla-has-chat", "isla-sliding");
            for (const id of ["isla-drawer-toggle", "isla-recents", "isla-settings-item", "isla-quit-item"])
                document.getElementById(id)?.remove();
            for (const row of document.querySelectorAll("[data-isla-active]"))
                row.removeAttribute("data-isla-active");
            delete window.__isla;
        },
        toggleFolded,
        togglePalette,
        back,
        forward
    };
})();
