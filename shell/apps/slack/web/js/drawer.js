/*
 * The sidebar drawer: folding it away, the island's top bar buttons and their tooltip.
 */
const setFolded = folded => {
    root.classList.toggle("isla-folded", folded);
    state.folded = folded;
    console.info(`isla:folded:${folded ? 1 : 0}`);
    if (folded && sidebar()?.contains(document.activeElement))
        focusComposer();
    schedule();
};

let slideTimer = 0;
const toggleFolded = () => {
    root.classList.add("isla-sliding");
    clearTimeout(slideTimer);
    slideTimer = setTimeout(() => root.classList.remove("isla-sliding"), 300);
    setFolded(!root.classList.contains("isla-folded"));
};
cleanups.push(() => clearTimeout(slideTimer));

const button = (id, html, onClick) => {
    const el = document.createElement("button");
    el.id = id;
    el.type = "button";
    el.className = "isla-button";
    el.innerHTML = html;
    el.addEventListener("click", event => {
        event.preventDefault();
        event.stopPropagation();
        onClick(event);
    });
    return el;
};

// The island's tooltip for its own top bar buttons (the recents): drawn
// like Slack's restyled one (recents.css), 400ms after the pointer or the
// keyboard focus arrives, centered 6px under the button and kept inside
// the page; gone on leave, blur and click.
let tipTimer = 0;
const tipFor = event => event.target instanceof Element ? event.target.closest(".isla-recent") : null;

const hideTip = () => {
    clearTimeout(tipTimer);
    document.getElementById("isla-tip")?.classList.remove("isla-shown");
};

const showTip = target => {
    let tip = document.getElementById("isla-tip");
    if (!tip) {
        tip = document.createElement("div");
        tip.id = "isla-tip";
        tip.setAttribute("role", "tooltip");
        document.body.append(tip);
    }
    tip.textContent = target.getAttribute("aria-label") || "";
    const box = target.getBoundingClientRect();
    const half = tip.offsetWidth / 2;
    const center = Math.min(window.innerWidth - half - 8, Math.max(half + 8, box.left + box.width / 2));
    tip.style.left = `${Math.round(center)}px`;
    tip.style.top = `${Math.round(box.bottom + 6)}px`;
    tip.classList.add("isla-shown");
};

const tipLater = target => {
    hideTip();
    tipTimer = setTimeout(() => showTip(target), 400);
};

listen(document, "pointerover", event => {
    const target = tipFor(event);
    if (target && !target.contains(event.relatedTarget))
        tipLater(target);
});
listen(document, "pointerout", event => {
    const target = tipFor(event);
    if (target && !target.contains(event.relatedTarget))
        hideTip();
});
listen(document, "focusin", event => {
    const target = tipFor(event);
    if (target?.matches(":focus-visible"))
        tipLater(target);
});
listen(document, "focusout", hideTip);
listen(document, "click", hideTip, true);
cleanups.push(hideTip, () => document.getElementById("isla-tip")?.remove());
