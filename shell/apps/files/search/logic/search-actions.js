// Find's actions on a hit: open it, reveal it or go to a typed path.
.import "../search-text.js" as SearchText

function activate(desk, hit, reveal) {
    if (!hit)
        return;
    if (reveal)
        desk.showInFolder(hit.path);
    else if (hit.dir)
        desk.navigate(hit.path);
    else
        desk.openPaths([hit.path]);
}

// Enter: a typed path goes there, otherwise the selected hit opens.
function accept(finder, files, reveal) {
    if (finder.pathMode && !finder.inList) {
        const path = SearchText.expand(finder.fieldText, files.home);
        const current = finder.current;
        if (current && current.dir && current.path.startsWith(path))
            finder.desk.navigate(current.path);
        else
            finder.desk.navigate(path);
        return;
    }
    activate(finder.desk, finder.current, reveal);
}
