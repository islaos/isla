/*
 * Slack's column math: its wide sidebars set to 320 so a side view never unmounts the conversation.
 */
// Slack sizes its sidebar by tab: 24% (Home), 38% (DMs), 45% (Later),
// 50% (Activity). With a side view open (a profile, a thread) it drops to
// one column, unmounting the conversation, when less than 690 CSS px is
// left beside that sidebar, and the island's page (SlackView.qml) is far
// narrower than 50% + 690. The island draws its own sidebar card and
// ignores Slack's width, so the wide sidebars are set, through Slack's own
// actions (which also persist them), to a manual 320, Slack's minimum.
// Once per page, skipped when already set; any part missing, Slack is left
// as it is (and, under ISLA_SLACK_DEV, the health check line says so).
const COLUMN_WIDTH = 320;
const COLUMN_SETTERS = [
    ["setSidebarWideColumn", "sidebarWideWidthIntent", "sidebarWideWidthMode"],
    ["setSidebarExtraWideColumn", "sidebarExtraWideWidthIntent", "sidebarExtraWideWidthMode"],
    ["setSidebarLaterColumn", "sidebarLaterWidthIntent", "sidebarLaterWidthMode"],
];
let columnsTimer = 0;
let columnsTries = 0;
cleanups.push(() => clearTimeout(columnsTimer));

// The store of the open workspace: the nearest React provider above the
// client holding Slack's view layout.
const columnsStore = () => {
    const el = client();
    const key = el && Object.keys(el).find((k) => k.startsWith("__reactFiber"));
    for (let fiber = key ? el[key] : null; fiber; fiber = fiber.return) {
        const store = fiber.memoizedProps?.store;
        if (
            typeof store?.getState === "function" &&
            typeof store.dispatch === "function" &&
            store.getState()?.viewLayout
        )
            return store;
    }
    return null;
};

// One export of a module (the bundler exports through getters, and a
// getter of a module still loading throws).
const columnsExport = (exports, name) => {
    try {
        return exports[name];
    } catch {
        return null;
    }
};

// Slack's thunks, found by their own names in the bundler's module cache.
const columnsSetters = () => {
    let require = null;
    window.rspackChunkGantryV2?.push([
        [Symbol("isla")],
        {},
        (r) => {
            require = r;
        },
    ]);
    const found = new Map();
    for (const id in require?.c || {}) {
        const exports = require.c[id]?.exports;
        if (!exports || typeof exports !== "object") continue;
        for (const name in exports) {
            const value = columnsExport(exports, name);
            const meta = typeof value === "function" ? value.meta?.name : null;
            if (meta && COLUMN_SETTERS.some(([setter]) => setter === meta)) found.set(meta, value);
        }
        if (found.size === COLUMN_SETTERS.length) break;
    }
    return found;
};

const columnsMissing = (what) => {
    if (state.dev)
        console.log(
            `isla:health:${JSON.stringify({
                missing: [`columns: ${what}`],
            })}`
        );
};

const fixColumns = () => {
    const store = columnsStore();
    if (!store) {
        // The client has not rendered yet: again in a second, for a minute.
        if (++columnsTries < 60) columnsTimer = setTimeout(fixColumns, 1000);
        else columnsMissing("view layout store");
        return;
    }
    const layout = store.getState().viewLayout;
    const pending = COLUMN_SETTERS.filter(
        ([, intent, mode]) => layout[intent] !== COLUMN_WIDTH || layout[mode] !== "manual"
    );
    if (!pending.length) return;
    const setters = columnsSetters();
    for (const [setter, intent, mode] of pending) {
        const set = setters.get(setter);
        if (!set) {
            columnsMissing(setter);
            continue;
        }
        try {
            store.dispatch(
                set({
                    [intent]: COLUMN_WIDTH,
                    [mode]: "manual",
                })
            );
        } catch (error) {
            columnsMissing(`${setter}: ${error}`);
        }
    }
};
fixColumns();
