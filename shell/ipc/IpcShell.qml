// The `isla` IPC target, part 1: the launcher, the panel, the sound and the glance carousel.
import Quickshell.Io
import qs.services.launcher
import qs.services.system
import qs.services.island
import qs.services.state

IpcHandler {
    target: "isla"

    function toggleLauncher(): void {
        IslaState.toggleLauncher();
    }

    function openLauncher(): void {
        IslaState.openLauncher();
    }

    function closeLauncher(): void {
        IslaState.closeLauncher();
    }

    // Super: one tap toggles the launcher, a second within a moment
    // turns it into the panel (SuperTap).
    function superTap(): void {
        SuperTap.tap();
    }

    // Super+V: the launcher in clipboard mode on the focused monitor,
    // closed when it already shows it; a launcher open in another mode
    // switches to it.
    function toggleClipboard(): void {
        if (!IslaState.launcherOpen)
            IslaState.openLauncher("", "clip");
        else if (IslaState.launcherMode === "clip")
            IslaState.closeLauncher();
        else
            IslaState.launcherMode = "clip";
    }

    // Floating over windows (default) or reserving the pill's strip.
    // Persisted across restarts.
    function toggleReserve(): void {
        IslaState.toggleReserve();
    }

    // Do Not Disturb: notifications go to the history without a banner;
    // critical ones still show. Persisted across restarts.
    function toggleDnd(): void {
        IslaState.toggleDnd();
    }

    // Whether the pill and the lock screen name what plays (title, artist,
    // artwork, lyrics); off, only the equalizer shows, and the lock's
    // buttons. Persisted.
    function toggleShowPlaying(): void {
        IslaState.setIslandPref("showPlaying", !IslaState.showPlaying);
    }

    // Pins the expanded Home as the rest form on every monitor, or the
    // minimal pill again (Home's Pin expanded pill). Persisted.
    function togglePinned(): void {
        IslaState.togglePinned();
        const d = Decks.focused();
        if (d)
            d.home.pinHere();
    }

    // Super+I: the panel on the focused monitor, as a click on Home
    // opens it (an app view or the launcher there closes first), or
    // closed when it is already open there.
    function toggleHome(): void {
        Decks.toggleHome();
    }

    // Super+C: the Control center on the focused monitor, or closed
    // where it is open. openControl opens it at a page ("sound"; one
    // it does not have yet opens its front).
    function toggleControl(): void {
        ControlCenter.toggle(Decks.focused());
    }

    function openControl(page: string): void {
        ControlCenter.open(Decks.focused(), page);
    }

    // The volume keys (XF86AudioRaiseVolume, LowerVolume, Mute):
    // `action` is up, down or mute, on the default output, with its
    // OSD. Prints the volume ("62%", "Muted") or the usage.
    function volume(action: string): string {
        return SystemStatus.volumeKey(action);
    }

    // The microphone keys (XF86AudioMicMute): `action` is mute, up or
    // down, on the default input, with its OSD.
    function mic(action: string): string {
        return SystemStatus.micKey(action);
    }

    // Super+Alt+= / Super+Alt+- / Super+Alt+0: the interface size, a
    // step up ("in"), down ("out") or back to 100% ("reset"). Persisted.
    function uiScale(step: string): void {
        IslaState.stepUiScale(step);
    }

    // The appearance: "auto" (the system's mode), "light" or "dark".
    // Persisted, like the Island settings row.
    function appearance(mode: string): string {
        if (["auto", "light", "dark"].indexOf(mode) < 0)
            return "appearance is auto, light or dark"; // i18n: not text
        IslaState.setIslandPref("appearance", mode);
        return "ok"; // i18n: not text
    }

    // The glance carousel of the focused monitor (gestures SPEC 7):
    // Super+Alt+[ and Super+Alt+].
    function glanceNext(): void {
        Decks.focused()?.step(1);
    }

    function glancePrev(): void {
        Decks.focused()?.step(-1);
    }

    // Super+Alt+Down: opens the glance on screen (Home: the panel),
    // or the focused bubble's card.
    function glanceOpen(): void {
        Decks.focused()?.activate("key");
    }

    // Closes the open view or bubble card: back to the same glance.
    function glanceClose(): void {
        Decks.closeOpen();
    }

    // Super+Alt+Up: dismisses a temporary glance, else closes.
    function glanceDismiss(): void {
        Decks.dismiss();
    }

    // Super+Alt+Home: Home, crossfading.
    function glanceHome(): void {
        Decks.focused()?.jumpTo("home");
    }

    // Super+Alt+1..9: glance `n` (1 based), crossfading.
    function glanceJump(n: int): void {
        Decks.focused()?.jump(n - 1);
    }

    // Super+Alt+B: the glance on screen into a bubble.
    function glanceDetach(): void {
        Decks.detach();
    }

    // Shift+F10 / Menu: the quick actions of the glance on screen.
    function glanceMenu(): void {
        Decks.menu();
    }
}
