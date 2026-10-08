/* Slack's own stylesheets made cheap to match: its duplicate client sheet off, its selectors that restyle whole subtrees dropped. */

/*
 * A hover in the message list restyles the message (Slack swaps its
 * --hovered classes and mounts the toolbar), and every tooltip, menu or
 * toast Slack mounts is a node inserted under <body>. What that costs
 * depends on the page's selectors, not on what changed:
 *   - client-boot-styles is linked twice (42k rules each). The second
 *     link of an href is disabled: same rules, same place in the cascade
 *     as the first.
 *   - :has() whose argument reads the class attribute by substring
 *     ([class*="focusedOption"]): any class change anywhere may flip
 *     them, so the engine restyles the subtree of every element they
 *     could anchor. They only style keyboard focus in Activity and a
 *     reorderable list's More actions; they are deleted.
 *   - The engine invalidates by what changed, using the subject (last
 *     compound) of the rules that change could affect: a structural
 *     pseudo (:nth-child, :last-of-type), a sibling combinator (+, ~) or
 *     a :hover/:focus/[class*=] ancestor whose subject is a common tag
 *     or nothing at all (`* + *`, `:nth-child(3)`, `:hover > *`) makes
 *     every insertion, hover or class change restyle whole subtrees:
 *     about 30 ms over 1800 elements per tooltip, menu or hover.
 *     Those selectors (costly() below; about 80 in Slack's sheets,
 *     styling canvases, lists, huddles and onboarding, not the client)
 *     are dropped from their rule, the rule deleted when none is left.
 *     A pseudo in an ancestor of a classed subject
 *     (`.row:nth-child(2) .cell`) and a rarer tag under a :hover
 *     (`.button:hover svg`, `blockquote + blockquote`) measured cheap
 *     and stay.
 *   - The composer's quote rules read the class attribute by substring
 *     next to a sibling combinator (`blockquote[class*="ql-border-"] +
 *     ol`), so every class change on any element walks its siblings:
 *     about 9000 checks per toolbar sweep. Slack's composer only ever
 *     writes ql-border-1 (a code block or list inside a quote), so the
 *     substring becomes that class.
 * Sheets Slack links later are checked as they load. Nothing is undone on
 * dispose: it is dead weight whichever run of the script is live.
 */

// A :has() argument that tests [class*=], [class^=], [class~=]...
const CLASS_HAS = /:has\((?:[^()]|\([^()]*\))*\[class\s*[*^$|~]?=/;
// Rules that may hold a costly selector; the rest are not parsed.
const MAYBE_COSTLY = /[+~]|:nth-|-of-type|:hover|:focus|:active|\[class/;
const QL_BORDER = /\[class\*="ql-border-"\]/g;
const STRUCTURAL = /:(?:nth-|first-of-type|last-of-type|only-of-type)/;
const DYNAMIC = /:(?:hover|focus|focus-within|focus-visible|active)\b|\[class\s*[*^$|~]?=/;
// Tags a few hundred elements of the client carry each.
const COMMON_TAGS = /^(?:a|button|div|img|path|span|svg)$/;
const sheetsSeen = new Set();

// `text` cut at `seps` outside parentheses and brackets; with `keep`, the
// separators stay in the list.
const splitTop = (text, seps, keep) => {
    const parts = [];
    let depth = 0;
    let part = "";
    for (const ch of text) {
        if (ch === "(" || ch === "[")
            depth++;
        else if (ch === ")" || ch === "]")
            depth--;
        if (depth === 0 && seps.includes(ch)) {
            parts.push(part);
            if (keep)
                parts.push(ch);
            part = "";
        } else {
            part += ch;
        }
    }
    parts.push(part);
    return parts;
};

// The compounds of a complex selector, each with the combinator before it.
const compoundsOf = complex => {
    const compounds = [];
    let comb = null;
    for (const token of splitTop(complex.trim(), " >+~", true)) {
        if (token.length === 1 && " >+~".includes(token))
            comb = comb && token === " " ? comb : token;
        else if (token.trim()) {
            compounds.push({ text: token.trim(), comb });
            comb = null;
        }
    }
    return compounds;
};

// What the engine can file a compound under: "narrow" (a class, id,
// attribute or rare tag), "common" (a common tag only) or "none". Pseudo
// arguments other than :is() and :where(), and class substrings, add
// nothing.
const compoundKey = compound => {
    let keys = "";
    for (let i = 0; i < compound.length; i++) {
        if (compound[i] !== ":") {
            keys += compound[i];
            continue;
        }
        let j = compound[i + 1] === ":" ? i + 2 : i + 1;
        while (j < compound.length && /[\w-]/.test(compound[j]))
            j++;
        const name = compound.slice(i, j);
        if (compound[j] === "(") {
            let depth = 0;
            let k = j;
            for (; k < compound.length; k++) {
                if (compound[k] === "(")
                    depth++;
                else if (compound[k] === ")" && --depth === 0)
                    break;
            }
            if (name === ":is" || name === ":where")
                keys += ` ${compound.slice(j + 1, k)} `;
            j = k + 1;
        }
        i = j - 1;
    }
    keys = keys.replace(/\[class\s*[*^$|~]?=[^\]]*\]/g, "").replace(/\*/g, "").trim();
    if (/[.#[]/.test(keys))
        return "narrow";
    const tag = keys.match(/^[a-z][\w-]*/i);
    if (!tag)
        return "none";
    return COMMON_TAGS.test(tag[0].toLowerCase()) ? "common" : "narrow";
};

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
