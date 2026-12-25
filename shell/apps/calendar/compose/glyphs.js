// Material Design Nerd Font glyphs the detail pane and the compose parts draw (nf-md names in comments).
.pragma library

function g(code) {
    return String.fromCodePoint(code);
}

const pencil = g(0xf0cb6); // pencil-outline
const trash = g(0xf09e7); // delete-outline
const dots = g(0xf01d9); // dots-vertical
const close = g(0xf0156); // close
const check = g(0xf012c); // check
const checkCircle = g(0xf05e0); // check-circle
const closeCircle = g(0xf015a); // close-circle-outline
const help = g(0xf0625); // help-circle-outline
const clock = g(0xf0150); // clock-outline
const video = g(0xf0567); // video
const videoOutline = g(0xf0bdc); // video-outline
const copy = g(0xf018f); // content-copy
const link = g(0xf0339); // link-variant
const openNew = g(0xf03cc); // open-in-new
const mapMarker = g(0xf07d9); // map-marker-outline
const door = g(0xf081a); // door
const target = g(0xf04fe); // target
const people = g(0xf000e); // account-multiple
const textLong = g(0xf09aa); // text-long
const text = g(0xf09a8); // text
const bell = g(0xf009c); // bell-outline
const bellOff = g(0xf009b); // bell-off
const repeat = g(0xf0456); // repeat
const email = g(0xf01f0); // email-outline
const lock = g(0xf0341); // lock-outline
const rss = g(0xf046b); // rss
const accountKey = g(0xf000b); // account-key
const shield = g(0xf0ecc); // shield-alert
const calBlank = g(0xf00ee); // calendar-blank
const calPlus = g(0xf00f3); // calendar-plus
const calCheck = g(0xf00ef); // calendar-check
const calClock = g(0xf00f0); // calendar-clock
const calAlert = g(0xf0a31); // calendar-alert
const calEdit = g(0xf08a7); // calendar-edit
const calAccount = g(0xf0ed7); // calendar-account
const tune = g(0xf062e); // tune
const chevronDown = g(0xf0140); // chevron-down
const chevronLeft = g(0xf0141); // chevron-left
const chevronRight = g(0xf0142); // chevron-right
const arrowRight = g(0xf0054); // arrow-right
const radioOff = g(0xf043d); // radiobox-blank
const radioOn = g(0xf043e); // radiobox-marked
const send = g(0xf048a); // send
const undo = g(0xf054c); // undo
const login = g(0xf0342); // login

// The RSVP mark of an attendee row.
const RSVP = {
    accepted: checkCircle,
    declined: closeCircle,
    tentative: help,
    needsAction: clock,
};
