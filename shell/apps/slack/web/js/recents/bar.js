// recents: bar.

const recentsBar = () => {
    const bar = document.createElement("div");
    bar.id = "isla-recents";
    bar.setAttribute("role", "toolbar");
    bar.setAttribute("aria-label", "Conversations with something new");
    bar.addEventListener("click", (event) => {
        const item = event.target.closest(".isla-recent");
        if (!item) return;
        event.preventDefault();
        event.stopPropagation();
        openRecent(item.dataset.id);
    });
    return bar;
};

const renderRecents = (bar) => {
    bar.replaceChildren(
        ...recents.map((chat, index) => {
            const item = document.createElement("button");
            item.type = "button";
            item.className = "isla-recent";
            item.dataset.id = chat.id;
            // The label is the island's tooltip (drawer.js), not a title: Qt
            // would show its own native tooltip beside it.
            item.setAttribute("aria-label", chat.badge ? `${chat.name}, ${chat.badge} new` : chat.name);
            item.style.setProperty("--isla-stagger", `${index * 30}ms`);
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
            // A person by first name; group DMs and channels as Slack names them.
            name.textContent = chat.type === "im" ? chat.name.split(/\s+/)[0] : chat.name;
            item.append(name);
            if (chat.badge) {
                const badge = document.createElement("span");
                badge.className = chat.muted ? "isla-badge isla-muted" : "isla-badge";
                badge.textContent = String(chat.badge);
                item.append(badge);
            }
            return item;
        })
    );
};

const refreshRecents = () => {
    if (rows().length === 0) return;
    const next = readRecents();
    const key = JSON.stringify(next.map(({ id, name, badge, image }) => [id, name, badge, image]));
    if (key === recentsKey) return;
    recents = next;
    recentsKey = key;
    const bar = document.getElementById("isla-recents");
    if (bar) renderRecents(bar);
};

// Ctrl+K: Slack's own rows for unread conversations name them only; each
// takes the sidebar's count, or the accent dot, as the recents bar does.
// Rows the sidebar has not rendered stay as Slack draws them.
const switcherMark = (item, known) => {
    const row = known.get(item.dataset.id);
    const badge = row ? rowBadge(row) : 0;
    let mark = item.querySelector(":scope > .isla-switcher-mark");
    if (!badge && !(row && rowUnread(row))) {
        mark?.remove();
        return;
    }
    if (!mark) {
        mark = document.createElement("span");
        item.insertBefore(mark, item.querySelector(":scope > .c-search_autocomplete__suggestion_item_right"));
    }
    const muted = row.getAttribute("data-qa-channel-sidebar-channel-is-muted") === "true";
    const cls = !badge
        ? "isla-switcher-mark isla-dot"
        : muted
          ? "isla-switcher-mark isla-badge isla-muted"
          : "isla-switcher-mark isla-badge";
    const text = badge ? String(badge) : "";
    if (mark.className !== cls) mark.className = cls;
    if (mark.textContent !== text) mark.textContent = text;
};

const markSwitcher = () => {
    const items = document.querySelectorAll(".c-search_modal .c-search_autocomplete__suggestion_item[data-id]");
    if (items.length === 0) return;
    const known = new Map(rows().map((row) => [rowId(row), row]));
    items.forEach((item) => switcherMark(item, known));
};
