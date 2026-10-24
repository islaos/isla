// The top processes' icons by process name, looked up once per session (misses too): a theme lookup walks every icon directory.
.pragma library

const cache = {};

// `lookup(name)` finds the icon URL ("" for none) the first time a name
// is asked for.
function get(name, lookup) {
    if (name === "")
        return "";
    if (!Object.prototype.hasOwnProperty.call(cache, name))
        cache[name] = lookup(name);
    return cache[name];
}
