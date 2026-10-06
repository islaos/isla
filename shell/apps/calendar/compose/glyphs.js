// Material Design Nerd Font glyphs the detail pane and the compose parts draw (nf-md names in comments).
.pragma library

function g(code) {
    return String.fromCodePoint(code);
}

const pencil = g(0xF0CB6);             // pencil-outline
const trash = g(0xF09E7);              // delete-outline
const dots = g(0xF01D9);               // dots-vertical
const close = g(0xF0156);              // close
const check = g(0xF012C);              // check
const checkCircle = g(0xF05E0);        // check-circle
const closeCircle = g(0xF015A);        // close-circle-outline
const help = g(0xF0625);               // help-circle-outline
const clock = g(0xF0150);              // clock-outline
const video = g(0xF0567);              // video
const videoOutline = g(0xF0BDC);       // video-outline
const copy = g(0xF018F);               // content-copy
const link = g(0xF0339);               // link-variant
const openNew = g(0xF03CC);            // open-in-new
const mapMarker = g(0xF07D9);          // map-marker-outline
const door = g(0xF081A);               // door
const target = g(0xF04FE);             // target
const people = g(0xF000E);             // account-multiple
const textLong = g(0xF09AA);           // text-long
const text = g(0xF09A8);               // text
const bell = g(0xF009C);               // bell-outline
const bellOff = g(0xF009B);            // bell-off
const repeat = g(0xF0456);             // repeat
const email = g(0xF01F0);              // email-outline
const lock = g(0xF0341);               // lock-outline
const rss = g(0xF046B);                // rss
const accountKey = g(0xF000B);         // account-key
const shield = g(0xF0ECC);             // shield-alert
const calBlank = g(0xF00EE);           // calendar-blank
const calPlus = g(0xF00F3);            // calendar-plus
const calCheck = g(0xF00EF);           // calendar-check
const calClock = g(0xF00F0);           // calendar-clock
const calAlert = g(0xF0A31);           // calendar-alert
const calEdit = g(0xF08A7);            // calendar-edit
const calAccount = g(0xF0ED7);         // calendar-account
const tune = g(0xF062E);               // tune
const chevronDown = g(0xF0140);        // chevron-down
const chevronLeft = g(0xF0141);        // chevron-left
const chevronRight = g(0xF0142);       // chevron-right
const arrowRight = g(0xF0054);         // arrow-right
const radioOff = g(0xF043D);           // radiobox-blank
const radioOn = g(0xF043E);            // radiobox-marked
const send = g(0xF048A);               // send
const undo = g(0xF054C);               // undo
const login = g(0xF0342);              // login

// The RSVP mark of an attendee row.
const RSVP = {
    "accepted": checkCircle,
    "declined": closeCircle,
    "tentative": help,
    "needsAction": clock
};
