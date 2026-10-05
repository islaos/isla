/*
 * Slack's web client, reshaped for the island: the behavior half of
 * isla.css.
 *
 * Injected by Slack.qml into every load of the page, and run again when
 * this file changes (the previous run is disposed first). It only adds
 * classes to <html>, a few elements of its own (prefixed isla-) and key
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
 *            mouse's side buttons (Slack.qml).
 *   Teams    Every signed-in workspace (Slack's one client keeps them all
 *            connected) with its icon and counts, read off Slack's own
 *            workspace rail, which renders even while hidden: the island
 *            draws its rail from it ("isla:teams:<json>") and switches with
 *            switchTeam. Ctrl+1..9 opens a workspace, Ctrl+Shift+[ and ]
 *            the one before or after.
 */
(() => {
    if (window.__isla)
        window.__isla.dispose();

    const root = document.documentElement;
    const state = Object.assign({
        folded: false,
        pillCount: true,
        channelBanners: true
    }, window.__islaState || {});
    const RECENT_COUNT = 4;
    const cleanups = [];

    const listen = (target, type, handler, options) => {
        target.addEventListener(type, handler, options);
        cleanups.push(() => target.removeEventListener(type, handler, options));
    };

    const svg = (paths, size = 18) => `<svg viewBox="0 0 24 24" width="${size}" height="${size}" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${paths}</svg>`;
    const ICON_SIDEBAR = svg('<rect x="3.5" y="5" width="17" height="14" rx="3.5"/><path d="M9.5 5v14"/>', 20);
    const ICON_QUIT = svg('<path d="M12 3v8"/><path d="M6.3 6.8a8 8 0 1 0 11.4 0"/>');
    const ICON_MEETING = svg('<rect x="4" y="5" width="16" height="15" rx="3"/><path d="M8 3v4M16 3v4M4 10h16"/>');
    const ICON_FOCUS = svg('<path d="M4 15v-3a8 8 0 0 1 16 0v3"/><rect x="3" y="14" width="4" height="6" rx="1.5"/><rect x="17" y="14" width="4" height="6" rx="1.5"/>');
    const ICON_PILL = svg('<rect x="3" y="8" width="18" height="8" rx="4"/><circle cx="16" cy="12" r="1.5"/>');
    const ICON_BELL = svg('<path d="M6 16V11a6 6 0 0 1 12 0v5l1.5 2h-15z"/><path d="M10 20a2 2 0 0 0 4 0"/>');

    // Presets: Slack's own entry of the same name in its status dialog
    // when there is one (it brings the emoji and duration), else the text.
    const PRESETS = [
        {
            id: "isla-preset-meeting",
            label: "In a meeting",
            icon: ICON_MEETING
        },
        {
            id: "isla-preset-focus",
            label: "Focusing",
            icon: ICON_FOCUS
        }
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

    const focusComposer = () => document.querySelector(".p-view_contents--primary .ql-editor")?.focus();

    const digits = el => {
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

    // --- Teams -----------------------------------------------------------

    // Slack's rail item: the icon (an image, or initials), the mentions
    // badge or the unread dot, and a warning when signed out.
    const teams = () => teamItems().map(item => {
        const icon = item.querySelector(".c-team_icon");
        const image = /url\(["']?(https:[^"')]+)/.exec(icon?.style.backgroundImage || "");
        return {
            id: item.getAttribute("data-team") || "",
            name: icon?.getAttribute("aria-label") || "",
            icon: image ? image[1] : "",
            initials: image ? "" : (icon?.textContent || "").trim().slice(0, 2),
            active: item.getAttribute("data-team-active") === "true",
            mentions: digits(item.querySelector(".p-team_sidebar__mentions_badge")),
            unread: !!item.querySelector(".p-team_sidebar__unread_dot"),
            signedOut: !!item.querySelector(".p-team_sidebar__signed_out_badge, .p-team_sidebar__locked_badge")
        };
    }).filter(team => team.id !== "");

    // A click on Slack's own item, which switches as Slack does.
    const switchTeam = id => {
        teamItems().find(item => item.getAttribute("data-team") === id)?.click();
    };

    const switchTeamBy = step => {
        const items = teamItems();
        const at = items.findIndex(item => item.getAttribute("data-team-active") === "true");
        items[(Math.max(at, 0) + step + items.length) % items.length]?.click();
    };

    // --- Drawer ----------------------------------------------------------

    const setFolded = folded => {
        root.classList.toggle("isla-folded", folded);
        state.folded = folded;
        console.info(`isla:folded:${folded ? 1 : 0}`);
        if (folded && sidebar()?.contains(document.activeElement))
            focusComposer();
        schedule();
    };

    let slideTimer = 0;
    const toggleFolded = () => {
        root.classList.add("isla-sliding");
        clearTimeout(slideTimer);
        slideTimer = setTimeout(() => root.classList.remove("isla-sliding"), 300);
        setFolded(!root.classList.contains("isla-folded"));
    };
    cleanups.push(() => clearTimeout(slideTimer));

    const button = (id, html, onClick) => {
        const el = document.createElement("button");
        el.id = id;
        el.type = "button";
        el.className = "isla-button";
        el.innerHTML = html;
        el.addEventListener("click", event => {
            event.preventDefault();
            event.stopPropagation();
            onClick(event);
        });
        return el;
    };

    // --- Recents ---------------------------------------------------------

    let recents = [];
    let recentsKey = "";

    const rowId = row => row.getAttribute("data-qa-channel-sidebar-channel-id") || "";
    // The row's name, without the "you" label Slack adds to your own DM.
    const rowName = row => {
        const el = row.querySelector(".p-channel_sidebar__name");
        const label = el?.querySelector(".p-channel_sidebar__member_label")?.textContent || "";
        return (el?.textContent || "").replace(label, "").trim();
    };
    const rowBadge = row => digits(row.querySelector(".p-channel_sidebar__badge, .c-mention_badge, .c-badge"));
    const rowUnread = row => row.matches(".p-channel_sidebar__channel--unread, .p-channel_sidebar__link--unread") || !!row.querySelector(".p-channel_sidebar__channel--unread, .p-channel_sidebar__link--unread");

    // Conversations with something new, mentions first, without the open
    // one. Rows outside the sidebar's render (scrolled away) are not
    // known; the folded sidebar keeps its top rendered.
    const readRecents = () => {
        const found = [];
        rows().forEach((row, order) => {
            if (row.getAttribute("data-qa-channel-sidebar-channel-is-selected") === "true")
                return;
            const badge = rowBadge(row);
            if (!badge && !rowUnread(row))
                return;
            const name = rowName(row);
            if (!name)
                return;
            const img = row.querySelector(".p-channel_sidebar__user_avatar img, [data-qa='channel_prefix'] img");
            found.push({
                id: rowId(row),
                name,
                badge,
                muted: row.getAttribute("data-qa-channel-sidebar-channel-is-muted") === "true",
                type: row.getAttribute("data-qa-channel-sidebar-channel-type") || "",
                image: img && img.complete && img.naturalWidth > 0 ? (img.currentSrc || img.src) : "",
                order
            });
        });
        found.sort((a, b) => b.badge - a.badge || a.order - b.order);
        return found.slice(0, RECENT_COUNT);
    };

    const openRecent = id => {
        const row = rows().find(r => rowId(r) === id);
        if (row) {
            row.click();
            return;
        }
        // Another tab is open: Home lists every conversation.
        homeTab()?.click();
        setTimeout(() => rows().find(r => rowId(r) === id)?.click(), 400);
    };

    const recentsBar = () => {
        const bar = document.createElement("div");
        bar.id = "isla-recents";
        bar.setAttribute("role", "toolbar");
        bar.setAttribute("aria-label", "Conversations with something new");
        bar.addEventListener("click", event => {
            const item = event.target.closest(".isla-recent");
            if (!item)
                return;
            event.preventDefault();
            event.stopPropagation();
            openRecent(item.dataset.id);
        });
        return bar;
    };

    const renderRecents = bar => {
        bar.replaceChildren(...recents.map(chat => {
            const item = document.createElement("button");
            item.type = "button";
            item.className = "isla-recent";
            item.dataset.id = chat.id;
            item.title = chat.name;
            item.setAttribute("aria-label", chat.badge ? `${chat.name}, ${chat.badge} new` : chat.name);
            if (chat.image) {
                const img = document.createElement("img");
                img.src = chat.image;
                img.alt = "";
                img.draggable = false;
                item.append(img);
            } else {
                const glyph = document.createElement("span");
                glyph.className = "isla-glyph";
                glyph.textContent = chat.type === "im" || chat.type === "mpim" ? "@" : "#";
                item.append(glyph);
            }
            const name = document.createElement("span");
            name.className = "isla-name";
            name.textContent = chat.name;
            item.append(name);
            if (chat.badge) {
                const badge = document.createElement("span");
                badge.className = chat.muted ? "isla-badge isla-muted" : "isla-badge";
                badge.textContent = String(chat.badge);
                item.append(badge);
            }
            return item;
        }));
    };

    const refreshRecents = () => {
        if (rows().length === 0)
            return;
        const next = readRecents();
        const key = JSON.stringify(next.map(({
                    id,
                    name,
                    badge,
                    image
                }) => [id, name, badge, image]));
        if (key === recentsKey)
            return;
        recents = next;
        recentsKey = key;
        const bar = document.getElementById("isla-recents");
        if (bar)
            renderRecents(bar);
    };

    // --- Status menu -----------------------------------------------------

    // The menu opened from the island's avatar, until it closes.
    let menuFromAvatar = false;

    const initials = name => {
        const words = name.replace(/[^\p{L}\p{N}\s]/gu, "").trim().split(/\s+/).filter(Boolean);
        return ((words[0]?.[0] || "") + (words[1]?.[0] || "")).toUpperCase() || "?";
    };

    const presenceOf = el => {
        const dot = el?.querySelector(".c-presence");
        if (!dot)
            return "";
        if (dot.matches("[class*='c-presence--active']"))
            return "active";
        return "away";
    };

    const syncAvatar = avatar => {
        const user = userButton();
        const img = user?.querySelector("img");
        const src = img && img.complete && img.naturalWidth > 0 ? (img.currentSrc || img.src) : "";
        const label = user?.getAttribute("aria-label") || "";
        const current = avatar.firstElementChild;
        if (src) {
            if (current?.tagName !== "IMG" || current.src !== src) {
                const picture = document.createElement("img");
                picture.src = src;
                picture.alt = "";
                picture.draggable = false;
                avatar.replaceChildren(picture);
            }
        } else {
            const letters = initials(label.replace(/^[^:]*:\s*/, ""));
            if (current?.className !== "isla-initials" || current.textContent !== letters) {
                const span = document.createElement("span");
                span.className = "isla-initials";
                span.textContent = letters;
                avatar.replaceChildren(span);
            }
        }
        const presence = presenceOf(user);
        if (avatar.dataset.presence !== presence)
            avatar.dataset.presence = presence;
        const title = label ? `${label} (status and notifications)` : "Status and notifications";
        if (avatar.title !== title) {
            avatar.title = title;
            avatar.setAttribute("aria-label", title);
        }
    };

    const openStatusMenu = () => {
        const user = userButton();
        if (!user)
            return;
        menuFromAvatar = true;
        user.click();
        schedule();
    };

    // The list that holds the user menu's rows, and the row holding `el`.
    const menuList = () => {
        let el = statusItem();
        while (el && el !== document.body) {
            if (el.querySelector(":scope > .c-menu_item__li"))
                return el;
            el = el.parentElement;
        }
        return null;
    };
    const rowOf = (list, el) => Array.from(list.children).find(child => child.contains(el)) || null;

    const closeMenu = () => {
        const target = document.activeElement && document.activeElement !== document.body ? document.activeElement : (menuList() || document.body);
        target.dispatchEvent(new KeyboardEvent("keydown", {
            key: "Escape",
            code: "Escape",
            keyCode: 27,
            which: 27,
            bubbles: true,
            cancelable: true
        }));
    };

    // A copy of one of Slack's plain rows, relabelled. Copies carry none of
    // React's handlers: only the listener added here runs.
    const menuRow = (template, id, label, icon, onClick, checked) => {
        const row = template.cloneNode(true);
        row.id = id;
        row.classList.add("isla-menu-row");
        for (const el of row.querySelectorAll("[id]"))
            el.removeAttribute("id");
        const buttonEl = row.querySelector(".c-menu_item__button") || row;
        buttonEl.classList.remove("c-menu_item__button--highlighted", "c-menu_item__button--with_submenu", "c-menu_item__button--checked", "c-menu_item__button--danger");
        buttonEl.removeAttribute("aria-haspopup");
        buttonEl.setAttribute("data-qa", id);
        buttonEl.setAttribute("aria-label", label);
        // Slack's icon, shortcut, tag and badge slots go; the label stays.
        const labelEl = buttonEl.querySelector(".c-menu_item__label");
        for (const child of Array.from(buttonEl.children))
            if (child !== labelEl && !child.contains(labelEl))
                child.remove();
        if (labelEl)
            labelEl.textContent = label;
        else
            buttonEl.textContent = label;
        if (icon) {
            const glyph = document.createElement("span");
            glyph.className = "c-menu_item__icon isla-menu-icon";
            glyph.innerHTML = icon;
            buttonEl.prepend(glyph);
        }
        if (checked !== undefined) {
            buttonEl.setAttribute("role", "menuitemcheckbox");
            const knob = document.createElement("span");
            knob.className = "isla-switch";
            buttonEl.append(knob);
        }
        const target = checked !== undefined ? buttonEl : row;
        if (checked !== undefined) {
            buttonEl.setAttribute("aria-checked", String(checked));
            row.setAttribute("aria-checked", String(checked));
        }
        row.addEventListener("click", event => {
            event.preventDefault();
            event.stopPropagation();
            onClick(target, row);
        });
        return row;
    };

    const separatorLike = list => {
        const sep = list.querySelector(":scope > .c-menu_separator__li");
        if (!sep)
            return null;
        const copy = sep.cloneNode(true);
        copy.classList.add("isla-menu-row");
        return copy;
    };

    const setPref = (key, value) => {
        state[key] = value;
        console.info(`isla:pref:${key}:${value ? 1 : 0}`);
    };

    const toggleRow = (template, id, label, icon, key) => menuRow(template, id, label, icon, (target, row) => {
        const value = !state[key];
        setPref(key, value);
        target.setAttribute("aria-checked", String(value));
        row.setAttribute("aria-checked", String(value));
    }, state[key]);

    const waitFor = (find, timeout = 3000) => new Promise(resolve => {
        const started = Date.now();
        const poll = () => {
            const found = find();
            if (found || Date.now() - started > timeout)
                resolve(found || null);
            else
                setTimeout(poll, 60);
        };
        poll();
    });

    // Slack's status dialog, filled with `label`: Slack's preset of that
    // name when it lists one, else the text. Saving is left to Slack's own
    // Save button.
    const applyPreset = async label => {
        const item = statusItem();
        if (!item)
            return;
        item.click();
        const presets = await waitFor(() => {
            const all = document.querySelectorAll(".p-custom_status_modal__preset_container");
            return all.length > 0 ? all : null;
        });
        const wanted = label.toLowerCase();
        const preset = presets ? Array.from(presets).find(el => el.textContent.trim().toLowerCase().startsWith(wanted)) : null;
        if (preset) {
            (preset.querySelector("button, [role='button'], [role='option']") || preset).click();
            return;
        }
        const input = await waitFor(() => document.querySelector("[data-qa='custom_status_input_body'] [contenteditable='true'], [data-qa='custom_status_input_body'][contenteditable='true']"));
        if (input) {
            input.focus();
            document.execCommand("selectAll", false);
            document.execCommand("insertText", false, label);
        }
    };

    const enhanceUserMenu = () => {
        const list = menuList();
        if (!list || list.querySelector(":scope > #isla-quit-item"))
            return;
        // A plain row to copy: no submenu, not the presence row (its label
        // carries markup).
        const template = Array.from(list.querySelectorAll(":scope > .c-menu_item__li")).find(li => {
            const b = li.querySelector(".c-menu_item__button");
            return b && !b.hasAttribute("aria-haspopup") && !li.querySelector("strong");
        });
        if (!template)
            return;
        const statusRow = rowOf(list, statusItem());
        if (statusRow) {
            const presets = PRESETS.map(preset => menuRow(template, preset.id, preset.label, preset.icon, () => {
                applyPreset(preset.label);
            }));
            statusRow.after(...presets);
        }
        // The island's toggles close the availability group (status, away,
        // pause notifications), before Slack's Profile and Preferences.
        const dndRow = Array.from(list.children).find(child => child.querySelector(".p-ia__main_menu__dnd_label"));
        const toggles = [toggleRow(template, "isla-pref-pill", "Mention count in the pill", ICON_PILL, "pillCount"), toggleRow(template, "isla-pref-banners", "Banners for channels", ICON_BELL, "channelBanners")];
        const separator = separatorLike(list);
        if (dndRow) {
            dndRow.after(...(separator ? [separator] : []), ...toggles);
        } else {
            list.append(...(separator ? [separator] : []), ...toggles);
        }
        // Quit stops the background page (and its notifications) until the
        // next Super+A; the shell owns that, so it is only told.
        const quit = menuRow(template, "isla-quit-item", "Quit Slack", ICON_QUIT, () => {
            closeMenu();
            console.info("isla:quit");
        });
        const tail = separatorLike(list);
        list.append(...(tail ? [tail] : []), quit);
    };

    // Slack anchors its user menu to the tab rail's avatar; opened from the
    // island's avatar it moves under that one. Slack rewrites the popover's
    // inline position when it re-measures, so the popover is watched while
    // it is open and put back each time.
    let placed = null;
    const placeObserver = new MutationObserver(() => placeUserMenu());
    cleanups.push(() => placeObserver.disconnect());

    const placeUserMenu = () => {
        const item = statusItem();
        const avatar = document.getElementById("isla-avatar");
        const content = item?.closest(".c-popover__content, .ReactModal__Content") ?? null;
        if (!item)
            menuFromAvatar = false;
        if (!menuFromAvatar || !avatar || !content) {
            if (placed) {
                placeObserver.disconnect();
                placed = null;
            }
            return;
        }
        if (placed !== content) {
            placeObserver.disconnect();
            placeObserver.observe(content, {
                attributes: true,
                attributeFilter: ["style"]
            });
            placed = content;
        }
        const anchor = avatar.getBoundingClientRect();
        const width = content.getBoundingClientRect().width;
        const left = `${Math.round(Math.max(8, Math.min(window.innerWidth - width - 8, anchor.right - width)))}px`;
        const top = Math.round(anchor.bottom + 6);
        const wanted = {
            left,
            top: `${top}px`,
            bottom: "auto",
            "max-height": `${Math.round(window.innerHeight - top - 8)}px`,
            "overflow-y": "auto"
        };
        // Only what differs is written, so the observer settles.
        for (const [name, value] of Object.entries(wanted))
            if (content.style.getPropertyValue(name) !== value || content.style.getPropertyPriority(name) !== "important")
                content.style.setProperty(name, value, "important");
    };

    // --- History ---------------------------------------------------------

    // Back and Forward for the mouse's side buttons, which Slack.qml passes
    // on: they press Slack's own history arrows in the top bar, so its
    // history stays the one it shows. Alt+Left and Alt+Right are Slack's.
    const walk = direction => {
        const arrow = document.querySelector(`[data-qa='history_${direction}_button']`);
        if (arrow && arrow.getAttribute("aria-disabled") !== "true")
            arrow.click();
    };

    // --- Keeping up with Slack's renders ---------------------------------

    let scheduled = 0;
    let recentsTimer = 0;
    let lastOthers = -1;
    let lastTeams = "";

    function sync() {
        if (client())
            root.classList.add("isla-client");
        root.classList.toggle("isla-has-sidebar", !!sidebar());
        // The open tab (home, dms, activity, ...), for isla.css.
        const tab = /^tab_rail_(\w+?)_button$/.exec(document.querySelector(".p-tab_rail .p-tab_rail__button--active")?.getAttribute("data-qa") || "");
        const tabName = tab ? tab[1] : "";
        if ((root.dataset.islaTab || "") !== tabName)
            root.dataset.islaTab = tabName;

        const others = otherCount();
        if (others !== lastOthers) {
            lastOthers = others;
            console.info(`isla:others:${others}`);
        }

        const teamList = JSON.stringify(teams());
        if (teamList !== lastTeams) {
            lastTeams = teamList;
            console.info(`isla:teams:${teamList}`);
        }

        const nav = topNav();
        if (nav) {
            let toggle = document.getElementById("isla-drawer-toggle");
            if (!toggle || toggle.parentElement !== nav) {
                toggle?.remove();
                toggle = button("isla-drawer-toggle", ICON_SIDEBAR + '<span class="isla-badge" hidden></span>', toggleFolded);
                nav.prepend(toggle);
            }
            const folded = root.classList.contains("isla-folded");
            const label = folded ? "Show sidebar (Ctrl+B)" : "Hide sidebar (Ctrl+B)";
            if (toggle.title !== label) {
                toggle.title = label;
                toggle.setAttribute("aria-label", label);
            }
            const badge = toggle.querySelector(".isla-badge");
            const total = titleCount();
            const text = folded && total > 0 ? String(total) : "";
            if (badge.textContent !== text) {
                badge.textContent = text;
                badge.hidden = !text;
            }

            let bar = document.getElementById("isla-recents");
            if (!bar || bar.parentElement !== nav) {
                bar?.remove();
                bar = recentsBar();
                renderRecents(bar);
                nav.append(bar);
            }

            let avatar = document.getElementById("isla-avatar");
            if (userButton()) {
                if (!avatar || avatar.parentElement !== nav) {
                    avatar?.remove();
                    avatar = button("isla-avatar", "", openStatusMenu);
                    nav.append(avatar);
                }
                syncAvatar(avatar);
            } else {
                avatar?.remove();
                avatar = null;
            }
            root.classList.toggle("isla-has-avatar", !!avatar);
        }

        if (statusItem())
            enhanceUserMenu();
        placeUserMenu();
    }

    // Timers rather than animation frames: the page keeps running hidden
    // (the island closed), where frames stop but the counts still matter.
    const schedule = () => {
        if (!scheduled)
            scheduled = setTimeout(() => {
                scheduled = 0;
                sync();
            }, 50);
        clearTimeout(recentsTimer);
        recentsTimer = setTimeout(refreshRecents, 300);
    };

    const observer = new MutationObserver(schedule);
    observer.observe(document, {
        childList: true,
        subtree: true,
        characterData: true,
        attributes: true,
        attributeFilter: ["class", "data-qa-channel-sidebar-channel-is-selected", "data-team-active", "src", "aria-label"]
    });
    cleanups.push(() => observer.disconnect(), () => clearTimeout(scheduled), () => clearTimeout(recentsTimer));
    listen(window, "resize", schedule);

    // --- Keys ------------------------------------------------------------

    const plainCtrl = event => event.ctrlKey && !event.altKey && !event.shiftKey && !event.metaKey;

    // Capture on window runs before Slack's own handlers (and before the
    // composer takes Ctrl+B as bold).
    listen(window, "keydown", event => {
        if (plainCtrl(event) && (event.key.toLowerCase() === "b" || event.code === "KeyB") && root.classList.contains("isla-has-sidebar")) {
            event.preventDefault();
            event.stopImmediatePropagation();
            toggleFolded();
            return;
        }
        // Ctrl+1..9 and Ctrl+Shift+[ / ] (the two keys after P) switch
        // workspaces while there are several.
        if (event.ctrlKey && !event.altKey && !event.metaKey && teamItems().length > 1) {
            const digit = /^Digit([1-9])$/.exec(event.code);
            const step = !event.shiftKey ? 0 : event.code === "BracketLeft" ? -1 : event.code === "BracketRight" ? 1 : 0;
            const target = digit && !event.shiftKey ? teamItems()[Number(digit[1]) - 1] : null;
            if (target || step) {
                event.preventDefault();
                event.stopImmediatePropagation();
                if (target)
                    target.click();
                else
                    switchTeamBy(step);
                return;
            }
        }
        // Ctrl+= / Ctrl++ / Ctrl+- / Ctrl+0 zoom the view, like a browser;
        // the shell owns the zoom (it is saved), so it is only told.
        if (event.ctrlKey && !event.altKey && !event.metaKey) {
            const step = ["=", "+"].includes(event.key) || event.code === "NumpadAdd" ? "in"
                : event.key === "-" || event.code === "NumpadSubtract" ? "out"
                : event.key === "0" || event.code === "Numpad0" ? "reset" : "";
            if (step) {
                event.preventDefault();
                event.stopImmediatePropagation();
                console.info(`isla:zoom:${step}`);
            }
        }
    }, true);

    root.classList.toggle("isla-folded", state.folded === true);
    sync();
    refreshRecents();

    window.__isla = {
        dispose() {
            for (const cleanup of cleanups.splice(0))
                cleanup();
            root.classList.remove("isla-has-sidebar", "isla-has-avatar", "isla-sliding");
            delete root.dataset.islaTab;
            for (const id of ["isla-drawer-toggle", "isla-recents", "isla-avatar"])
                document.getElementById(id)?.remove();
            for (const row of document.querySelectorAll(".isla-menu-row"))
                row.remove();
            delete window.__isla;
        },
        toggleFolded,
        openStatusMenu,
        back: () => walk("back"),
        forward: () => walk("forward"),
        switchTeam
    };
})();
