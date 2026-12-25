// Readable names for IPP keywords and states, page-range checks and job ends, for the print sheet.
.pragma library

const paperNames = {
    iso_a4_210x297mm: "A4",
    iso_a3_297x420mm: "A3",
    iso_a5_148x210mm: "A5",
    iso_a6_105x148mm: "A6",
    iso_b5_176x250mm: "B5",
    jis_b5_182x257mm: "JIS B5",
    "na_letter_8.5x11in": "Letter",
    "na_legal_8.5x14in": "Legal",
    "na_executive_7.25x10.5in": "Executive",
    "na_index-4x6_4x6in": "Photo 4x6 in",
    na_5x7_5x7in: "Photo 5x7 in",
    "na_govt-letter_8x10in": "Photo 8x10 in",
    "om_small-photo_100x150mm": "Photo 10x15 cm",
    iso_c5_162x229mm: "Envelope C5",
    iso_dl_110x220mm: "Envelope DL",
    "na_number-10_4.125x9.5in": "Envelope #10",
    "oe_photo-l_3.5x5in": "Photo L",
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
    if (paperNames[keyword]) return paperNames[keyword];
    // "iso_b4_250x353mm" reads as "250 x 353 mm".
    const m = /_([\d.]+)x([\d.]+)(mm|in)$/.exec(keyword);
    return m ? m[1] + " x " + m[2] + " " + m[3] : keyword;
}

function colorName(keyword) {
    return (
        {
            color: "Color",
            monochrome: "Black and white",
            auto: "Automatic",
            "bi-level": "Black and white (bi-level)",
            "process-monochrome": "Grayscale",
        }[keyword] || keyword
    );
}

function sidesName(keyword) {
    return (
        {
            "one-sided": "One-sided",
            "two-sided-long-edge": "Two-sided, long edge",
            "two-sided-short-edge": "Two-sided, short edge",
        }[keyword] || keyword
    );
}

// IPP print-quality is 3, 4, 5; the core may pass names or numbers.
function qualityName(value) {
    return (
        {
            "3": "Draft",
            "4": "Normal",
            "5": "High",
            draft: "Draft",
            normal: "Normal",
            high: "High",
        }[String(value)] || String(value)
    );
}

function stateName(state) {
    return (
        {
            pending: "Waiting",
            held: "Held",
            processing: "Printing",
            stopped: "Stopped",
            canceled: "Canceled",
            aborted: "Failed",
            completed: "Printed",
            sending: "Sending",
        }[state] || state
    );
}

function printerStateName(state) {
    return (
        {
            idle: "Ready",
            processing: "Printing",
            stopped: "Stopped",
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
