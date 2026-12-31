// When a switch ended: "at 14:07" today, "on 24 Oct at 14:07" before.
.pragma library
.import "../../services/i18n/fill.js" as Fill
.import "../../services/i18n/locale.js" as Locales

function when(ms) {
    const d = new Date(ms);
    const time = Qt.formatTime(d, "HH:mm"); // i18n: not text
    if (new Date().toDateString() === d.toDateString()) return qsTrId("glances.when.at").arg(time);
    const day = Locales.chosen().toString(d, qsTrId("glances.when.dMmm"));
    return Fill.fill(qsTrId("glances.when.onAt"), [day, time]);
}
