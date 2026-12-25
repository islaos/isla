/* The app's Redux store, which the partials after this one read and steer: found once the app has booted. */

// YouTube Music keeps its state (the player, the queue, the playing
// track's response) in one Redux store, held by <ytmusic-app>'s Polymer
// instance. On a cold load this script runs before the app boots, so
// whenStore(fn) waits for it (every 100 ms) and then calls fn(store)
// once. Uses the app's core.js `cleanups`.

const islaStore = () => document.querySelector("ytmusic-app")?.inst?.store ?? null;

const whenStore = (fn) => {
    const found = () => {
        const store = islaStore();
        if (store) fn(store);
        return store !== null;
    };
    if (found()) return;
    const wait = setInterval(() => found() && clearInterval(wait), 100);
    cleanups.push(() => clearInterval(wait));
};

// Calls fn(state) now and on every change of the store, until disposed.
const watchStore = (fn) =>
    whenStore((store) => {
        fn(store.getState());
        cleanups.push(store.subscribe(() => fn(store.getState())));
    });
