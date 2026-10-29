/* Hover scroll bars shared by the web apps: invisible at rest, shown while the pointer is near a scroll area's right edge. */

// The island's own rule (shell/ui/scroll/ScrollRail.qml): a scroll bar
// shows only when asked for, by pointing at the edge where it lives.
// Every bar is an 8 px WebKit bar with no arrows and a transparent thumb;
// the element that scrolls under the pointer gets `data-isla-edge`, which
// colors its thumb and track, while the pointer is within 16 px of its
// right edge or drags its thumb (an attribute, not a class: React apps
// rewrite className on a render). Chromium skips the ::-webkit-scrollbar
// rules on an element that sets `scrollbar-color` or `scrollbar-width`,
// so both are reset to auto everywhere; a page that hides its bar (the
// sign-in pages) does it with `::-webkit-scrollbar { display: none }`.
// Uses the app's core.js `listen`.
const edgeStyle = document.createElement("style");
edgeStyle.id = "isla-edge-scroll";
edgeStyle.textContent = `
    * { scrollbar-color: auto !important; scrollbar-width: auto !important; }
    ::-webkit-scrollbar { width: 8px !important; height: 8px !important; background: transparent !important; }
    ::-webkit-scrollbar-button { display: none !important; }
    ::-webkit-scrollbar-track, ::-webkit-scrollbar-corner { background: transparent !important; border: 0 !important; }
    ::-webkit-scrollbar-thumb { background: transparent !important; border: 0 !important; border-radius: 4px !important; min-height: 32px; }
    [data-isla-edge]::-webkit-scrollbar-track { background: var(--isla-fill, rgba(128, 128, 128, 0.1)) !important; }
    [data-isla-edge]::-webkit-scrollbar-thumb { background: var(--isla-ink-faint, rgba(128, 128, 128, 0.6)) !important; }
    [data-isla-edge]::-webkit-scrollbar-thumb:active { background: var(--isla-ink-dim, rgba(128, 128, 128, 0.8)) !important; }
`;
document.getElementById("isla-edge-scroll")?.remove();
(document.head || document.documentElement).appendChild(edgeStyle);
cleanups.push(() => edgeStyle.remove());

const edgeStrip = 16;
let edgeShown = null;

// The nearest element under the point that scrolls vertically.
const scrollerAt = (x, y) => {
    for (let el = document.elementFromPoint(x, y); el; el = el.parentElement) {
        if (el.scrollHeight <= el.clientHeight + 1)
            continue;
        const overflow = getComputedStyle(el).overflowY;
        if (overflow === "auto" || overflow === "scroll" || el === document.scrollingElement)
            return el;
    }
    return null;
};

// Marks `el` (or nothing) as the shown scroller; marking again restores
// the attribute if a render dropped it.
const showEdge = el => {
    if (edgeShown !== el)
        edgeShown?.removeAttribute("data-isla-edge");
    edgeShown = el;
    if (el && !el.hasAttribute("data-isla-edge"))
        el.setAttribute("data-isla-edge", "");
};
cleanups.push(() => showEdge(null));

const edgeMove = event => {
    // A thumb being dragged stays shown until the button is let go.
    if (event.buttons && edgeShown)
        return;
    const el = scrollerAt(event.clientX, event.clientY);
    const right = !el ? 0 : el === document.scrollingElement ? window.innerWidth : el.getBoundingClientRect().right;
    showEdge(el && right - event.clientX <= edgeStrip ? el : null);
};

listen(window, "mousemove", edgeMove, { capture: true, passive: true });
listen(document.documentElement, "mouseleave", () => showEdge(null));
