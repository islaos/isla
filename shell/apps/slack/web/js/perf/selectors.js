/* The island's stylesheet made cheap to match: rules ending in an :is() list of classes split into one selector per class. */

/*
 * The engine files each rule under the class, id or tag of its last
 * compound and tries it only on elements that carry it; a rule ending in
 * :is(.a, .b) has none of those, so it is tried on every element of every
 * restyle. The css/ partials write such lists for brevity; here, in the
 * page, each one whose items are all single classes is split
 * (`X :is(.a, .b):hover` becomes `X .a:hover, X .b:hover`): the same
 * elements, the same specificity (one class either way), filed under
 * each class. That takes about a quarter off each restyle. The text of
 * <style id="isla-css"> stays as written (only its CSSOM changes), so a
 * restyle that replaces it is split again.
 */

const SINGLE_CLASS = /^\.[\w-]+$/;

// splitTop() comes from sheets.js.

// One complex selector, split when its last compound opens with a list
// of single classes: [selector] otherwise.
const splitIs = complex => {
    const tokens = splitTop(complex.trim(), " >+~", true);
    const last = tokens[tokens.length - 1];
    if (!last.startsWith(":is("))
        return [complex];
    let depth = 0;
    let end = 3;
    for (; end < last.length; end++) {
        if (last[end] === "(")
            depth++;
        else if (last[end] === ")" && --depth === 0)
            break;
    }
    const items = splitTop(last.slice(4, end), ",", false).map(item => item.trim());
    if (!items.every(item => SINGLE_CLASS.test(item)))
        return [complex];
    const before = tokens.slice(0, -1).join("");
    const after = last.slice(end + 1);
    return items.map(item => before + item + after);
};

const splitRules = rules => {
    for (const rule of rules) {
        if (rule.cssRules && !rule.selectorText) {
            splitRules(rule.cssRules);
            continue;
        }
        if (!rule.selectorText?.includes(":is("))
            continue;
        const complexes = splitTop(rule.selectorText, ",", false);
        const split = complexes.flatMap(splitIs);
        if (split.length !== complexes.length)
            rule.selectorText = split.join(", ");
    }
};

const islaSheet = () => document.getElementById("isla-css");
let splitNode = null;

const splitIslaSheet = () => {
    const node = islaSheet();
    if (node?.sheet)
        splitRules(node.sheet.cssRules);
    if (node !== splitNode) {
        splitObserver.disconnect();
        if (node)
            splitObserver.observe(node, {
                childList: true,
                characterData: true,
                subtree: true
            });
        splitNode = node;
    }
};

// A restyle replaces the element's text, which rebuilds its sheet.
const splitObserver = new MutationObserver(splitIslaSheet);
splitIslaSheet();
cleanups.push(() => splitObserver.disconnect());
