// How the Time off group writes a day, in the chosen language.
.pragma library
.import "../../../../services/i18n/locale.js" as Lang

// "Fri, 8 Jan 2027" for the date `d`; `iso` as it is when there is no date.
function label(d, iso) {
    return d === null ? iso : Lang.chosen().toString(d, qsTrId("settings.days.dddDMmmYyyy"));
}
