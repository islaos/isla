// The `isla` IPC target, part 3: the calendar, mail, the share picker and the demo mode, added to the apps' commands.
import Quickshell.Io
import qs.apps.calendar.live
import qs.services.demo
import qs.services.state
import qs.share

IpcApps {
    // The calendar app on `screen` ("" = the focused monitor) with an
    // optional request, JSON {"day": "2026-10-06", "mode": "week",
    // "eventId", "compose": "quick"|"form", "search"} or "".
    function openCalendar(screen: string, request: string): void {
        const r = request ? JSON.parse(request) : null;
        if (r && typeof r.day === "string") {
            const [y, m, d] = r.day.split("T")[0].split("-").map(Number);
            r.day = r.day ? new Date(y, m - 1, d) : null;
        }
        IslaState.openCalendar(screen, r);
    }

    function closeCalendar(): void {
        IslaState.closeCalendar();
    }

    // Super+Shift+C.
    function toggleCalendar(): void {
        IslaState.toggleCalendar("");
    }

    // Mail on `screen` ("" = the focused monitor) with an optional
    // request, JSON {"account", "box", "category", "query", "thread"}
    // or "".
    function openMail(screen: string, request: string): void {
        IslaState.openMail(screen, request ? JSON.parse(request) : null);
    }

    function closeMail(): void {
        IslaState.closeMail();
    }

    // Super+Shift+M.
    function toggleMail(): void {
        IslaState.toggleMail("");
    }

    // Super+Alt+J: joins the live meeting (or the switch target in a
    // call, or the next meeting within 10 min) in the browser.
    function joinMeeting(): void {
        LiveCalendar.joinNow();
    }

    // The screen share picker on the focused monitor, for
    // isla-share-picker (modules/share-picker.sh): `fifo` gets one line
    // back, "screen:<output>", "window:<handle>", "region" or ""
    // (cancel); `windows` is the portal's XDPH_WINDOW_SHARING_LIST.
    // Prints "shown".
    function pickShare(fifo: string, windows: string): string {
        SharePicker.open(fifo, windows);
        return "shown"; // i18n: not text
    }

    // Closes the picker if it still shows the request answering to
    // `fifo` (the script gave up waiting).
    function cancelShare(fifo: string): void {
        SharePicker.drop(fifo);
    }

    // Demo mode (Super+Alt+P, services/demo/Demo.qml): `action` is on,
    // off, toggle or status. Never saved: every start is off. Prints
    // "on" or "off" after the change.
    function demo(action: string): string {
        if (action === "toggle")
            Demo.toggle();
        else if (action === "on" || action === "off")
            Demo.set(action === "on");
        else if (action !== "status")
            return "demo is on, off, toggle or status"; // i18n: not text
        return Demo.active ? "on" : "off"; // i18n: not text
    }

    // A fake notification for a demo recording: `kind` is slack,
    // whatsapp, discord, telegram, calendar or generic. It shows even in Do Not
    // Disturb and demo mode; its Reply never sends anything.
    function demoNotify(kind: string): string {
        return DemoNotices.send(kind) ? "sent" : "kind is slack, whatsapp, discord, telegram, calendar or generic"; // i18n: not text
    }
}
