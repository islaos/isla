// The VPN country picker's ranking: "Fastest server" first, then names starting with the query, a word starting with it, then containing it.
.pragma library
function rank(text, countries) {
    const q = text.trim().toLowerCase();
    const all = [
        {
            id: "",
            name: "Fastest server"
        }
    ].concat(countries);
    if (q === "")
        return all;
    const score = c => {
        const n = c.name.toLowerCase();
        return n.startsWith(q) ? 0 : n.split(" ").some(w => w.startsWith(q)) ? 1 : n.includes(q) ? 2 : 3;
    };
    return all.map(c => ({
                c: c,
                s: score(c)
            })).filter(x => x.s < 3).sort((a, b) => a.s - b.s).map(x => x.c);
}
