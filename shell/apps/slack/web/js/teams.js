/*
 * Slack's signed-in workspaces: read off its workspace rail and switched.
 */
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
