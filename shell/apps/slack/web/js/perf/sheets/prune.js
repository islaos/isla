// True for a complex selector that makes insertions, hovers or class
// changes restyle whole subtrees (see the header).
const costly = complex => {
    const compounds = compoundsOf(complex);
    if (!compounds.length)
        return false;
    const subject = compoundKey(compounds[compounds.length - 1].text);
    const siblings = compounds.some(part => part.comb === "+" || part.comb === "~");
    if (subject !== "narrow" && (siblings || STRUCTURAL.test(complex)))
        return true;
    if (subject === "none" && compounds.slice(0, -1).some(part => DYNAMIC.test(part.text)))
        return true;
    // A sibling step onto a broad compound, whatever comes after it.
    return compounds.some(part => (part.comb === "+" || part.comb === "~") && compoundKey(part.text) !== "narrow");
};

// The rule's selector rewritten cheap (ql-border-1 for the substring) and
// without its costly selectors: "" when none is left, null when it
// needs no change.
const cheapSelector = rule => {
    const text = rule.selectorText;
    if (CLASS_HAS.test(text))
        return "";
    const rewritten = text.replace(QL_BORDER, ".ql-border-1");
    if (!MAYBE_COSTLY.test(rewritten))
        return rewritten === text ? null : rewritten;
    const complexes = splitTop(rewritten, ",", false);
    const kept = complexes.filter(complex => !costly(complex));
    if (kept.length === complexes.length && rewritten === text)
        return null;
    return kept.join(",");
};

const pruneRules = owner => {
    let rules;
    try {
        rules = owner.cssRules;
    } catch (_) {
        return;
    }
    for (let i = rules.length - 1; i >= 0; i--) {
        const rule = rules[i];
        if (rule.cssRules && !rule.selectorText) {
            pruneRules(rule);
            continue;
        }
        if (!rule.selectorText)
            continue;
        const cheap = cheapSelector(rule);
        if (cheap === "")
            owner.deleteRule(i);
        else if (cheap !== null)
            rule.selectorText = cheap;
    }
};

const pruneLink = link => {
    const sheet = link.sheet;
    if (!sheet || sheet.disabled)
        return;
    if (sheetsSeen.has(link.href) && !link.dataset.islaFirst) {
        sheet.disabled = true;
        return;
    }
    sheetsSeen.add(link.href);
    link.dataset.islaFirst = "";
    pruneRules(sheet);
};

const pruneSheets = () => {
    for (const link of document.querySelectorAll('link[rel~="stylesheet"]'))
        pruneLink(link);
};

pruneSheets();
// Load does not bubble; captured, it reaches the document for each link.
listen(document, "load", event => {
    if (event.target instanceof HTMLLinkElement && event.target.relList.contains("stylesheet"))
        pruneLink(event.target);
}, true);
