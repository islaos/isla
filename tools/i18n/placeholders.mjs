// What a translation must keep from its source: %1, %2 ... and %n.
function placeholders(text) {
    return [...new Set([...text.matchAll(/%L?(\d{1,2}|n)/g)].map(match => match[1]))].sort();
}

const same = (a, b) => a.join() === b.join();

const form = /<numerusform\b[^>]*?(?:\/>|>([\s\S]*?)<\/numerusform>)/g;

// The translated texts of a <translation> body: one, or one per plural form.
function texts(translation, plural) {
    return plural ? Array.from(translation.matchAll(form), match => match[1] ?? "") : [translation];
}

// What `pattern` captures in `block`; empty for a missing or self-closed element.
function inner(block, pattern) {
    const found = block.match(pattern);
    return (found && found[1]) || "";
}

// One <message> block: its source and its translated texts.
function read(block) {
    const source = inner(block, /<source>([\s\S]*?)<\/source>/);
    const translation = inner(block, /<translation\b[^>]*?(?:\/>|>([\s\S]*?)<\/translation>)/);
    const plural = /<message[^>]*numerus="yes"/.test(block);
    return { source, plural, forms: texts(translation, plural) };
}

// A plural form may spell the number out ("One monitor"), so %n is optional there.
function differs(text, source, plural) {
    const kept = from => placeholders(from).filter(name => !(plural && name === "n"));
    return text === "" || !same(kept(text), kept(source));
}

// The complaints about one message; an untranslated one falls back to English.
function complaints({ source, plural, forms }, needsPlurals) {
    if (forms.every(text => text === ""))
        return plural && needsPlurals ? [`"${source}": plural forms are missing`] : [];
    const wrong = forms.filter(text => differs(text, source, plural));
    return wrong.map(text => `"${source}": placeholders differ in "${text}"`);
}

// Every complaint about a .ts catalog. English holds only plurals, so all of them must be written.
export function catalogProblems(xml, { needsPlurals = false } = {}) {
    return [...xml.matchAll(/<message\b[\s\S]*?<\/message>/g)]
        .flatMap(match => complaints(read(match[0]), needsPlurals));
}
