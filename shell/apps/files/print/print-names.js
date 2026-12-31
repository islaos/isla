// Readable names for IPP keywords and states, page-range checks and job ends, for the print sheet.
.pragma library

const paperNames = {
    iso_a4_210x297mm: "A4",
    iso_a3_297x420mm: "A3",
    iso_a5_148x210mm: "A5",
    iso_a6_105x148mm: "A6",
    iso_b5_176x250mm: "B5",
    jis_b5_182x257mm: "JIS B5", // i18n: not text
    "na_letter_8.5x11in": QT_TRID_NOOP("files.printNames.letter"),
    "na_legal_8.5x14in": QT_TRID_NOOP("files.printNames.legal"),
    "na_executive_7.25x10.5in": QT_TRID_NOOP("files.printNames.executive"),
    "na_index-4x6_4x6in": QT_TRID_NOOP("files.printNames.photo4x6In"),
    na_5x7_5x7in: QT_TRID_NOOP("files.printNames.photo5x7In"),
    "na_govt-letter_8x10in": QT_TRID_NOOP("files.printNames.photo8x10In"),
    "om_small-photo_100x150mm": QT_TRID_NOOP("files.printNames.photo10x15Cm"),
    iso_c5_162x229mm: QT_TRID_NOOP("files.printNames.envelopeC5"),
    iso_dl_110x220mm: QT_TRID_NOOP("files.printNames.envelopeDl"),
    "na_number-10_4.125x9.5in": QT_TRID_NOOP("files.printNames.envelope10"),
    "oe_photo-l_3.5x5in": QT_TRID_NOOP("files.printNames.photoL"),
};

// "1-3, 5": page numbers from 1, each range ascending.
function validRanges(text) {
    const parts = text.split(",").map((p) => p.trim());
    if (parts.length === 0 || parts.some((p) => p === "")) return false;
    for (const part of parts) {
        const m = /^(\d+)(?:\s*-\s*(\d+))?$/.exec(part);
        if (!m) return false;
        const from = parseInt(m[1]);
        const to = m[2] === undefined ? from : parseInt(m[2]);
        if (from < 1 || to < from) return false;
    }
    return true;
}

// CUPS' description, else the queue name with its underscores as
// spaces ("HP_DeskJet_2900" reads "HP DeskJet 2900").
function printerName(printer) {
    return printer.info && printer.info !== printer.name ? printer.info : printer.name.replace(/_/g, " ");
}

function paperName(keyword) {
    if (paperNames[keyword]) return qsTrId(paperNames[keyword]);
    // "iso_b4_250x353mm" reads as "250 x 353 mm".
    const m = /_([\d.]+)x([\d.]+)(mm|in)$/.exec(keyword);
    return m ? m[1] + " x " + m[2] + " " + m[3] : keyword;
}

function colorName(keyword) {
    return (
        {
            color: qsTrId("files.printNames.color"),
            monochrome: qsTrId("files.printNames.blackAndWhite"),
            auto: qsTrId("files.printNames.automatic"),
            "bi-level": qsTrId("files.printNames.blackAndWhiteBiLevel"),
            "process-monochrome": qsTrId("files.printNames.grayscale"),
        }[keyword] || keyword
    );
}

function sidesName(keyword) {
    return (
        {
            "one-sided": qsTrId("files.printNames.oneSided"),
            "two-sided-long-edge": qsTrId("files.printNames.twoSidedLongEdge"),
            "two-sided-short-edge": qsTrId("files.printNames.twoSidedShortEdge"),
        }[keyword] || keyword
    );
}

// IPP print-quality is 3, 4, 5; the core may pass names or numbers.
function qualityName(value) {
    return (
        {
            "3": qsTrId("files.printNames.draft"),
            "4": qsTrId("files.printNames.normal"),
            "5": qsTrId("files.printNames.high"),
            draft: qsTrId("files.printNames.draft"),
            normal: qsTrId("files.printNames.normal"),
            high: qsTrId("files.printNames.high"),
        }[String(value)] || String(value)
    );
}

function stateName(state) {
    return (
        {
            pending: qsTrId("files.printNames.waiting"),
            held: qsTrId("files.printNames.held"),
            processing: qsTrId("files.printNames.printing"),
            stopped: qsTrId("files.printNames.stopped"),
            canceled: qsTrId("files.printNames.canceled"),
            aborted: qsTrId("files.printNames.failed"),
            completed: qsTrId("files.printNames.printed"),
            sending: qsTrId("files.printNames.sending"),
        }[state] || state
    );
}

function printerStateName(state) {
    return (
        {
            idle: qsTrId("files.printNames.ready"),
            processing: qsTrId("files.printNames.printing"),
            stopped: qsTrId("files.printNames.stopped"),
        }[state] || state
    );
}

// "media-empty-warning" reads as "media empty".
function reasonsText(reasons) {
    const list = Array.isArray(reasons) ? reasons : String(reasons || "").split(",");
    return list
        .map((r) => String(r).trim())
        .filter(
            (r) =>
                r !== "" &&
                r !== "none" &&
                !/^job-(printing|queued|completed-successfully|incoming|hold-until-specified|canceled-by-user)$/.test(r)
        )
        .map((r) =>
            r
                .replace(/-(report|warning|error)$/, "")
                .replace(/^job-/, "")
                .replace(/-/g, " ")
        )
        .join(", ");
}

function ended(state) {
    return state === "canceled" || state === "aborted" || state === "completed";
}
