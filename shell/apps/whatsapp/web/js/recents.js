/* The recent chats the folded conversation header carries, read from the list. */
// How long ago a row's timestamp is, in days (today is negative, later
// times first). Unknown formats rank after a week and keep list order.
const WEEKDAYS = ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"];
const age = (text) => {
    const t = text.trim().toLowerCase();
    const time = /^(\d{1,2}):(\d{2})\s*([ap])?\.?\s*m?\.?$/.exec(t);
    if (time) {
        let hours = Number(time[1]);
        if (time[3]) hours = (hours % 12) + (time[3] === "p" ? 12 : 0);
        return -(hours * 60 + Number(time[2])) / 1440;
    }
    if (t === "yesterday") return 1;
    const day = WEEKDAYS.indexOf(t);
    if (day >= 0) return (new Date().getDay() - day + 7) % 7 || 7;
    return 8;
};

let recents = [];
let recentsKey = "";

const readRecents = () => {
    // Chats only (the plain list), without the open one.
    const all = chatRows()
        .filter((row) => row.querySelector("[aria-selected=false]"))
        .map((row, order) => {
            const badge = row.querySelector("[data-testid=icon-unread-count]");
            const img = rowCell(row).querySelector("img");
            return {
                name: rowName(row),
                image: img && img.complete && img.naturalWidth > 0 ? img.currentSrc || img.src : "",
                unread: badge ? badge.textContent.trim() || " " : "",
                muted: !!row.querySelector("[data-testid^=mute]"),
                age: age(row.querySelector("[data-testid=cell-frame-primary-detail]")?.textContent || ""),
                order,
            };
        })
        .filter((chat) => chat.name);
    all.sort((a, b) => a.age - b.age || a.order - b.order);
    return all.slice(0, RECENT_COUNT);
};

const initials = (name) => {
    const words = name
        .replace(/[^\p{L}\p{N}\s]/gu, "")
        .trim()
        .split(/\s+/)
        .filter(Boolean);
    return ((words[0]?.[0] || "") + (words[1]?.[0] || "")).toUpperCase() || "?";
};

const recentsBar = () => {
    const bar = document.createElement("div");
    bar.id = "isla-recents";
    bar.setAttribute("role", "toolbar");
    bar.setAttribute("aria-label", "Recent chats");
    bar.addEventListener("click", (event) => {
        const item = event.target.closest(".isla-recent");
        if (!item) return;
        event.stopPropagation();
        const name = item.dataset.name;
        const row = chatRows().find((r) => rowName(r) === name);
        if (row) openRow(row);
    });
    return bar;
};

const renderRecents = (bar) => {
    bar.replaceChildren(
        ...recents.map((chat) => {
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
        })
    );
};

// The list shows something else than the chats while searching or
// filtered; the last plain reading stays until it comes back.
const refreshRecents = () => {
    const searching = !!searchInput()?.value || root.classList.contains("isla-palette");
    const filtered = document.querySelector("#all-filter[aria-selected=false]");
    if (searching || filtered) return;
    const next = readRecents();
    const key = JSON.stringify(next.map(({ name, image, unread, muted }) => [name, image, unread, muted]));
    if (key === recentsKey) return;
    recents = next;
    recentsKey = key;
    const bar = document.getElementById("isla-recents");
    if (bar) renderRecents(bar);
};
