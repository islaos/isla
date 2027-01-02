/* Start-up: exposes window.__isla, with the mouse's side buttons and the dispose of this run. */
window.__isla = {
    back: () => history.back(),
    forward: () => history.forward(),
    dispose() {
        for (const cleanup of cleanups.splice(0)) cleanup();
        delete window.__isla;
    },
};
