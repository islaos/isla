// A name something untrusted chose (a Bluetooth device, an app's PipeWire stream or process) made safe to show: no format, private use, unassigned, control or invisible characters, at most two combining marks on a letter, cut short, and isolated inside a sentence.
.pragma library
.import "name-table.js" as Table
.import "../i18n/fill.js" as Sentence

// A device or an app names itself, so its name is untrusted. Bidi overrides and
// isolates, zero width characters, tags (all Cf), private use (Co, which
// renders as a glyph of the island's own icon font), unassigned code
// points (Cn), controls, the default ignorable ones (Hangul fillers,
// variation selectors) and the Braille blank go, and a name left empty
// reads `unnamed`, the caller's word for one (Bluetooth's names.js says
// "A Bluetooth device"); runs of spaces fold into one; a letter
// keeps at most two combining marks (no towers over the card's other
// lines); the name is cut at 48 code points. Inside a sentence, isolate()
// wraps it in FSI and PDI so it cannot reorder the words around it.
const MAX = 48;
const MARKS = 2;

function parse(text) {
    return text.split(",").map(r => {
        const [a, b] = r.split("-");
        return [parseInt(a, 16), parseInt(b ?? a, 16)];
    });
}

const SPACE = parse(Table.space);
const DROP = parse(Table.drop);
const MARK = parse(Table.mark);

function within(ranges, cp) {
    let lo = 0;
    let hi = ranges.length - 1;
    while (lo <= hi) {
        const mid = (lo + hi) >> 1;
        if (cp < ranges[mid][0])
            hi = mid - 1;
        else if (cp > ranges[mid][1])
            lo = mid + 1;
        else
            return true;
    }
    return false;
}

function codePoints(text) {
    const out = [];
    for (let i = 0; i < text.length; i++) {
        const cp = text.codePointAt(i);
        out.push(cp);
        if (cp > 0xFFFF)
            i++;
    }
    return out;
}

// The name to show, never empty.
function safe(raw, unnamed) {
    let out = "";
    let count = 0;
    let marks = -1;
    let space = false;
    for (const cp of codePoints(String(raw ?? ""))) {
        if (within(SPACE, cp)) {
            space = count > 0;
            marks = -1;
            continue;
        }
        if (within(DROP, cp))
            continue;
        const mark = within(MARK, cp);
        if (mark && (marks < 0 || marks >= MARKS))
            continue;
        if (space && !mark) {
            out += " ";
            count++;
            space = false;
        }
        out += String.fromCodePoint(cp);
        marks = mark ? marks + 1 : 0;
        if (++count >= MAX)
            break;
    }
    return count > 0 ? out : unnamed;
}

// The safe name for a sentence ("Pair with {name}?").
function isolate(raw, unnamed) {
    return "\u2068" + safe(raw, unnamed) + "\u2069";
}

// "A", "A and B", or "A, B and 3 more": at most two names, isolated.
function list(raws, unnamed) {
    const names = raws.slice(0, 2).map(r => isolate(r, unnamed));
    const rest = raws.length - names.length;
    if (rest > 0)
        return qsTr("%1 and %n more", "", rest).arg(names.join(", "));
    return names.length < 2 ? names.join("") : Sentence.fill(qsTr("%1 and %2"), names);
}
