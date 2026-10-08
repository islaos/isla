/*
 * Keeping up with Slack's renders: the sync pass, its schedule, the observer, and Slack's theme class following the island's mode.
 */
let scheduled = 0;
let recentsTimer = 0;
let lastOthers = -1;
let lastTeams = "";

// The client, sidebar and open tab classes on <html>.
function syncRoot() {
    if (client())
        setRootClass("isla-client", true);
    setRootClass("isla-has-sidebar", !!sidebar());
    // The open tab (home, dms, activity, ...), for the css/ partials.
    const tab = /^tab_rail_(\w+?)_button$/.exec(document.querySelector(".p-tab_rail .p-tab_rail__button--active")?.getAttribute("data-qa") || "");
    const tabName = tab ? tab[1] : "";
    if ((root.dataset.islaTab || "") !== tabName)
        root.dataset.islaTab = tabName;
}

// Slack keeps its own preference (dark) and marks its theme root (<body>)
// with sk-client-theme--dark or --light. The css/ partials map Slack's
// tokens under either, so the class only matters to what Slack styles by
// its own hashed rules per theme (workflow composers, code highlighting):
// those follow --isla-scheme, which PagePalette.qml pushes with the
// palette. Swapping the class is a restyle in place: no reload, no flash,
// and Slack's saved preference is untouched. The scheme is read off the
// computed style (a forced restyle) only when the palette's
// <style id="isla-colors"> changed since the last sync.
let schemeColors = null;
let scheme = "dark";

function syncScheme() {
    const colors = document.getElementById("isla-colors")?.textContent ?? "";
    if (colors !== schemeColors) {
        schemeColors = colors;
        scheme = getComputedStyle(root).getPropertyValue("--isla-scheme").trim() === "light" ? "light" : "dark";
    }
    const want = scheme;
    const other = want === "light" ? "dark" : "light";
    for (const el of document.querySelectorAll(`.sk-client-theme--${other}`))
        el.classList.replace(`sk-client-theme--${other}`, `sk-client-theme--${want}`);
}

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

// The drawer button at the start of the top bar, with its label and badge.
function syncDrawerToggle(nav) {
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
}

// The recents bar and the avatar after it, at the end of the top bar.
function syncNavEnd(nav) {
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
    setRootClass("isla-has-avatar", !!avatar);
}

// Slack's caught-up Unreads has no way on: the mock's action, a primary
// pill that clicks Slack's own Threads link, labeled with that link's text.
function placeEmptyAction() {
    const empty = document.querySelector('[data-qa="unreads_view_empty_state"]');
    const link = document.querySelector('[data-qa="channel_sidebar_vall_threads"]');
    if (!empty || !link || empty.querySelector("#isla-empty-action"))
        return;
    const action = button("isla-empty-action", "", () => link.click());
    action.className = "c-button c-button--primary c-button--medium";
    action.textContent = link.textContent.trim();
    empty.append(action);
}

function sync() {
    syncRoot();
    syncScheme();
    reportCounts();

    const nav = topNav();
    if (nav) {
        syncDrawerToggle(nav);
        syncNavEnd(nav);
    }

    if (statusItem())
        enhanceUserMenu();
    placeUserMenu();
    markOpenThread();
    placeAutocomplete();
    markSwitcher();
    placeEmptyAction();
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
