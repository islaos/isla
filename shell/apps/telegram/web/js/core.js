/*
 * Telegram script, first partial: setup shared by the partials after it.
 *
 * The script partials in this folder share one function scope: Telegram.qml
 * joins them, in the order it lists, inside one (() => { ... })() wrapper,
 * injects the result into every load of the page, and runs it again when
 * they change (the previous run is disposed first). The look is all in
 * ../css; the script only adds key handling (the shared zoom keys), and
 * leaves Telegram as it ships otherwise.
 */
if (window.__isla)
    window.__isla.dispose();

const cleanups = [];

const listen = (target, type, handler, options) => {
    target.addEventListener(type, handler, options);
    cleanups.push(() => target.removeEventListener(type, handler, options));
};
