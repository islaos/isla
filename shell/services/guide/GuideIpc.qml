// The isla-guide IPC target: opens, closes or toggles the Features map, with words to search, and reports its state.
import Quickshell.Io

// `qs -c isla ipc call isla-guide toggle` (Super+/ sends the same as a
// custom event, Guide), `open WORDS` ("" for none), close; status answers
// {shown, screen, query, matched, selected, hasNew} as JSON.
IpcHandler {
    target: "isla-guide"

    function toggle(): void {
        Guide.toggle();
    }

    function open(query: string): void {
        Guide.open("", query.trim());
    }

    function close(): void {
        Guide.close();
    }

    function status(): string {
        return JSON.stringify({
            shown: Guide.shown,
            screen: Guide.screen,
            query: Guide.query,
            matched: Guide.matched.length,
            selected: Guide.selected,
            hasNew: Guide.hasNew,
            newIds: Guide.newIds
        });
    }
}
