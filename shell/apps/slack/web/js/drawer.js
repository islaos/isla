/*
 * The sidebar drawer: folding it away and the island's top bar buttons.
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
