// What drift-check.mjs leaves out on purpose: binds and IPC functions no feature names, each with its reason.
// Binds no feature names, on purpose: Alt's release ends the window
// switcher Alt+Tab opened (one feature, keyed by Alt+Tab).
export const BIND_EXCLUSIONS = {
    "ALT, ALT_L": "Alt's release commits the window switcher",
    "ALT SHIFT, ALT_L": "Alt's release commits the window switcher",
    "ALT, ALT_R": "Alt's release commits the window switcher",
    "ALT SHIFT, ALT_R": "Alt's release commits the window switcher"
};

// Public IPC functions no feature names, on purpose. `status` (a query)
// is left out on every target.
export const IPC_EXCLUSIONS = {
    "isla toggleReserve": "a preference with no UI yet, for scripts",
    "isla pickShare": "isla-share-picker's request, the portal's",
    "isla cancelShare": "isla-share-picker's request, the portal's",
    "isla startFiles": "D-Bus activation of the Files core",
    "isla quitWhatsApp": "the web app's status menu Quit",
    "isla quitSlack": "the web app's status menu Quit",
    "isla quitDiscord": "the web app's status menu Quit",
    "isla quitTelegram": "the web app's status menu Quit",
    "isla-ytmusic quit": "the web app's status menu Quit",
    "isla-annotate focusedScreen": "drives an Annotate session from scripts",
    "isla-annotate file": "the screenshot notification's Edit",
    "isla-annotate cancel": "drives an Annotate session from scripts",
    "isla-annotate undo": "drives an Annotate session from scripts",
    "isla-annotate copy": "drives an Annotate session from scripts",
    "isla-annotate done": "drives an Annotate session from scripts",
    "isla-annotate freeze": "drives an Annotate session from scripts",
    "isla-annotate tool": "drives an Annotate session from scripts",
    "isla-annotate crop": "drives an Annotate session from scripts",
    "isla-annotate applyCrop": "drives an Annotate session from scripts",
    "isla-annotate cancelCrop": "drives an Annotate session from scripts",
    "isla-capture cancel": "drives Capture's bar from scripts",
    "isla-switcher commit": "Alt's release, the switcher's own step",
    "isla-switcher cancel": "Esc, the switcher's own step",
    "isla-power get": "a query",
    "isla-plugins run": "runs a command a plugin adds, which differ per plugin",
    "isla-theme reapply": "the palette writer's own retry",
    "isla-wallpaper reply": "a helper of the handler",
    "isla-wallpaper unknown": "a helper of the handler"
};
