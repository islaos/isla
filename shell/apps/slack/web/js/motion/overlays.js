/* Overlay motion: tags Slack's portal overlays as they enter and plays their exit on a ghost clone. */

/*
 * Slack mounts every menu, select list, tooltip, popover, modal and toast
 * in a portal appended to <body> (.ReactModalPortal, .c-sk-modal_portal
 * for its kit modals), and drops it at once when it closes, so CSS alone
 * can animate the way in but never the way out.
 * Watched here, cheaply: <body>'s own children and each portal's own
 * children (no subtree observation). An overlay (a portal's child)
 * entering gets data-isla-motion="<kind>" and .isla-enter, and motion.css
 * plays it; when Slack removes it, a clone of it (same classes and
 * inline position, aria-hidden, inert, no ids, pointer-events none) is
 * put back with .isla-exit and removed when its animation ends, or after
 * a fallback. Overlays Slack closes with its own before-close delay play
 * the exit in place, without a ghost. Menus are placed off the control
 * that opened them (anchor.js). No ghosts with reduced motion.
 */

const MOTION_EXIT_FALLBACK = 400;
const motionReduced = window.matchMedia("(prefers-reduced-motion: reduce)");
const motionGhosts = new Set();

// The first kind whose part the overlay holds (or is).
const MOTION_KINDS = [
    ["toast", ".c-toast, .p-huddle_invite, .p-huddle_invite_window"],
    ["tip", '[data-qa="tooltip-popover"], .c-tooltip__tip'],
    ["menu", ".c-menu:not(.p-emoji_picker, .p-gif_picker), .c-select_options_list"],
    ["pop", ".c-popover__content"],
    ["modal", ".ReactModal__Content"]
];

const motionKind = overlay => {
    for (const [kind, selector] of MOTION_KINDS) {
        if (overlay.matches(selector) || overlay.querySelector(selector))
            return kind;
    }
    return null;
};

// The control each open menu came from and its submenu watcher (anchor.js),
// released on exit.
const motionTriggers = new WeakMap();

const motionEnter = overlay => {
    if (!(overlay instanceof HTMLElement) || overlay.classList.contains("isla-exit"))
        return;
    const kind = motionKind(overlay);
    if (!kind)
        return;
    overlay.dataset.islaMotion = kind;
    overlay.classList.add("isla-enter");
    // Menus, and the reaction picker its toolbar button opened.
    if (kind === "menu" || kind === "pop" && overlay.querySelector('[data-qa="emoji-picker"]'))
        motionTriggers.set(overlay, [anchorPlace(overlay), anchorSubmenus(overlay)]);
    // The user menu opened from the top bar's avatar goes under it now,
    // in this microtask, before its first frame: left to the next sync it
    // painted a frame or two at Slack's spot by the rail (avatar.js).
    if (kind === "menu" && menuFromAvatar)
        placeUserMenu();
};

const motionGhost = overlay => {
    if (!(overlay instanceof HTMLElement) || !overlay.dataset.islaMotion)
        return;
    const anchored = motionTriggers.get(overlay);
    if (anchored)
        anchorRelease(anchored);
    if (motionReduced.matches || overlay.classList.contains("ReactModal__Overlay--before-close"))
        return;
    const ghost = overlay.cloneNode(true);
    ghost.classList.remove("isla-enter");
    ghost.classList.add("isla-exit");
    ghost.setAttribute("aria-hidden", "true");
    ghost.inert = true;
    ghost.removeAttribute("id");
    for (const node of ghost.querySelectorAll("[id]"))
        node.removeAttribute("id");
    let timer = 0;
    const done = () => {
        clearTimeout(timer);
        ghost.remove();
        motionGhosts.delete(ghost);
    };
    ghost.addEventListener("animationend", event => {
        if (event.target === ghost)
            done();
    });
    timer = setTimeout(done, MOTION_EXIT_FALLBACK);
    motionGhosts.add(ghost);
    document.body.append(ghost);
};

const isPortal = node => node instanceof HTMLElement && (node.classList.contains("ReactModalPortal") || node.classList.contains("c-sk-modal_portal"));

const motionWatch = portal => motionObserver.observe(portal, {
    childList: true
});

// A portal arriving brings its overlays; one leaving with its overlays
// still inside takes them along (else they left one by one before it).
const motionRecord = record => {
    const atBody = record.target === document.body;
    for (const node of record.addedNodes) {
        if (!atBody) {
            motionEnter(node);
        } else if (isPortal(node)) {
            motionWatch(node);
            for (const overlay of node.children)
                motionEnter(overlay);
        }
    }
    for (const node of record.removedNodes) {
        if (!atBody)
            motionGhost(node);
        else if (isPortal(node))
            for (const overlay of node.children)
                motionGhost(overlay);
    }
};

const motionObserver = new MutationObserver(records => records.forEach(motionRecord));
motionObserver.observe(document.body, {
    childList: true
});
for (const portal of document.body.children) {
    if (isPortal(portal))
        motionWatch(portal);
}

cleanups.push(() => {
    motionObserver.disconnect();
    for (const ghost of motionGhosts)
        ghost.remove();
    motionGhosts.clear();
});
