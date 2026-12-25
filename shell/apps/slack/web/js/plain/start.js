/*
 * Slack as it ships: the first count and the window.__isla API the shell calls.
 */
reportCounts();

window.__isla = {
    dispose() {
        for (const cleanup of cleanups.splice(0)) cleanup();
        delete window.__isla;
    },
    back: () => walk("back"),
    forward: () => walk("forward"),
    switchTeam,
    huddle: huddleApi,
    // Dev only (ISLA_SLACK_DEV=1): the fake huddle.
    ...(state.dev
        ? {
              huddleTest,
          }
        : {}),
};
