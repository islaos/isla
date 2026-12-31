// Orders search hits into Find's groups and builds the list rows with their headers.
.pragma library

// Name hits by score (best first, then folders, then files), then content hits.
function order(hits) {
    const names = hits.filter((h) => h.lineNo === undefined);
    const inside = hits.filter((h) => h.lineNo !== undefined);
    names.sort((a, b) => b.score - a.score);
    const best = names.length ? [names[0]] : [];
    const rest = names.slice(1);
    return best.concat(
        rest.filter((h) => h.dir),
        rest.filter((h) => !h.dir),
        inside
    );
}

function groupOf(hit, i) {
    if (i === 0 && hit.lineNo === undefined) return qsTrId("files.searchRows.bestMatch");
    if (hit.lineNo !== undefined) return qsTrId("files.searchRows.insideFiles");
    return hit.dir ? qsTrId("files.searchRows.folders") : qsTrId("files.searchRows.files");
}

// Rows for the list: an optional leading header, then each hit (with its
// index in `ordered` as n), preceded by group headers when grouped.
function build(ordered, header, grouped) {
    const list = [];
    if (header !== "")
        list.push({
            header: header,
        });
    let group = "";
    ordered.forEach((hit, i) => {
        if (grouped) {
            const g = groupOf(hit, i);
            if (g !== group) {
                list.push({
                    header: g,
                });
                group = g;
            }
        }
        list.push({
            hit: hit,
            n: i,
        });
    });
    return list;
}
