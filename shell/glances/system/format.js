// The System glance's words and numbers: percentages, temperatures, sizes, network rates, uptime and the card's captions.
.pragma library
.import "../../services/i18n/fill.js" as Fill
.import "../../services/i18n/locale.js" as Lang

// "13%"; "" while there is no value yet (the box stays empty).
function percent(v) {
    return v === null || v === undefined ? "" : Math.round(v) + "%";
}

// "8.4%": one process's CPU share.
function share(v) {
    return Lang.decimal(v.toFixed(1)) + "%";
}

// "54°".
function degrees(v) {
    return v === null || v === undefined ? "" : Math.round(v) + "°";
}

// Bytes in binary units as people read them: "19.6 GB", "820 MB",
// "1.3 TB" (a 1 TB disk reads 931 GB, as file managers show it).
function size(bytes) {
    if (bytes === null || bytes === undefined)
        return "";
    const units = ["B", "KB", "MB", "GB", "TB", "PB"]; // i18n: not text
    let v = bytes;
    let i = 0;
    while (v >= 1000 && i < units.length - 1) {
        v /= 1024;
        i++;
    }
    return Lang.decimal(String(v >= 100 || i === 0 ? Math.round(v) : Math.round(v * 10) / 10)) + " " + units[i];
}

// "412 of 931 GB" when both share a unit, else "820 MB of 1.8 TB".
function sizeOf(used, total) {
    const u = size(used);
    const t = size(total);
    const unit = t.slice(t.indexOf(" "));
    const short = u.endsWith(unit) ? u.slice(0, u.length - unit.length) : u;
    return Fill.fill(qsTr("%1 of %2"), [short, t]);
}

// Bytes per second as bits: "7.9 Mb/s", "999.9 Mb/s", "1.2 Gb/s", "84 kb/s".
function rate(bytesPerSecond) {
    if (bytesPerSecond === null || bytesPerSecond === undefined)
        return "";
    const bits = bytesPerSecond * 8;
    if (bits >= 1e9)
        return Lang.decimal((bits / 1e9).toFixed(1)) + " Gb/s"; // i18n: not text
    if (bits >= 1e5)
        return Lang.decimal((bits / 1e6).toFixed(1)) + " Mb/s"; // i18n: not text
    return Math.round(bits / 1e3) + " kb/s"; // i18n: not text
}

// "118 W".
function watts(v) {
    return v === null || v === undefined ? "" : Math.round(v) + " W";
}

// A graph's top: a quarter above the highest sample shown, never under
// `floor` (a quiet CPU stays a low line), and at most `cap` when given.
function ceiling(peak, floor, cap) {
    const top = Math.max(floor, peak * 1.25);
    return cap ? Math.min(cap, top) : top;
}

// "Up 3 days, 4 h", "Up 4 h, 12 min", "Up 12 min".
function uptime(seconds) {
    const min = Math.floor(seconds / 60);
    const days = Math.floor(min / 1440);
    const h = Math.floor(min / 60) % 24;
    if (days > 0)
        return qsTr("Up %n day(s), %1 h", "", days).arg(h);
    if (h > 0)
        return Fill.fill(qsTr("Up %1 h, %2 min"), [h, min % 60]);
    return qsTr("Up %1 min").arg(min);
}

// The head's line: "Up 3 days, 4 h, load 1.2".
function headLine(load) {
    return load ? Fill.fill(qsTr("%1, load %2"), [uptime(load.uptime), Lang.decimal(load.one.toFixed(1))]) : "";
}

// "54° smoothed, 4.2 GHz".
function cpuCaption(cpu) {
    if (!cpu)
        return "";
    const parts = [];
    if (cpu.temp !== null)
        parts.push(qsTr("%1 smoothed").arg(degrees(cpu.temp)));
    if (cpu.mhz !== null)
        parts.push(Lang.decimal((cpu.mhz / 1000).toFixed(1)) + " GHz"); // i18n: not text
    return parts.join(", ");
}

// "RTX 3060 Ti, 61°, 3.1 of 8 GB": the vendor's prefix dropped.
function gpuCaption(name, gpu) {
    if (!gpu)
        return "";
    const parts = [name.replace(/^NVIDIA\s+(GeForce\s+)?/, "")];
    if (gpu.temp !== null)
        parts.push(degrees(gpu.temp));
    if (gpu.memUsed !== null && gpu.memTotal !== null)
        parts.push(sizeOf(gpu.memUsed, gpu.memTotal));
    return parts.filter(p => p !== "").join(", ");
}

// "of 31 GB, swap 0".
function memoryCaption(memory) {
    if (!memory)
        return "";
    const swap = memory.swapUsed > 0 ? size(memory.swapUsed) : "0";
    return Fill.fill(qsTr("of %1, swap %2"), [size(memory.total), swap]);
}

// "/ 412 of 931 GB".
function diskCaption(disk) {
    return disk.mount + " " + sizeOf(disk.used, disk.total);
}
