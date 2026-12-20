pragma Singleton

// The picture behind a notification: its avatar or cover, the app's icon, and the desktop entry it came from.
import Quickshell
import qs.services.demo
import qs.services.desktop

Singleton {
    // A picture sent with it (an avatar, a cover), else Isla's own icon for
    // the app, else its icon (a theme name, a path or a URL), else the
    // desktop entry's icon. Empty when nothing resolves, so the view can
    // draw its own fallback instead of the icon provider's missing-icon
    // checkerboard. In demo mode a real one gets no file or URL icon (a
    // screenshot sends itself as its icon).
    function iconFor(n) {
        if (!n)
            return "";
        if (hasPicture(n))
            return n.image;
        const own = AppIcons.lookup([n.desktopEntry, n.appName]);
        if (own)
            return own;
        for (const icon of [themedName(n.image), n.appIcon]) {
            if (!icon)
                continue;
            if (icon.includes("/") && DemoNotices.masks(n))
                continue;
            if (icon.startsWith("/"))
                return "file://" + icon;
            if (icon.includes("://"))
                return icon;
            const themed = Quickshell.iconPath(icon, true);
            if (themed)
                return themed;
        }
        const entry = entryFor(n);
        return entry ? Quickshell.iconPath(entry.icon, true) : "";
    }

    // Isla's own icon for the app behind a picture (a Slack sender's
    // face): a small mark on the picture's corner. Empty without either.
    function markFor(n) {
        return hasPicture(n) ? AppIcons.lookup([n.desktopEntry, n.appName]) || "" : "";
    }

    // Senders that pass an icon name as the image get a theme icon URL
    // back; that is an icon, not a picture.
    function themedName(image) {
        return image && image.startsWith("image://icon/") ? image.substring(13).split("?")[0] : "";
    }

    // A real notification's picture (a face) stays hidden in demo mode.
    function hasPicture(n) {
        return n !== null && n.image !== "" && themedName(n.image) === "" && !DemoNotices.masks(n);
    }

    function entryFor(n) {
        if (n.desktopEntry) {
            const byId = DesktopEntries.byId(n.desktopEntry);
            if (byId)
                return byId;
        }
        return n.appName ? DesktopEntries.heuristicLookup(n.appName) : null;
    }
}
