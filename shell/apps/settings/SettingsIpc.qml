// The `isla-settings` IPC target: opens the Settings app at a section on the focused monitor, toggles it (Super+Shift+comma), closes it and reports it.
import QtQuick
import Quickshell.Io
import qs.services.state
import "sections.js" as Sections

// `qs -c isla ipc call isla-settings open displays`; `open ""` keeps the
// section shown last. The sections are sections.js's ids.
IpcHandler {
    target: "isla-settings"

    function open(section: string): string {
        if (section !== "" && !Sections.flat(SettingsApp.has).some(s => s.id === section))
            return "sections: " + Sections.flat(SettingsApp.has).map(s => s.id).join(", "); // i18n: not text
        SettingsApp.open("", section);
        return "ok"; // i18n: not text
    }

    function toggle(): void {
        SettingsApp.toggle("");
    }

    function close(): void {
        SettingsApp.close();
    }

    function status(): string {
        return JSON.stringify({
            screen: SettingsApp.screen,
            section: SettingsApp.page
        });
    }
}
