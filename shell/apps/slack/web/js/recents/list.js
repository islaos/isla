/*
 * Recents: the conversations with something new, in the top bar while folded.
 */
let recents = [];
let recentsKey = "";

const rowId = (row) => row.getAttribute("data-qa-channel-sidebar-channel-id") || "";
// The row's name, without the "you" label Slack adds to your own DM.
const rowName = (row) => {
    const el = row.querySelector(".p-channel_sidebar__name");
    const label = el?.querySelector(".p-channel_sidebar__member_label")?.textContent || "";
    return (el?.textContent || "").replace(label, "").trim();
};
const rowBadge = (row) => digits(row.querySelector(".p-channel_sidebar__badge, .c-mention_badge, .c-badge"));
const rowUnread = (row) =>
    row.matches(".p-channel_sidebar__channel--unread, .p-channel_sidebar__link--unread") ||
    !!row.querySelector(".p-channel_sidebar__channel--unread, .p-channel_sidebar__link--unread");

// Conversations with something new, mentions first, without the open
// one. Rows outside the sidebar's render (scrolled away) are not
// known; the folded sidebar keeps its top rendered.
const readRecents = () => {
    const found = [];
    rows().forEach((row, order) => {
        if (row.getAttribute("data-qa-channel-sidebar-channel-is-selected") === "true") return;
        const badge = rowBadge(row);
        if (!badge && !rowUnread(row)) return;
        const name = rowName(row);
        if (!name) return;
        const img = row.querySelector(".p-channel_sidebar__user_avatar img, [data-qa='channel_prefix'] img");
        found.push({
            id: rowId(row),
            name,
            badge,
            muted: row.getAttribute("data-qa-channel-sidebar-channel-is-muted") === "true",
            type: row.getAttribute("data-qa-channel-sidebar-channel-type") || "",
            image: img && img.complete && img.naturalWidth > 0 ? img.currentSrc || img.src : "",
            order,
        });
    });
    found.sort((a, b) => b.badge - a.badge || a.order - b.order);
    return found.slice(0, RECENT_COUNT);
};

const openRecent = (id) => {
    const row = rows().find((r) => rowId(r) === id);
    if (row) {
        row.click();
        return;
    }
    // Another tab is open: Home lists every conversation.
    homeTab()?.click();
    setTimeout(
        () =>
            rows()
                .find((r) => rowId(r) === id)
                ?.click(),
        400
    );
};
