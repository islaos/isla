/* Start-up: exposes window.__isla, whose dispose undoes this run before the next. */
window.__isla = {
    dispose() {
        for (const cleanup of cleanups.splice(0))
            cleanup();
        delete window.__isla;
    }
};
