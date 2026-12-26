// What the system widget's meters show, from the sampler's latest values; one without a sample stays empty.
.pragma library

function meter(name, share, value) {
    return { name: name, share: share || 0, value: value };
}

// `s` is Sampler, `f` the glance's format.js.
function cpu(s, f) {
    return meter("CPU", (s.cpu?.usage ?? 0) / 100, f.percent(s.cpu?.usage)); // i18n: not text
}

function ram(s, f) {
    const m = s.memory;
    return meter("RAM", m ? m.used / m.total : 0, m ? f.sizeOf(m.used, m.total) : ""); // i18n: not text
}

function gpu(s, f) {
    return meter("GPU", (s.gpuNow?.usage ?? 0) / 100, f.percent(s.gpuNow?.usage)); // i18n: not text
}

function list(s, f) {
    const rows = [cpu(s, f), ram(s, f)];
    if (s.gpu) rows.push(gpu(s, f));
    const disk = s.disks && s.disks[0];
    if (disk) rows.push(meter(disk.mount, disk.used / disk.total, f.percent((100 * disk.used) / disk.total)));
    return rows;
}
