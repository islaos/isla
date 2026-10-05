/* Keeps up with WhatsApp's renders: the sync pass, its scheduling and the observer. */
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
