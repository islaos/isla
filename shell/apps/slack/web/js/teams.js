/*
 * Slack's signed-in workspaces: read off its workspace rail, reported and switched.
 */
let lastOthers = -1;
let lastTeams = "";

// Slack's rail item: the icon (an image, or initials), the mentions
// badge or the unread dot, and a warning when signed out. Null off the
// client (a workspace's sign-in page has no rail): the shell keeps the
// workspaces it last knew instead of an empty list.
const teams = () =>
    !client()
        ? null
        : teamItems()
              .map((item) => {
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
                      signedOut: !!item.querySelector(
                          ".p-team_sidebar__signed_out_badge, .p-team_sidebar__locked_badge"
                      ),
                  };
              })
              .filter((team) => team.id !== "");

// The other workspaces' mentions and the workspace list, when they change.
function reportCounts() {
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
}

// A click on Slack's own item, which switches as Slack does; off the
// client (a sign-in page) there is no rail, so the workspace's client
// URL is loaded instead.
const switchTeam = (id) => {
    if (!client()) {
        if (/^[TE][A-Z0-9]+$/.test(id)) location.assign(`https://app.slack.com/client/${id}`);
        return;
    }
    teamItems()
        .find((item) => item.getAttribute("data-team") === id)
        ?.click();
};

const switchTeamBy = (step) => {
    const items = teamItems();
    const at = items.findIndex((item) => item.getAttribute("data-team-active") === "true");
    items[(Math.max(at, 0) + step + items.length) % items.length]?.click();
};
