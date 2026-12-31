// The VPN country picker's ranking: "Fastest server" first, then names starting with the query, a word starting with it, then containing it.
.pragma library
.import "../../../services/guide/features.js" as Registry
function rank(text, countries) {
    const q = Registry.fold(text.trim());
    const fastest = qsTrId("glances.countryRank.fastestServer");
    const all = [
        {
            id: "",
            name: fastest,
        },
    ].concat(countries);
    if (q === "") return all;
    const match = (name) => {
        const n = Registry.fold(name);
        return n.startsWith(q) ? 0 : n.split(" ").some((w) => w.startsWith(q)) ? 1 : n.includes(q) ? 2 : 3;
    };
    // The one translated title answers its English name too.
    const score = (c) => (c.id === "" ? Math.min(match(c.name), match("Fastest server")) : match(c.name)); // i18n: not text
    return all
        .map((c) => ({
            c: c,
            s: score(c),
        }))
        .filter((x) => x.s < 3)
        .sort((a, b) => a.s - b.s)
        .map((x) => x.c);
}
