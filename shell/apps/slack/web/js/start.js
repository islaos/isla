/*
 * Start-up: the first sync and the window.__isla API the shell calls.
 */
root.classList.toggle("isla-folded", state.folded === true);
sync();
refreshRecents();

window.__isla = {
    dispose() {
        for (const cleanup of cleanups.splice(0)) cleanup();
        root.classList.remove("isla-has-sidebar", "isla-has-avatar", "isla-sliding");
        delete root.dataset.islaTab;
        for (const id of ["isla-drawer-toggle", "isla-recents", "isla-avatar"]) document.getElementById(id)?.remove();
        for (const row of document.querySelectorAll(".isla-menu-row, .isla-switcher-mark")) row.remove();
        delete window.__isla;
    },
    toggleFolded,
    openStatusMenu,
    back: () => walk("back"),
    forward: () => walk("forward"),
    switchTeam,
    huddle: huddleApi,
    // Dev only (ISLA_SLACK_DEV=1): the fake huddle and the selector check.
    ...(state.dev
        ? {
              huddleTest,
              health: healthSnapshot,
          }
        : {}),
};
