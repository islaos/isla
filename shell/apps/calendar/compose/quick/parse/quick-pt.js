// The quick add parser's Portuguese rules: "amanhã", "sexta às 9:30", "das 14h às 15h", "por 30 min", "dia inteiro".
.pragma library
.import "../../../core/dates.js" as Dates
.import "quick-rules.js" as Rules

const RELATIVE = { hoje: 0, amanha: 1, "depois de amanha": 2 }; // i18n: not text
const WEEKDAYS = ["domingo", "segunda", "terca", "quarta", "quinta", "sexta", "sabado"];
const MEET = [/\s(?:(?:com|no|pelo) (?:google )?meet|videochamada)(?=\s)/i];
const ALL_DAY = /\s(?:o )?dia (?:todo|inteiro)(?=\s)/i;

// "15 de novembro", "dia 15".
function dates(names) {
    const month = (word) => {
        const w = Dates.fold(word);
        return Math.max(names.months.indexOf(w), names.shortMonths.indexOf(w)) % 12;
    };
    return [
        {
            re: /\s(?:(?:no )?dia )?(\d{1,2}) de ([a-zç]{3,}\.?)(?=\s)/i,
            accept: (m) => month(m[2]) >= 0,
            make: (m, ctx) => new Date(ctx.base.getFullYear(), month(m[2]), +m[1]),
        },
        {
            re: /\s(?:no )?dia (\d{1,2})(?=\s)/i,
            make: (m, ctx) =>
                new Date(ctx.base.getFullYear(), ctx.base.getMonth() + (+m[1] < ctx.base.getDate() ? 1 : 0), +m[1]),
        },
    ];
}

// "hoje" / "amanhã", then a weekday (the next one).
const WORDS = [
    {
        re: /\s(depois de amanh[ãa]|hoje|amanh[ãa])(?=\s)/i,
        make: (m, ctx) => Dates.addDays(ctx.base, RELATIVE[Dates.fold(m[1])]),
    },
    {
        re: /\s(?:n[ao] )?(?:pr[óo]xim[ao] )?(domingo|segunda|ter[çc]a|quarta|quinta|sexta|s[áa]bado)(?:-feira)?(?=\s)/i,
        make: (m, ctx) =>
            Dates.addDays(ctx.base, (WEEKDAYS.indexOf(Dates.fold(m[1])) - ctx.base.getDay() + 7) % 7 || 7),
    },
];

// The date rules first.
function days(names) {
    return dates(names).concat(WORDS);
}

// "das 14h às 15h30".
const SPAN = {
    re: /\s(?:das?|de) (\d{1,2})(?:[:h](\d{2}))?h? (?:às|as|até|ate|a) (\d{1,2})(?:[:h](\d{2}))?h?(?=\s)/i,
    // "de 30 a 40 alunos" is no time.
    accept: (m) => [m[1], m[3]].every((h) => +h < 24) && [m[2], m[4]].every((min) => +(min || 0) < 60),
    make: (m) => {
        const from = Rules.minutes(m[1], m[2]);
        return { start: [+m[1], +(m[2] || 0)], min: Math.max(15, Rules.minutes(m[3], m[4]) - from) };
    },
};
// "por 30 min", "durante 1h30".
const DURATION = {
    re: /\s(?:por|durante) (\d{1,2}) ?(?:(h|horas?) ?(\d{2})?|min(?:utos?)?)(?=\s)/i,
    make: (m) => (m[2] ? +m[1] * 60 + +(m[3] || 0) : +m[1]),
};

// The length, "com meet" and "dia inteiro".
function parse(s, out) {
    const span = Rules.first(s, [SPAN], null);
    if (span) {
        out.start = span.start;
        out.min = span.min;
    }
    const min = Rules.first(s, [DURATION], null);
    if (min !== null) out.min = min;
    out.meet = MEET.map((re) => Rules.take(s, re)).some(Boolean);
    out.allDay = !!Rules.take(s, ALL_DAY);
}

// "às 9", "às 9:30", "as 14h".
const TIMES = [
    {
        re: /\s(?:às|as|a partir das) (\d{1,2})(?:[:h](\d{2}))?h?(?=\s)/i,
        accept: (m) => +m[1] < 24 && +(m[2] || 0) < 60,
        make: (m) => [+m[1], +(m[2] || 0)],
    },
];
