// The box pane's rows from the store's boxes: Inbox and its categories, the system boxes in Gmail's order, then the user labels.
.pragma library
.import "../kit/glyphs.js" as G
.import "../../store/texts.js" as Texts

const CATEGORIES = [
    ["primary", () => qsTrId("mail.boxItems.primary"), G.primary],
    ["promotions", () => qsTrId("mail.boxItems.promotions"), G.promotions],
    ["social", () => qsTrId("mail.boxItems.social"), G.social],
    ["updates", () => qsTrId("mail.boxItems.updates"), G.updates],
    ["forums", () => qsTrId("mail.boxItems.forums"), G.forums],
];
const ROLES = [
    ["starred", G.starOutline],
    ["important", G.important],
    ["sent", G.sendOutline],
    ["drafts", G.drafts],
    ["spam", G.spam],
    ["trash", G.trash],
    ["all", G.allMail],
];

function named(box) {
    return Texts.title(box);
}

// The count a row shows: unread for Inbox, categories, Spam and labels; the total of Drafts; none for the rest.
function count(box) {
    if (box.role === "drafts") return box.total || 0;
    return ["inbox", "spam", "label"].includes(box.role) ? box.unread || 0 : 0; // i18n: not text
}

function labelsHead() {
    return { kind: "labels", box: "", category: "", name: qsTrId("mail.boxItems.labels"), glyph: "", count: 0 }; // i18n: not text
}

// [{ kind: "box" | "category" | "labels", box, category, name, glyph, count }]
function rows(boxes, categories) {
    const list = boxes || [];
    const out = [];
    const inbox = list.find((b) => b.role === "inbox");
    if (inbox) {
        out.push({
            kind: "box",
            box: inbox.id,
            category: "",
            name: Texts.title(inbox),
            glyph: G.inbox,
            count: count(inbox),
        });
        for (const c of CATEGORIES)
            out.push({
                kind: "category",
                box: inbox.id,
                category: c[0],
                name: c[1](),
                glyph: c[2],
                count: (categories || {})[c[0]] || 0,
            });
    }
    for (const r of ROLES) {
        const b = list.find((x) => x.role === r[0]);
        if (b) out.push({ kind: "box", box: b.id, category: "", name: named(b), glyph: r[1], count: count(b) });
    }
    const labels = list.filter((b) => b.role === "label").sort((a, b) => a.name.localeCompare(b.name));
    if (labels.length) out.push(labelsHead());
    for (const b of labels)
        out.push({ kind: "label", box: b.id, category: "", name: b.name, glyph: G.label, count: count(b) });
    return out;
}
