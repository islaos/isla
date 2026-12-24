# Configuration

Everything you choose about Isla from Nix is under `modules.isla`, a Home
Manager option set. Nothing here is needed: without it Isla runs with every
app and the default keys.

## Where to write it

With Home Manager:

```nix
{
  modules.isla = {
    enable = true;
    apps.discord.enable = false;
    keybinds = {
      slack = "SUPER + SHIFT + A";
      capture = [ "SUPER + SHIFT + S" "Print" ];
      ytmusic = null;
    };
    settings = {
      uiScale = 1.1;
      hover = "expand";
    };
  };
}
```

On islaOS, in `/etc/nixos/local.nix`, through your user (here `isla`):

```nix
{
  home-manager.users.isla.modules.isla = {
    apps.spotify.enable = false;
    keybinds.settings = "SUPER + comma";
    settings.textScale = 1.15;
  };
}
```

## Apps

`apps.<name>.enable`, each `true` by default, for `slack`, `whatsapp`,
`discord`, `telegram`, `spotify`, `ytmusic`, `files`, `calendar` and `mail`.

An app turned off is gone: no launcher result, hub button, glance,
notifications, background process, key, desktop entry or link handler, and its
links open in the browser. Its login data stays on disk. Without `files`, the
file dialogs are GTK's and Isla is not the folder handler.

`files` turns off the app, not its helper. Isla Viewer and Capture still use
`isla-files` to trash, copy and page through a folder: it starts when they
first ask and takes no D-Bus name, and Show in folder opens your own file
manager. Google Drive backups already set up keep running on their schedule
(the `isla-drive-backups` timer), since stopping them silently would be worse;
to change them, turn `files` on again.

The Settings app's Apps section turns an app off too. Nix wins: an app off
here shows its switch off and disabled. Turning Files off there only hides the
app; file dialogs and folders still open in it, since those are set by Nix.

## Keys

`keybinds.<action>` is a combination (`"SUPER + SHIFT + A"`), a list of them,
or `null` (or `[ ]`) for no key. An unknown action name fails the evaluation
with the list of valid ones.

|Action|Default|
|---|---|
|`switcherNext`|`ALT + Tab`|
|`switcherPrev`|`ALT + SHIFT + Tab`|
|`overview`|`SUPER + grave`|
|`features`|`SUPER + code:61`, `SUPER + code:97`|
|`files`|`SUPER + E`|
|`capture`|`SUPER + SHIFT + S`, `Print`|
|`screenshotMonitor`|`SHIFT + Print`|
|`screenshotWindow`|`ALT + Print`|
|`pickColor`|`SUPER + SHIFT + P`|
|`textFromRegion`|`SUPER + SHIFT + X`|
|`annotate`|`SUPER + SHIFT + D`|
|`camera`|`SUPER + ALT + C`|
|`launcher`|`Super_L` (a tap of Super)|
|`clipboard`|`SUPER + V`|
|`spotify`|`SUPER + S`|
|`mediaPlay`|`XF86AudioPlay`|
|`mediaPause`|`XF86AudioPause`|
|`mediaNext`|`XF86AudioNext`|
|`mediaPrevious`|`XF86AudioPrev`|
|`volumeUp`|`XF86AudioRaiseVolume`|
|`volumeDown`|`XF86AudioLowerVolume`|
|`volumeMute`|`XF86AudioMute`|
|`micMute`|`XF86AudioMicMute`|
|`control`|`SUPER + C`|
|`clearNotifications`|`SUPER + SHIFT + N`|
|`settings`|`SUPER + SHIFT + comma`|
|`brightnessUp`|`XF86MonBrightnessUp`|
|`brightnessDown`|`XF86MonBrightnessDown`|
|`monitorsOff`|`SUPER + SHIFT + O`|
|`system`|`SUPER + M`|
|`recordRegion`|`SUPER + SHIFT + R`|
|`recordMonitor`|`SUPER + ALT + R`|
|`scratchpad`|`SUPER + N`|
|`whatsapp`|`SUPER + W`|
|`slack`|`SUPER + A`|
|`discord`|`SUPER + G`|
|`telegram`|`SUPER + T`|
|`ytmusic`|`SUPER + Y`|
|`calendar`|`SUPER + SHIFT + C`|
|`joinMeeting`|`SUPER + ALT + J`|
|`mail`|`SUPER + SHIFT + M`|
|`wallhaven`|`SUPER + ALT + W`|
|`panel`|`SUPER + I`|
|`demo`|`SUPER + ALT + P`|
|`glancePrev`|`SUPER + ALT + bracketleft`|
|`glanceNext`|`SUPER + ALT + bracketright`|
|`glanceOpen`|`SUPER + ALT + down`|
|`glanceDismiss`|`SUPER + ALT + up`|
|`glanceHome`|`SUPER + ALT + home`|
|`glanceDetach`|`SUPER + ALT + B`|
|`glanceJump1` to `glanceJump9`|`SUPER + ALT + 1` to `9`|
|`uiScaleIn`|`SUPER + ALT + equal`|
|`uiScaleOut`|`SUPER + ALT + minus`|
|`uiScaleReset`|`SUPER + ALT + 0`|
|`restart`|`CTRL + ALT + BackSpace`|
|`theme`|`SUPER + SHIFT + T`|
|`wallpaper`|`SUPER + SHIFT + W`|
|`lock`|`SUPER + L`|

`theme` needs `palette.enable`, `wallpaper` needs `wallpaper.enable` and
`lock` needs `lock.enable` (all on by default). The window switcher commits
when its modifier is released, so each `switcherNext` and `switcherPrev` key
needs exactly one of `ALT`, `SUPER` or `CTRL`, plus `SHIFT` if you like.

### islaOS's base keys

`islaos.keybinds`, a NixOS option of the same shape (not under
`modules.isla`):

```nix
{
  islaos.keybinds = {
    terminal = "SUPER + SHIFT + Return";
    browser = null;
  };
}
```

|Action|Default|
|---|---|
|`terminal`|`SUPER + Return`|
|`close`|`SUPER + Q`|
|`browser`|`SUPER + B`|
|`fullscreen`|`SUPER + F`|
|`float`|`SUPER + ALT + V`|
|`focusLeft`|`SUPER + left`|
|`focusRight`|`SUPER + right`|
|`focusUp`|`SUPER + up`|
|`focusDown`|`SUPER + down`|
|`windowDrag`|`SUPER + mouse:272`|
|`windowResize`|`SUPER + mouse:273`|
|`workspace1` to `workspace9`|`SUPER + 1` to `9`|
|`moveToWorkspace1` to `moveToWorkspace9`|`SUPER + SHIFT + 1` to `9`|

`browser` runs `modules.isla.browser.command`.

## Settings

`settings` takes the keys of the island's saved state
(`shell/services/state/IslaSettings.qml`). The value wins over what was chosen
in the island and is never written over it, so removing the option brings your
own choice back. An unknown key, or a value of the wrong type, fails the
evaluation.

Island settings, Appearance, the wallpaper's playback rows, Mail, Keyboard,
Privacy and Capture's menus say a key is set here and take no input. The rest
(the wallpaper picker, Control center tiles such as Dark mode and Do Not
Disturb, the hub's and pill's menus and edit mode, Files' view options, zoom
keys, the floating camera, VPN choices) take the click and snap back without a
word. Runtime state
(the `*Running` keys, `gameRestore`, `guideSeen`, `calendarSetUp`) and
`appsOff` cannot be set.

## Other options

|Option|Default|What it is|
|---|---|---|
|`ocr.languages`|`[ "por" "eng" ]`|Tesseract's languages for Text from a region, the first preferred|
|`browser.command`, `.name`, `.icon`|`google-chrome-stable`, `Chrome`, `google-chrome`|The browser for links and files Isla does not take (islaOS: Firefox)|
|`iconStyle`|`tile`|The Isla icon theme: `tile`, `mono` or `color`|
|`palette.enable`, `wallpaper.enable`, `lock.enable`, `polkit.enable`, `clipboardPersist`, `bluetooth.defaultAgent`|`true`|The parts of the shell a host can turn off|
|`nixos.switchCommand`|`null`|The NixOS card's Switch|
|`plugins`|`{ }`|Plugins to install ([plugins](plugins))|
