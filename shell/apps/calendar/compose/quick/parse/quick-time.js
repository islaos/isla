// The quick add parser's clock rules: "from 2pm to 3:30pm", "for 30 min", "at 9:30".
.pragma library
.import "quick-rules.js" as Rules

// { start, min } from "from 2pm to 3:30pm", or { min } from "for 30 min" / "for 1h30".
const LENGTHS = [
    {
        re: /\s(?:from\s)?(\d{1,2})(?:[:h](\d{2}))?\s?(am|pm)?\s?(?:to|until|till|-)\s?(\d{1,2})(?:[:h](\d{2}))?\s?(am|pm)?(?=\s)/i,
        make: (m) => {
            const from = Rules.minutes(m[1], m[2], m[3] || m[6]);
            return {
                start: [Math.floor(from / 60), from % 60],
                min: Math.max(15, Rules.minutes(m[4], m[5], m[6]) - from),
            };
        },
    },
];
const DURATIONS = [
    {
        re: /\s(?:for|lasting)\s(\d{1,2})\s?(?:(h|hr|hrs|hours?)\s?(\d{2})?|min(?:s|utes?)?)(?=\s)/i,
        make: (m) => (m[2] ? +m[1] * 60 + +(m[3] || 0) : +m[1]),
    },
];

function parseLength(s, out) {
    const span = Rules.first(s, LENGTHS, null);
    if (span) {
        out.start = span.start;
        out.min = span.min;
    }
    const min = Rules.first(s, DURATIONS, null);
    if (min !== null) out.min = min;
}

// A time needs "at", a colon, an "h" or am/pm: a bare number stays in the title.
const TIMES = [
    /\s(?:at|from)\s(\d{1,2})(?:[:h](\d{2}))?\s?(am|pm)?(?=\s)/i,
    /\s(\d{1,2}):(\d{2})\s?(am|pm)?(?=\s)/i,
    /\s(\d{1,2})h(\d{2})?()(?=\s)/i,
    /\s(\d{1,2})()\s?(am|pm)(?=\s)/i,
].map((re) => ({
    re: re,
    accept: (m) => Rules.hour(+m[1], m[3]) < 24 && +(m[2] || 0) < 60,
    make: (m) => [Rules.hour(+m[1], m[3]), +(m[2] || 0)],
}));
