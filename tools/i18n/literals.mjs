// The string literals of a QML or JS source, comments and regex literals skipped.
const token = /\/\/[^\n]*|\/\*[\s\S]*?\*\/|"(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*'|`(?:\\.|[^`\\])*`|(?<=[(,=:?]\s*)\/(?![/*])(?:\\.|[^/\\\n])+\//g;

export function literals(source) {
    const found = [];
    for (const match of source.matchAll(token)) {
        const text = match[0];
        if (!"\"'`".includes(text[0]))
            continue;
        const before = source.slice(0, match.index);
        const start = before.lastIndexOf("\n") + 1;
        found.push({
            value: text.slice(1, -1),
            index: match.index,
            end: match.index + text.length,
            line: before.split("\n").length,
            lead: before.slice(start)
        });
    }
    return found;
}
