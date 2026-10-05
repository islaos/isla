/* Start-up: restores the folded state, runs the first sync and exposes window.__isla. */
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
