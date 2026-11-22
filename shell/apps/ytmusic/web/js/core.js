/*
 * YouTube Music script, first partial: setup shared by the partials after it.
 *
 * The script partials in this folder share one function scope: YouTubeMusic.qml
 * joins them, in the order it lists, inside one (() => { ... })() wrapper,
 * injects the result into every load of the page, and runs it again when
 * they change (the previous run is disposed first). The look is all in
 * ../css; the script adds the shared zoom keys and hover scroll bars, keeps
 * the page to music (audio only, the song version, no leave prompt), and
 * hands the stylesheet the playing cover and the names of the now playing
 * tabs. Everything it starts is undone through `cleanups`.
 */
if (window.__isla)
    window.__isla.dispose();

const cleanups = [];

const listen = (target, type, handler, options) => {
    target.addEventListener(type, handler, options);
    cleanups.push(() => target.removeEventListener(type, handler, options));
};
