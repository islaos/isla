/* Keeps up with WhatsApp's renders (the sync pass, its scheduling and the observer) and with the island's mode. */
let scheduled = false;
let recentsTimer = 0;

function sync() {
    trackChat();
    const header = chatHeader();
    root.classList.toggle("isla-has-chat", !!header);
    if (header) {
        let toggle = document.getElementById("isla-drawer-toggle");
        if (!toggle || toggle.parentElement !== header) {
            toggle?.remove();
            toggle = toggleButton();
            header.prepend(toggle);
        }
        const folded = root.classList.contains("isla-folded");
        const label = folded ? "Show chat list (Ctrl+B)" : "Hide chat list (Ctrl+B)";
        if (toggle.title !== label) {
            toggle.title = label;
            toggle.setAttribute("aria-label", label);
        }
        const badge = toggle.querySelector(".isla-badge");
        const total = unreadTotal();
        const text = folded && total > 0 ? String(total) : "";
        if (badge.textContent !== text) {
            badge.textContent = text;
            badge.hidden = !text;
        }
        let bar = document.getElementById("isla-recents");
        const actions = header.lastElementChild;
        if (!bar || bar.parentElement !== header) {
            bar?.remove();
            bar = recentsBar();
            renderRecents(bar);
            if (actions && actions !== toggle)
                actions.before(bar);
            else
                header.append(bar);
        }
    }
    if (root.classList.contains("isla-palette")) {
        if (!searchInput())
            closePalette(false);
        else
            paintActive();
    }
    addMenuItems();
}

const schedule = () => {
    if (!scheduled) {
        scheduled = true;
        requestAnimationFrame(() => {
            scheduled = false;
            sync();
        });
    }
    clearTimeout(recentsTimer);
    recentsTimer = setTimeout(refreshRecents, 300);
};

const observer = new MutationObserver(schedule);
observer.observe(document, {
    childList: true,
    subtree: true,
    characterData: true,
    attributes: true,
    attributeFilter: ["aria-selected", "aria-expanded", "src"]
});
cleanups.push(() => observer.disconnect(), () => clearTimeout(recentsTimer));

// The island's mode for WhatsApp's older styles (scrollbars, voice note
// tracks, placeholder avatars, plain selects): they read a `dark` class
// WhatsApp puts on <body> from its own theme, which the page keeps (its
// WDS colors are remapped in css/palette.css). The class follows the
// palette's --isla-scheme now, whenever the restyle rewrites the palette's
// <style>, and whenever WhatsApp sets it back. A mutation callback runs
// before the next paint, so the switch never shows a frame of the old
// mode, and only the class moves: nothing reloads.
function applyScheme() {
    const body = document.body;
    if (!body)
        return;
    const dark = getComputedStyle(root).getPropertyValue("--isla-scheme").trim() !== "light";
    if (body.classList.contains("dark") !== dark)
        body.classList.toggle("dark", dark);
}

// <html>'s children (a new palette <style>, a new <body>), the palette's
// text and <body>'s classes.
const schemeObserver = new MutationObserver(() => {
    applyScheme();
    watchScheme();
});

function watchScheme() {
    schemeObserver.disconnect();
    schemeObserver.observe(root, {
        childList: true
    });
    const colors = document.getElementById("isla-colors");
    if (colors)
        schemeObserver.observe(colors, {
            childList: true,
            characterData: true,
            subtree: true
        });
    if (document.body)
        schemeObserver.observe(document.body, {
            attributes: true,
            attributeFilter: ["class"]
        });
}

applyScheme();
watchScheme();
cleanups.push(() => schemeObserver.disconnect());
