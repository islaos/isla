// The settings' defaults too long to sit in IslaSettings.
.pragma library

// Mail notifies about Primary only.
function mailNotify() {
    return {
        mode: "rules",
        rules: [{ category: "primary", from: "", query: "" }],
    };
}
