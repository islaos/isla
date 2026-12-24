# Session

The Isla login screen (the greeter) and the lock screen, drawn as one card
on the wallpaper in the visual language of `shell/lock/`.

It is a mock for
validation: nothing here is wired to greetd or PAM. The one password it
accepts is `isla`.

## Stories

| Title | Stories |
|---|---|
| `Session/Greeter` | Idle, Typing, Caps lock on, Wrong password, Authenticating, Signing in, Power menu, Restart countdown, Shut down countdown, Multiple users, User picker, Tab focus, Light, Light picker |
| `Session/Lock` | Idle, With media, Quiet, Typing, Caps lock on, Wrong password, Authenticating, Unlocking, Restart countdown, Shut down countdown, Footer focus, Light |
| `Session/Interactive` | Greeter, Greeter many users, Lock |

Stills play from the start of story time. Freeze them on one frame with
`globals=islaTime:X` (the shots use 2.3 for the shake, 1.4 for the check,
2.05 for the card leaving, 3 for a countdown). Dark and light come from the
toolbar; the `Light` stories set it themselves.

`Interactive` keys: type a password and press `Return` (`isla` signs in,
anything else shakes and says so), `Esc` closes the power menu, then
cancels a countdown, then closes the account list, then clears the field,
`Tab` walks the field, the send button, the account button, the layout and
Power (or the three footer buttons on the lock). After a success the card
eases away; "Back to sign in" or "Lock again" starts over.

## What differs between the two screens

| | Greeter | Lock |
|---|---|---|
| Under the clock | date only | date and weather |
| Who | the account; a button that opens a list when there are several | the locked user, no list |
| Field words | "Sign in", "Signing in" | "Unlock", "Unlocking" |
| Footer | keyboard layout, one Power button with a menu | notifications held back, Sleep, Restart, Shut down |
| Extras | none | media group |
| Power | menu, then the 10 s countdown | the 10 s countdown directly |

## Layout

```
session/
  *.stories.jsx   Greeter, Lock, Interactive
  SessionStory    the wrapper (history, scaled desk, caption)
  SessionScreen   wallpaper, card, menu, toast, the end state
  SessionCard     clock, who, the slot (form, list or countdown), footer
  data/           fixtures, the state and its time-derived phases, actions, scripts
  parts/          the pieces (see below)
  session.spec.json
```

## Shared primitives

Built here so the installer mock can reuse them rather than draw its own:

- `parts/PasswordField.jsx`, `parts/FieldLine.jsx`: the field, its ring,
  shake offset, busy state and the line under it (disk passphrase, user
  password).
- `parts/PowerMenu.jsx`: the power items and the countdown card.
- `parts/FooterButton.jsx`, `parts/Wallpaper.jsx`, `parts/ClockBlock.jsx`.

## Spec

`session.spec.json` holds the numbers: card 460 wide, radius 40, padding
32; field 52 high, radius 26; footer buttons 64 x 52; check 0.9 s; shake
0.42 s over `[0, -10, 10, -8, 8, -4, 4, 0]` px; countdown 10 s.

## Known approximations

- The card is a rounded rectangle, not the island's shaped chrome.
- The wallpaper is made of theme-token blobs; the real one is the user's
  picture.
- The card's grow spring uses one parameter set both ways; the QML opens
  and closes with different ones.
- The clock is fixed at 9:41 so every frame is the same.

<!-- pages:start -->

## Small folders

- `data/`: Fixtures, the stories' state, scripted scenes and actions.
- `parts/`: The pieces of the card: clock, password field, account list, power menu and footer.

## Files

- `Greeter.stories.jsx`: Session/Greeter stories: the Isla login screen in every state, one account and several, dark and light.
- `Interactive.stories.jsx`: Session/Interactive stories: both screens live.
- `Lock.stories.jsx`: Session/Lock stories: the lock screen in every state, with its own extras (weather, media, notifications held back, the three power buttons).
- `SessionCard.jsx`: The card both screens share (shell/lock/LockCard.qml, CardChrome.qml): clock, who, the slot (password form, account list or countdown) and the footer.
- `SessionScreen.jsx`: One screen on its desk: the wallpaper, the card, the greeter's power menu, a toast, and what is left once the card has gone.
- `SessionStory.jsx`: The wrapper every session story shares: a history over sessionBase, the screen on its desk scaled to fit, live handlers when interactive, and a caption.

<!-- pages:end -->
