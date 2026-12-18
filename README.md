# Linux Island

A dynamic island for KDE Plasma 6, inspired by
[impasto](https://github.com/andreumassanet/impasto) (Andreu Massanet's
Quickshell shell for Hyprland) and brought to KDE as a Plasma widget.

A black notch in the middle of the panel shows what's
playing: the album art, the lyric line being sung and a waveform that
follows the real audio. Move the pointer onto it and a control center opens
below it.

## Features

**In the panel**

- Album art, synced lyrics from [LRCLIB](https://lrclib.net) and a live
  waveform while music plays. A new song shows its title and artist for a
  few seconds. With nothing playing, the notch shows today's date.
- A running timer right of the clock: its time left in a capsule whose
  outline empties as it runs. Click it to open the timer's controls.
- A thin line along the notch's edge while files copy or download.
- Desktop dots on the left (click or scroll to switch desktop) and a
  24-hour clock on the right.
- Short alerts in the notch in place of KDE's pop-ups: the volume, the
  microphone's mute, a new output device, the brightness keys, what you copy
  (text or a picture), Bluetooth devices connecting (with their battery),
  the charger, the battery going down to 20% and 10%, a saved recording,
  and a timer running out (with KDE's alarm sound; it stays until you
  touch the notch). Over a fullscreen game or video the notch comes up
  just for the alert. With the control center open, only the volume and
  the brightness alert, its sliders included.
- Optional: tint the notch with the album art's colours.
- Optional, experimental: keep the notch above fullscreen games. Hovering it
  there opens a small game panel with the player, the meters and recording.

**In the control center**

- Clock, calendar and weather. Click the big clock for a timer: type the
  minutes (or m:ss) or pick a preset. The weather's place is the one set in
  KDE's Weather Report widget (BBC's hourly forecast for it), else
  [wttr.in](https://wttr.in) guesses it from your IP.
- A media card in the cover's colours (its own for a file without a cover),
  with a seek bar, shuffle and repeat, and arrows to switch between players. A title too long for it slides
  slowly back and forth.
- Wi-Fi and Bluetooth, with panels to pick a network or a device. The
  Wi-Fi list is NetworkManager's own, there at once, with each network's
  signal in four steps (the connected one's on the toggle too); ↻ asks for a fresh scan. A Wi-Fi network without internet gets a "!". Bluetooth lists your
  paired devices, as in KDE, each with its type's icon and a connected one's battery; **Add device** opens KDE's pairing wizard.
- Volume and brightness sliders, with a per-device dropdown. Volume goes up
  to 150%.
- CPU, RAM and GPU meters.
- Screen recording through Spectacle: full screen or one window, with system
  audio and microphone.
- Notification history: one folder per app, each notification in its own
  card. Click one to open it (the chat, the tab) or bring its app forward.
- Coffee mode (the screen stays on, the computer stays awake), a lyrics
  toggle, lock, and a power menu (sleep, log out, restart, shut down).

## Install

```bash
git clone https://github.com/Adiieeee/Linux-Island.git \
    ~/.local/share/plasma/plasmoids/linuxisland
kquitapp6 plasmashell && kstart plasmashell
```

Then right-click a panel → **Add Widgets…** → **Linux Island**. The folder
must be named `linuxisland`, the applet id. To update, run `git pull` in that
folder and restart plasmashell.

### Requirements

Without one of these, its section stays empty and the rest keeps working.

| Section | Uses |
| --- | --- |
| Wi-Fi | NetworkManager (`nmcli`) and Plasma's network applet (plasma-nm) |
| Bluetooth | `bluetoothctl`, and KDE's Bluetooth (bluedevil) for batteries, device icons and pairing |
| Sound, waveform | PipeWire (`wpctl`, `pactl`) and Plasma's audio applet (plasma-pa) |
| Brightness | PowerDevil (part of Plasma); DDC/CI for external monitors |
| GPU meter | `nvidia-smi` |
| Screen recording | `spectacle` |
| Coffee mode | `python3` with PyGObject |
| Lyrics, weather | internet access to `lrclib.net`, and to BBC Weather or `wttr.in` |

## Tips

- **Panel.** Put the island in the middle of a top panel that isn't
  floating, so the notch meets the screen edge: in a panel of its own (no
  background, "fit" width, centred) or between two panel spacers. Plasma's
  spacers can leave it a few pixels off centre; see
  [NOTES.md](NOTES.md#centring-between-panel-spacers).
- **Browser video.** For thumbnails and a working seek bar, install the
  **Plasma Integration** browser extension (plus the
  `plasma-browser-integration` package). In Firefox-based browsers, also set
  `media.hardwaremediakeys.enabled` to `false` in `about:config`, so the
  video doesn't show up twice.
- **Alerts.** So KDE's own volume pop-up doesn't show as well: System
  Settings → Sound → **Configure Volume Controls…** → uncheck everything
  under **Show OSD popups for changes to:**. In the same dialog, **Raise
  maximum volume** lets the volume keys go up to 150%, like the slider.
- **Brightness keys.** PowerDevil always shows KDE's pop-up for its own
  brightness keys, so give the keys to commands instead. System Settings →
  Keyboard → Shortcuts → **Add New → Command or Script…**; any name, and
  this command on one line:

  ```
  qdbus6 org.kde.ScreenBrightness /org/kde/ScreenBrightness org.kde.ScreenBrightness.AdjustBrightnessStepWithContext 0 1 linuxisland
  ```

  Then **Add…** under *Custom shortcuts*, press the key, and **Reassign**
  it from Power Management. One command per key: `0` brightness up, `1`
  down, `2` and `3` the small steps (Shift+). The `1` after it hides KDE's
  pop-up; only changes from `linuxisland` alert (any change while the
  control center is open).
- **Do Not Disturb bell.** To see Plasma's bell in the system tray only
  while Do Not Disturb is on (crossed out): Configure System Tray →
  Entries → Notifications → **Shown when relevant**. The island marks
  notifications read as they come in, so new ones don't bring the bell
  back; a file copy or download in progress still does.
- **WhatsApp.** Notifications from ZapZap show as WhatsApp, and a voice note
  shows its time left and its length in the notch. For WhatsApp's logo too, save it as `contents/local/whatsapp.svg` (git ignores that
  folder: a brand's logo can't ship in the repo).
- **Shortcut.** Right-click the island → **Configure Linux Island…** →
  **Keyboard Shortcuts**. The shortcut turns the notch over games on and off.

## Settings

Right-click the island → **Configure Linux Island…**

- **Island**: language (English or Spanish), 12- or 24-hour big clock, RAM
  used next to its percentage, the player in the notch, the album-art tint,
  the notch over games, synced lyrics, the weather city (empty takes the
  Weather Report widget's place, else your IP), and which alerts show in
  the notch.
- **Colours**: four colours plus the text colour. The greys in between are
  mixed from them.
- **Fonts**: the text and number fonts. Both follow the system font by
  default.

## Development

There's no build step: edit the QML in `contents/ui/` and restart
plasmashell. The widget runs inside plasmashell, so a crash takes the whole
desktop down. Read [CLAUDE.md](CLAUDE.md) (architecture and hard rules) and
[NOTES.md](NOTES.md) (why things are done the way they are) first.

## Credits and license

- Inspiration: [impasto](https://github.com/andreumassanet/impasto) by
  Andreu Massanet.
- Code base: **Nothing Dynamic Island** by Omar, MIT license.
- **Linux Island** by Adiieeee, MIT license. See [`LICENSE`](LICENSE).
- Icon font: Material Symbols Rounded by Google, Apache License 2.0.
