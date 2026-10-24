// The isla-polkit IPC target: the polkit dialog's state for scripts and tests (never the password), and cancel.
import Quickshell.Io
import qs.services.polkit

// `qs -c isla ipc call isla-polkit status` answers {registered, shown,
// held, request, title, text, prompt, asked, busy, failed, error, notice, screen,
// identity, identities, details} as JSON; `cancel` cancels the request on
// screen, as Esc does.
IpcHandler {
    target: "isla-polkit"

    function status(): string {
        const c = Polkit.current;
        return JSON.stringify({
            registered: Polkit.registered,
            shown: Polkit.shown,
            held: Polkit.held,
            request: c ? c.request : null,
            title: Polkit.title,
            text: Polkit.text,
            prompt: Polkit.placeholder,
            asked: Polkit.asked,
            busy: Polkit.busy,
            failed: Polkit.failed,
            error: Polkit.errorLine,
            notice: Polkit.notice,
            screen: Polkit.screen,
            identity: Polkit.identity,
            identities: c ? c.identities.map(u => u.name) : [],
            details: Polkit.details
        });
    }

    function cancel(): void {
        Polkit.cancel();
    }
}
