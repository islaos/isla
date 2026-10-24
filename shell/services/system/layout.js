// A keyboard layout's short code from Hyprland's keymap name ("English (US)" is US, "Portuguese (Brazil)" BR), shared by the island's OSD and the lock screen.
.pragma library

function code(name) {
    const n = String(name || "").toLowerCase();
    if (n.indexOf("brazil") >= 0)
        return "BR";
    if (n.indexOf("english (us)") >= 0 || n === "english")
        return "US";
    const m = String(name || "").match(/\(([^)]+)\)/);
    return (m ? m[1] : String(name || "")).slice(0, 3).toUpperCase();
}
