/* Menu anchors: places Slack's menus and select lists 6px off the control that opened them and marks that control open. */

/*
 * Slack overlaps its popovers with their trigger (its square menus sat on
 * top of it); Isla's menus open 6px beside it (SPEC: the kebab menu 6px
 * under the kebab, right edges flush; a select list 6px under its pill,
 * left edges flush). The trigger is the select button Slack marks
 * aria-expanded, else the last [aria-haspopup] control pressed or
 * activated from the keyboard (Slack's icon buttons carry no
 * aria-expanded). While its menu is open the trigger gets data-isla-open,
 * for the pressed fill. Context menus (right-click) have no trigger and
 * stay where Slack put them, at the pointer.
 */

const ANCHOR_GAP = 6;
const ANCHOR_FRESH = 1500;
let anchorPressed = null;
let anchorAt = 0;

// The hover toolbar's reaction button opens the emoji picker with no
// aria-haspopup; it counts as a trigger, anchored to the whole toolbar.
const ANCHOR_TRIGGERS = '[aria-haspopup], .c-message_actions__group [data-qa="add_reaction"]';

const anchorNote = event => {
    if (event.type === "keydown" && event.key !== "Enter" && event.key !== " ")
        return;
    if (event.type === "pointerdown" && event.button !== 0)
        return;
    const trigger = event.target instanceof Element && event.target.closest(ANCHOR_TRIGGERS);
    if (trigger) {
        anchorPressed = trigger;
        anchorAt = performance.now();
    }
};
listen(document, "pointerdown", anchorNote, true);
listen(document, "keydown", anchorNote, true);

const anchorTrigger = overlay => {
    if (overlay.querySelector(".c-select_options_list"))
        return document.querySelector('[aria-haspopup="listbox"][aria-expanded="true"]');
    const fresh = anchorPressed && anchorPressed.isConnected && performance.now() - anchorAt < ANCHOR_FRESH;
    const trigger = fresh ? anchorPressed : null;
    anchorPressed = null;
    return trigger;
};

// The box a menu is placed against: the trigger, or for the reaction
// button the toolbar it sits in.
const anchorRect = trigger => (trigger.matches('[data-qa="add_reaction"]') && trigger.closest(".c-message_actions__group") || trigger).getBoundingClientRect();

// The shift that puts `box` ANCHOR_GAP off `t` on the side Slack chose
// (the other side when it would not fit there), flush with the nearer
// edge, kept inside the page.
const anchorShift = (t, box) => {
    let below = box.top + box.height / 2 > t.top + t.height / 2;
    if (below && t.bottom + ANCHOR_GAP + box.height > innerHeight - 8)
        below = false;
    else if (!below && t.top - ANCHOR_GAP - box.height < 8)
        below = true;
    let dy = below ? t.bottom + ANCHOR_GAP - box.top : t.top - ANCHOR_GAP - box.bottom;
    const right = Math.abs(box.right - t.right) < Math.abs(box.left - t.left);
    let dx = right ? t.right - box.right : t.left - box.left;
    dx = Math.max(8 - box.left, Math.min(dx, innerWidth - 8 - box.right));
    dy = Math.max(8 - box.top, Math.min(dy, innerHeight - 8 - box.bottom));
    return [Math.round(dx), Math.round(dy)];
};

// Places a menu overlay off its trigger and marks the trigger open until
// the overlay leaves. Returns the trigger, or null.
const anchorPlace = overlay => {
    const content = overlay.querySelector(".c-popover__content");
    const trigger = content && anchorTrigger(overlay);
    if (!trigger)
        return null;
    const t = anchorRect(trigger);
    // A select list is at least as wide as its pill (SPEC: max(236, trigger)).
    if (overlay.querySelector(".c-select_options_list"))
        content.style.minWidth = `${Math.round(t.width)}px`;
    const box = content.getBoundingClientRect();
    const near = box.left < t.right + 40 && box.right > t.left - 40;
    // Margins, not translate: a transformed popover would become the
    // containing block of Slack's fixed submenus and push them off the page.
    if (near) {
        const [dx, dy] = anchorShift(t, box);
        content.style.marginLeft = `${dx}px`;
        content.style.marginTop = `${dy}px`;
    }
    trigger.dataset.islaOpen = "";
    return trigger;
};

// Slack lays a submenu 8px over its menu; Isla's overlaps it by 2 (SPEC),
// on whichever side Slack opened it. Measured again whenever the overlay's
// tree changes (a submenu mounts, or another one replaces it).
const SUBMENU_OVERLAP = 2;

const anchorSubmenu = container => {
    const menu = container.parentElement && container.parentElement.closest(".c-menu");
    if (!menu)
        return;
    container.style.marginLeft = "";
    const m = menu.getBoundingClientRect();
    const s = container.getBoundingClientRect();
    if (!s.width)
        return;
    const dx = s.left < m.left ? m.left + SUBMENU_OVERLAP - s.right : m.right - SUBMENU_OVERLAP - s.left;
    container.style.marginLeft = `${Math.round(dx)}px`;
};

const anchorSubmenus = overlay => {
    const watcher = new MutationObserver(() => overlay.querySelectorAll(".c-submenu__container").forEach(anchorSubmenu));
    watcher.observe(overlay, {
        childList: true,
        subtree: true
    });
    return watcher;
};

// Undoes anchorPlace and anchorSubmenus for an overlay that left.
const anchorRelease = ([trigger, watcher]) => {
    watcher.disconnect();
    if (trigger)
        delete trigger.dataset.islaOpen;
};
