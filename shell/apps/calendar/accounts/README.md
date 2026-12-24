# Calendar accounts

The calendar's account screens: connecting a Google account, the accounts panel and the setup for a blocked account.

Accounts are added in GNOME Online Accounts, not in Isla, so these cards only ask `CalendarStore` to open its panel, scan it, or show and hide what it finds. The panel opens inside the app, and the Calendar glance uses the connect and blocked cards on their own.

- Sign in and connecting accounts: [`docs/calendar.md`](../../../../docs/calendar.md)

<!-- pages:start -->

## Small folders

- `blocked/`: The blocked account's card and its rows of ways out.
- `connect/`: The connect card's steps and the row for each account found.
- `ics/`: The parts of the secret iCal address setup and of its active status.
- `panel/`: The account blocks, calendar rows, state chips and footer of the accounts panel.
- `parts/`: Buttons, frames, notes, the switch and glyphs the account cards share.
- `sheet/`: The disconnect confirmation and the sheet layer that holds it.

## Files

- `AccountsPanel.qml`: "Calendars and accounts": every connected account with its calendars (show, colour), state, default and menu; other GNOME accounts; connect another.
- `BlockedCard.qml`: The card for an account the admin blocked: its options, and the secret address setup it leads to.
- `ConnectCard.qml`: The connect card: sign in through GNOME Online Accounts (intro, scan, waiting, found, none) and the re-auth wait.
- `IcsSetup.qml`: The secret address (ICS) card: the setup form for a blocked account, or the read only status once active.
- `PanelBody.qml`: The accounts panel's content column: title, the account blocks, the other accounts, and the footer.
- `accounts.js`: Pure rules of the accounts cards: account kinds, the wait signature, the ICS address check and the admin request text.
- `panel-actions.js`: What the accounts panel does on a click: show or hide a calendar, fix an account's state, make one the default, the account menu's actions, the disconnect confirmation, Esc.

<!-- pages:end -->
