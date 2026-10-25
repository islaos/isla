# Isla's calendar

Google Calendar in the island: the Calendar glance, its Agenda card and
bubble, the meeting live activity, the full app (Agenda, Week, Month, event
details, create and edit, RSVP), the accounts screens and the reminder and
invite banners. The design is the calendar-final mock (its `SPEC.md`); the UI is in English and
dates follow the system locale.

## Pieces

| Piece | Where | Does |
|---|---|---|
| `isla-calendar` | `packages/isla-calendar` | Rust helper: GOA accounts and tokens over D-Bus, the Calendar API v3, sync, cache, writes, ICS; JSON lines on stdio (`PROTOCOL.md`) |
| `CalendarStore` | `shell/apps/calendar` | runs the helper, keeps accounts, calendars and events, the settings in state.json; every calendar view reads it |
| `LiveCalendar` | `shell/apps/calendar/live` | the meeting phases (SPEC 6), written into `Calendar.meeting` from the helper's `live` event; the helper runs the phases, the merge, the overlaps and today's and tomorrow's lists (`PROTOCOL.md`, "View") |
| `Calendar` | `shell/services/calendar` | the island's contract (`docs/calendar-provider.md`), filled from the store |
| glances | `shell/glances/calendar`, `shell/glances/meeting` | the pill side: glance, card, bubble, live activity |
| app | `shell/apps/calendar/{view,detail,compose,accounts}` | `CalendarView`, the island grown into the app |

## Sign in: GNOME Online Accounts

Isla has no Google OAuth client of its own. Accounts are added once in
GNOME's Online Accounts panel; the helper asks goa-daemon for short-lived
access tokens (`OAuth2Based.GetAccessToken`) and calls the API with them.
Refresh tokens stay in GOA's keyring item. GOA's Google provider requests
the `calendar` scope (read and write).

On Hyprland the Home Manager module brings what GNOME would
(`modules/home.nix`): `gnome-online-accounts` (goa-daemon, its OAuth2
redirect handler) with its D-Bus service file in
`~/.local/share/dbus-1/services`, and `gnome-control-center` for the Online
Accounts panel. Nothing of evolution-data-server. A host that already runs
GNOME keeps its own (the module checks `osConfig`). GOA keeps credentials
in the Secret Service: the host's gnome-keyring.

### What the spike showed (2026-10-06, GOA 3.58.1, GNOME Settings 50.4)

Run in `isla-sandbox` on its private session bus, with no GNOME session and
no real Google account (a fake one written to `goa-1.0/accounts.conf`):

- goa-daemon starts outside GNOME, by hand or D-Bus activated from a service
  file in `$XDG_DATA_HOME/dbus-1/services`.
- `ObjectManager.GetManagedObjects` on `/org/gnome/OnlineAccounts` lists
  `/org/gnome/OnlineAccounts/Accounts/<id>` with `org.gnome.OnlineAccounts.Account`
  (`ProviderType` "google", `Identity`, `PresentationIdentity`,
  `AttentionNeeded`, `CalendarDisabled`, ...),
  `org.gnome.OnlineAccounts.OAuth2Based` (`GetAccessToken() -> (s, i)`),
  and `org.gnome.OnlineAccounts.Calendar` only while Calendar is on.
- With no credentials in the keyring, `GetAccessToken` and
  `EnsureCredentials` fail with
  `org.gnome.OnlineAccounts.Error.NotAuthorized: No credentials found in
  the keyring`, and `AttentionNeeded` turns true: Isla shows the account as
  "needs to sign in again".
- Removing an account emits `InterfacesRemoved`; the connect card reacts to
  these signals only.
- The panel refuses to run outside GNOME ("only supported under GNOME and
  Unity") unless started with `XDG_CURRENT_DESKTOP=GNOME`; then
  `gnome-control-center online-accounts` opens on Hyprland, and
  `gnome-control-center online-accounts <id>` opens that account's dialog
  with "Sign In…" (the re-auth path). The panel's desktop files must be on
  `XDG_DATA_DIRS` and its binary on `PATH`, which the profile install gives.
- Not verified without a real account: a token from GNOME's Google client
  calling the Calendar REST API. The helper reports `apiDisabled` if Google
  answers 403 `accessNotConfigured` (SPEC 8.2: the CalDAV fallback). Other
  GOA based tools call Calendar v3 with these tokens, so 200 is expected.

## Data without Google

`ISLA_CALENDAR_FAKE=1` runs the helper on a fixture made from the mock's
data (two accounts, six calendars, a month of events); `ISLA_CALENDAR_BASE`
puts the fixture's "today" on a date. With `ISLA_DEV=1` the shell's time
can be moved: `qs ipc call isladevclock set 2026-10-06T09:58:10`
(`Clock.offset`; every calendar view reads time through `Clock.ms()`).

```bash
export ISLA_DEV=1 ISLA_CALENDAR_FAKE=1 ISLA_CALENDAR_BASE=2026-10-06
nix run .#isla-sandbox -- start ./shell
```

`tools/calendar/` plays the mock's scenes in the sandbox and compares them
(see its README).

## Connecting the accounts

1. `switch` with Isla enabled (gnome-online-accounts, gnome-control-center
   and the D-Bus service file land in the profile).
2. Open the Calendar glance ("Connect account") or the app, then "Open
   Online Accounts"; or run
   `XDG_CURRENT_DESKTOP=GNOME gnome-control-center online-accounts`.
3. Google, sign in on Google's page in the browser, allow access with
   Calendar on. Repeat for the second account.
4. Back in the island the card lists both accounts; switch them on and
   "Done".

If an account shows "needs to sign in again", "Sign in" reopens the panel
on it. A Workspace account blocked by its admin offers the secret iCal address
(view only) instead.
