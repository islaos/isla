// A live value's last samples for the System glance's graphs: a plain list, oldest first, capped, with its peak.
.pragma library

const SIZE = 40;

function empty() {
    return {
        values: [],
        peak: 0
    };
}

// A new history with `value` appended (a new object, so bindings to it
// update once per sample); the oldest drops past 40.
function push(history, value) {
    const values = history.values.length < SIZE ? history.values.slice() : history.values.slice(1);
    values.push(value);
    let peak = 0;
    for (const v of values)
        peak = Math.max(peak, v);
    return {
        values: values,
        peak: peak
    };
}
