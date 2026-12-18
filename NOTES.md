# Developer notes

Why things are done the way they are, and the bugs and crashes found so far.
The hard rules (each one crashed plasmashell or caused a real bug) are in
[CLAUDE.md](CLAUDE.md). The long design log these notes come from is in the
git history (`git show a3b9bd4:README.md`).

## Centring between panel spacers

In a full-width panel with an expanding spacer on each side, Plasma's spacer
(`org.kde.plasma.panelspacer`) sizes itself to centre what's between the
two, but its formula has three flaws:

- **It counts the panel layout's own `Repeater`**, a visible 0 px child last
  in order, as one more widget on the right. With an 18 px spacing that
  pushed the island 8 px right.
- **It ignores `Layout` margins** (Panel Colorizer puts its widget margins
  there).
- **It uses the containment's width, not the layout's**: 1–2 px.

To cancel the phantom spacing, give the widgets right of the right spacer a
total margin smaller than the spacing (Panel Colorizer: Global Overrides).
Only the total counts. Qt shrinks both spacers, the left one by about 60 %
of the extra, so a margin moves the island by about 0.6 of its width. Total
margin that centres it, per Panel Colorizer spacing:

| Spacing | 4 | 6 | 8 | 10 | 12 | 14 | 18 |
|---|---|---|---|---|---|---|---|
| Right-hand margin total | 2 | 3 | 5 | 6 | 8 | 9 | 12 |

Give every auto-loaded Panel Colorizer preset the same spacing, since the
margins are global. Panel Colorizer also paints a white capsule around
widgets; the island is on its `blacklistedWidgets` in both presets (loading
a preset overwrites the blacklist). To check positions (23 is the panel id):

```bash
busctl --user call org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell evaluateScript s 'var p = panels().filter(function (x) { return x.id == 23; })[0]; print(p.widgets().map(function (w) { var g = w.geometry; return w.type + " x " + g.x + " w " + g.width + " centre " + (g.x + g.width / 2); }).join("\n"));'
```

## Why a popup and not an island that grows in place

`Island.qml` (unused) grows its own surface, as on Hyprland. It works
outside Plasma but not in a panel: the panel reserves its full height and
pushes windows down (`windowsgobelow` doesn't exist in Plasma 6), centres the
widget vertically, and paints its background even with `backgroundHints = 4`.
Width alone does work (`lengthMode = "fit"`, a string, not `1`).

## The popup

- **It always has a frame**, even with `NoBackground`: Plasma's dialog
  background, as wide as the theme's margins (12 px with Ant-Dark).
  `ExpandedPanel` reads the window's `topPadding`, `leftPadding`… by name
  and reaches into the frame, leaving `Theme.popupRing` (4 px). The island
  can't be rounder than the frame's corners, so the author's Ant-Dark
  `dialogs/background.svg` was edited to radius 24 corners (original kept as
  `.orig`). After editing a theme SVG, stop plasmashell and delete
  `~/.cache/ksvg-elements` and `~/.cache/plasma_theme_<theme>.kcache`. With
  another theme, change `Theme.islandCorner` / `islandCornerPull`.
- **Plasma remembers its size** (`popupHeight`/`popupWidth`) and that wins
  over a new `implicitHeight`. `ExpandedPanel` nudges its height by 1 px for
  50 ms each time the popup shows, so Plasma applies the real height.
- **The height must not depend on data that arrives late.** The brightness
  row exists only once PowerDevil answers; a stored height from before cut
  the bottom off. `SliderCard` shows a disabled stand-in row until then.
- **Don't resize it for an animation.** Each resize of Plasma's popup costs a
  frame (measured in plasmashell: resizing per animation frame made a third
  of the frames late). The dropdowns float over the cards instead. When the
  height does change: every `implicitHeight` change reaches Plasma, even one
  undone in the same instant; a `Column` updates its height a frame late;
  and Plasma applies min, preferred and max one by one, so `main.qml` sets
  them in an order that keeps min ≤ max.
- **Glass (branch experiment-ui2).** The island's fill is translucent
  (`Theme.islandFill`), so the desktop shows through, blurred by KWin
  behind Plasma's popup; nothing is blurred in the applet (hard rule 3).
  Plasma's frame is still painted under the whole popup (Ant-Dark's
  `dialogs/background.svg`: #192124 at 70 %), so at most about 30 % of the
  desktop shows, tinted by it. A 1 px specular rim (`Theme.rim*`) runs
  round the edge: a band between `islandPath(0)` and `islandPath(1)`,
  odd-even filled with a vertical gradient (a stroke is centred on the
  path, half of it would fall outside). The cards use translucent white
  (`fillAlt`/`High`/`Top`); the dropdowns and the panels' sheets stay
  opaque, since they cover what's under them. An earlier take on
  `notch-experiment` came with other macOS changes and was rejected as a
  whole (2026-12-08).
- **Sentence case (experiment-ui2).** Every text in the control center
  starts with a capital and goes on in lower case, as macOS writes it;
  only acronyms (CPU, FPS) and names as given (an SSID, a monitor's model)
  stay in capitals. The dictionary's keys are still in capitals, only the
  values changed. Text from outside goes through `Cfg.capFirst`: Spanish
  day and month names come lowercase from the locale, the weather in
  title case from the BBC. `Theme.labelSpacing` is 0, since tracking made
  for capitals looked loose on lower case. In lower case the labels also
  looked thin and small at 10–11 px and regular weight, so they have
  their own sizes, 13–14 px (`Theme.labelSize*`; the notch shares the
  `label*` sizes, other text `body*`), at `Theme.labelWeight`, Medium.
  Bold, as the panel clock, was too heavy on the Wi-Fi/Bluetooth tiles,
  and DemiBold still a little; the numbers (clock, percentages) stay Bold.
  The tiles' titles and the header's date are at `labelSize`, the size of
  Sound and Brightness, as the user asked (14 px stood out too much);
  CPU, RAM and GPU a step under it (`bodySmall`), too big next to the bars.
  "Coffee Mode" keeps its capital M: the user reads it as a name.
- **The recording view looks like the notifications'.** White sheet edge,
  no divider under the header, the same filled round close button, the
  title at `labelSize`, and the toggles', pills' and buttons' text at
  the labels' size and weight. Its pills rest at `Qt.alpha(fg, 0)`, not
  `"transparent"` (hard rule 6).
- **Every panel's sheet is edged in white** (the user's choice, one panel
  at a time and then all of them). The grey edge, `Theme.overlayEdge`,
  is gone, and with it the per-panel switch that kept the colour while
  the sheet faded out.
- **Plasma's "applet is open" line** under the panel is hidden by setting
  `expandedFeedback` invisible up the parent chain. If a Plasma update
  renames it, the line just comes back.

## Hover to open and close

- It closes 50 ms after the pointer leaves both the notch and the popup; 0
  would close it on the way in, since the notch's leave comes before the
  popup's enter. The popup's `HoverHandler` is on the root with the frame's
  padding as `margin`: a hover-enabled `MouseArea` blocks hover for items
  under it, not for its parents.
- KWin activates every window it shows, and `Qt.WindowDoesNotAcceptFocus`
  doesn't stop it. So `main.qml` remembers the active window when the
  pointer enters the notch and activates it again if the popup becomes
  active within 500 ms; a later click into the popup keeps the keyboard.
  `hideOnWindowDeactivate` is off for this.
- Every opening starts fresh: once the popup is hidden, `ExpandedPanel`
  closes the overlay and `SliderCard.reset()` the SOUND/BRIGHTNESS
  dropdowns. Their own state outlives the hide, so they came back open.
  `reset()` turns their animations off until the next click on a label, or
  a reopen within 280 ms caught them still closing.

## Media

- **Which player.** Plasma's MPRIS model has a multiplexer row next to one
  row per player; when the player rows came first, `currentIndex` stuck to
  one of them. `Media` reads the multiplexer's player directly, and with
  several playing `Media.pick()` ranks Spotify, then a browser, then the
  rest. Only players with a track count for the card's arrows.
- **Seeking.** Plasma's MPRIS has only a relative `Seek(µs)`, so the target
  is measured against the extrapolated position.
- **Browsers.** Zen's own MPRIS player gives no length on some videos, and
  none at all after a seek, so without a length the bar is disabled. Firefox
  sends no `mpris:artUrl`, so no thumbnail; without art the app's icon shows.
  The Plasma Integration extension fixes both.
- **Google Drive** sends no song info: the title is the viewer frame's
  ("Pelihat" in Indonesian, "Viewer"), the tab's title is the folder, and
  the album is the origin. `Media.title()` shows "Drive Audio Player"
  instead, and `Lyrics` skips the lookup. The file name exists only in
  Drive's page.
- **ZapZap** (WhatsApp) registers an MPRIS player (`chromium.instance…`,
  identity "ZapZap", no desktop entry) whose title stays empty: a voice
  note made the notch show ♫ in place of the date. Now any ZapZap player
  counts as a voice note (`Media.isWhatsApp`, through `Notifs.aliases`):
  WhatsApp's logo as the art, "−left / length" in the middle (`VoiceTime`,
  also with the lyrics off), and first in `Media.pick()`, over music that
  plays on. Measured with the same web engine: length, position and rate
  (1×, 2×) are right, it reports `Stopped` when the note ends, and a 4 s
  clip registers no player at all, so a very short note can't show. Any
  other player with no title (`CompactPill.untitled`) keeps the date.
- **The time on show** comes from `PlayClock`, shared by the media card and
  `VoiceTime`: the last reported position plus the time since, stepped on
  at each whole second.
- **No cover.** The card was plain grey; it takes one of `Theme.bareTones`
  by a hash of the title (`Media.tonesFor`), and the notch's art circle the
  first two as a gradient behind the note; or WhatsApp's greens for a
  voice note (read from the logo, they'd be half white). `CoverTones`
  waits `Theme.coverWait` first: a browser sends the title before the
  picture, and a colour set would flash by on every video.
- **All three colours at once.** The card's blobs were 1.4 times its width
  and started near its middle, so the top one hid the other two and the
  card was one colour for its first ~10 s. Each now keeps to its own part
  (left, right, middle), and the top one is narrower.
- **A browser video shows a play tile** (`NoteGlyph` kind `"video"`, a
  rounded rectangle with the triangle cut out, white like the notes)
  wherever a song would show ♪, ♫ or nothing: a video without lyrics isn't
  "a song without lyrics". It showed the short date until 2026-12; the
  user didn't like a date there. Drive's audio player is a browser too but
  plays a song, so it gets ♫.
- **Any other player than Spotify shows a play disc** (kind `"player"`) in
  the same places: Haruna, VLC and the like play films as well as songs, and
  MPRIS doesn't say which. Tagged songs still get their lyric lines.
- **Previous / next** are disabled until the player reports the new track
  (0.4–1.5 s; YouTube via Plasma Integration takes ~0.9 s), and greyed out
  when `canGoPrevious`/`canGoNext` is false (YouTube outside a playlist).
  Except a previous that restarts the song (Spotify, past its first
  seconds): the title stays, so the buttons stayed grey the full 1.5 s and
  the second press, the one that goes back a song, was lost. Spotify sends
  no signal for the restart (no `Seeked`, no `PropertiesChanged`; Position
  reads 0 ~55 ms later), so during a skip back the card asks for the
  position every 100 ms (`restartPoll`) and ends the skip once it jumped
  back on the same track. Not for a browser (YouTube), which keeps the
  full wait: it may zero the position before the next video's title
  arrives.
- **Raise.** On Wayland a browser can't bring its own window forward, so
  after MPRIS `Raise` the card activates the player's window through
  `TaskManager.TasksModel.requestActivate`.
- **Plasma keeps the popup's items after it closes**, and their Timers keep
  running. The card's 1 s position refresh asked the player over DBus every
  second with the popup closed (23 calls in 20 s, with the lyrics' resync).
  It runs only while the card is `shown` (its window up and the card
  visible in it). `Lyrics` doesn't need it: lines start on their own
  single-shot timer, and its 5 s resync only corrects drift.
- **The elapsed time steps on the song's own seconds.** Shown as each
  position answer came in, it stepped whenever one arrived, and with two
  askers (the card every second, the lyrics every 5 s) every fifth second
  was 880 ms and the next 1120 ms (measured). The card now keeps its own
  playhead (base + time since × rate, as `Lyrics`), shows `shownPos`, and
  a single-shot timer steps it just past each whole second. An answer only
  rebases the playhead; it shows at once only for a jump over 1 s (a seek)
  or while paused. The progress bar follows `shownPos` too.

## The media card's colours

- Blobs are radial gradients, one `ShapePath` each over the card's own
  rounded outline (as the notch's tint), so they stay inside its corners
  with no clip or mask. They were `Canvas` circles under a rectangular clip,
  with the corners painted over in the island's colour, which shows as dark
  squares on the glass (experiment-ui2). Blur (`MultiEffect`,
  `layer.enabled`) crashes plasmashell, and stacked circles showed rings.
  Opacity curve `1 - e^(-1.15·(1-t²))`. Blobs are 0.8× the card's width
  (the top one 0.6×), move by their centre (invisible `Mancha` items carry it). Type the
  `Blob`'s `mancha` as `Item`: as the inline component `Mancha` the
  assignment fails at run time.
- **The blobs swing by a phase, not by an animation on x/y.** Each
  `Mancha`'s x and y are bound to `faseX`/`faseY` (0 → 1, looping) as
  `(1 - cos 2πt) / 2` between `desde` and `hasta`, the same InOutSine
  there and back. `SequentialAnimation on x` took its start from a stale
  x: the moment the popup first showed, every blob jumped to the card's
  top left corner and took its 10–20 s swing to come back (logged
  offscreen), so a new song's card was grey on the right for that long.
- **The whole card is in the cover's colours.** Under the blobs, the
  cover's main colour (`tonos[0]`) washes the whole card at
  `washAlpha`; the blobs alone left grey wherever none was as they drift.
  Tones change with a `durLong` fade.
- Colours come from `ImageColors.palette` (real colours by area), not
  `highlight` or `average`, worked out by `CoverTones`. `ImageColors`
  needs the loaded `Image`, not a URL, and a cover already in Qt's cache
  never changes `status`, so `onSourceChanged` calls `update()` through
  `Qt.callLater`.
- **Only in a window on screen.** `ImageColors` grabs the `Image`, and in
  a hidden window it gives up and keeps Kirigami's fallback colour
  (tested offscreen: no palette in a hidden window, three colours in a
  shown one). The card worked its colours out in the popup, so a song
  that started with it closed left the card grey until it had been open
  a while. Both `CoverTones` (the card's, published as `Media.cardTones`,
  and the notch tint's) live in `CompactPill`, in the panel's window,
  which is always up.
- **The last colours stay until the next cover's are ready.** While a new
  cover downloads, `ImageColors` has an empty palette and its fallback
  dominant, Breeze blue #2980b9: computed straight from it, the card
  flashed a dull grey-blue for that second. `CoverTones.tones` is now set
  only from a non-empty palette of a loaded image (`take()`).
- Animations keep running in a hidden window (~144 updates a second), so
  the blobs use `paused` while the popup is hidden. Not `running: false`,
  which restarts them, and `paused` is ignored on a stopped animation.
- A title too long for the card slides back and forth (`MarqueeText` with
  `loop`, `Theme.marqueeSpeed` px/s, resting `marqueeLoopHold` at each
  end). It uses `running`, not `paused`, so each time the popup opens the
  title starts from its beginning; it's off in the game panel (`still`),
  like the blobs.

## Lyrics

- From LRCLIB by XHR (never through a shell): `/api/get`, then
  `/api/search`, then a search with version notes stripped from the title.
  A result counts only with synced lines and a duration within 3 s.
- A player with no artist isn't looked up (a video file in Haruna, Google
  Drive), and HTTP 400 counts as an answer. LRCLIB replies 400 to an empty
  artist and to a length over an hour; taken for a busy server, it was asked
  again every 20 s for as long as the file played, the file's name in each
  request, and the notch's middle stayed blank.
- Only HTTP 200, 404 and 400 are answers. 503/429 and network errors retry after
  2, 5, 10, then every 20 s. The last 30 answers are cached.
- No polling: the playhead is extrapolated from the last MPRIS position and
  one single-shot timer is set for the next change, with a re-sync every
  5 s. A paused player sends no `positionChanged`, so a new song starts from
  the last known position, not 0.
- A line shows 0.3 s early, gaps of 4 s or more show ♪, a line counts as
  over 10 s after it starts (6 s for the last). Long lines slide once
  (`MarqueeText`). The notes are vector paths (`NoteGlyph`) because ♪ and ♫
  look different in every font. Its play tile is wound against the
  rectangle, so the winding rule leaves the triangle empty. At 9 px only a
  solid tile read clearly; outlined ones (Material's `smart_display`)
  went thin and blurry.

## Waveform

- The level comes from plasma-pa's `VolumeMonitor` on the default sink, the
  meter Plasma's audio applet uses; its target is `null` while not playing,
  which closes the stream. `DataSource` only returns output once a command
  exits, so cava or a helper would mean spawning processes many times a
  second.
- Each output gets a new `VolumeMonitor` (an `Instantiator` over the default
  sink). One monitor moved from sink to sink keeps a "destroyed" connection
  to every sink it ever had, and any of them clears the current target
  (plasma-pa 6.8.4, `setTarget`): after a headset dropped or reconnected the
  bars could stay still until the next pause.
- Height is loudness (short average against the recent peak, so quiet
  masters aren't small) plus motion (±3 dB around that average). A fixed dB
  scale and a scale relative to the peak both failed: songs are mastered
  10 dB apart, and loud pop sat near the top 97 % of the time.
- PipeWire leaves monitor ports at full level, so the volume slider doesn't
  shrink the bars.
- No QML animation on the bars while live. A 70 ms `Behavior` per sample
  (samples come every ~42 ms) always had one running, and any running
  animation makes Qt redraw the whole panel at the display's rate: on the
  144 Hz screen plasmashell went from 0.3 % to 12.9 % of a core and KWin
  from 1.3 % to 6.9 % while music played. A 33 ms `Timer` eases the bars
  toward the samples instead (at most 30 frames a second, fewer when the
  rounded heights don't change) and stops once they've caught up. With
  no easing at all (~24 fps) the two were 4.1 % and 2.7 %; the user
  picked 30 fps for smoothness. The settle to rest when playback stops is
  still a `Behavior`; its reset goes through `Qt.callLater`, because the
  `Behavior`'s `enabled` can update after `onLiveChanged` runs (the bars
  then dropped at once).

## Alerts in the notch

- `Alerts` holds one alert; `CompactPill` shows it in the middle (mode
  `"alert"`, before every other mode) and `AlertView` draws it. Every
  source is a live signal from Plasma's own models; nothing polls. A
  level's bar fills the notch's middle; a line (icon, text and maybe a
  number) is centred as one group, elided only when it's wider than the
  middle. It used to start at the left edge, so a short one sat off to
  one side.
- KDE's OSD can't be hidden from a widget: plasmashell draws it whenever a
  component calls `org.kde.osdService`. Volume: plasma-pa has its own
  switches (Sound → Configure Volume Controls…). Brightness: PowerDevil
  has none, see below.
- `armed` turns on `Theme.alertArmDelay` after start: the models report
  their first values then, which aren't changes. `paused` (the control
  center is open) drops every alert but the volume and the brightness
  (`isLevel`), which the user wants in the notch there too, from the keys
  or the sliders. Opening it hides an alert on show unless it's one of
  those. The brightness then takes any context: the slider calls
  PowerDevil with its own, and nothing dims a screen in use.
- A new default output reports its own volume as it comes in, which
  replaced the alert naming it. The volume stays quiet for
  `Theme.alertQuietMs` after `PreferredDevice.sink` changes.
- The microphone alerts on mute only: WebRTC's automatic gain control (a
  call in Chrome) moves the input's level all the time.
- **Brightness.** PowerDevil's keys always call the OSD (no setting), so
  the README gives the keys to `AdjustBrightnessStepWithContext(step, 1,
  "linuxisland")`: flag 1 skips `osdService.screenBrightnessChanged`
  (checked with `dbus-monitor`; flag 0 calls it), step 0/1/2/3 = up, down,
  small up, small down. `BrightnessChanged` carries that context, so only
  those keys alert, not idle dimming or the sliders. Read with
  `SignalWatcher` (`org.kde.plasma.workspace.dbus`): it calls
  `dbus<Signal>(…)` on itself, strings wrapped as `{value}`.
- **Clipboard.** Klipper's `HistoryModel` (`org.kde.plasma.private.clipboard`)
  is shared inside plasmashell with the clipboard applet; `currentText`
  changes with each new copy, and row 0 gives the text (`DisplayRole`) or
  a picture's URL (`DecorationRole`). Item types: 2 text, 4 image, 8 URL.
  It's only made inside plasmashell (`Qt.application.name`): in the `qml`
  tool it starts a second Klipper, which crashed offscreen (X11 call in
  `SystemClipboard`) and could write to the same history database.
- **Over fullscreen.** The floating notch (`gameNotch`, layer-shell
  Overlay) also shows while `Alerts.showing` when "Keep the notch over
  games" is off (`alertOnly`). Then it has `Qt.WindowTransparentForInput`,
  so the game keeps every click, `openFromNotch()` ignores it, and the
  pill fades out (`alertFade` keeps the window up for the fade).
- Offscreen tests draw `Kirigami.ShadowedImage` as a white box; a plain
  `Image` draws fine there. In plasmashell both work.

## Timer

- `Countdown` counts from `endsAt` (`Date.now()`), not by adding up ticks:
  no drift, and a suspend in between ends it as soon as the machine
  wakes. One single-shot `Timer` per whole second shown (as `Lyrics` does
  per line); nothing ticks while no timer runs. Not kept across a
  plasmashell restart.
- On the panel, `TimerPill` (the time left, m:ss, in a capsule whose
  outline is the progress, emptying clockwise from the top like a clock's
  hand) sits right of the island's clock, outside the notch, so the
  waveform stays. `CompactPill.rightWidth` counts it, and since both sides
  are as wide as the wider one, the left side grows with it and the notch
  stays centred. Its width is the digits all zeros. It steps with the
  countdown, once a second, unanimated: a running animation redraws the
  panel at the display's rate. The control center's `TimerRing` eases
  instead (only while it's open). Not on the floating notch over a game
  (no clock there); the "done" alert still shows.
- The capsule grows or shrinks with the bar as the clock does
  (`ratio`, `CompactPill.sizeRatio`), its digits the clock's size. It was
  fixed at 20 px with 12 px digits, so on a 30 px bar its digits were
  bigger than the clock's 11.
- A click on the capsule opens the control center straight on the timer's
  panel (`openTimer()` in main.qml). Its `MouseArea` covers the bar's
  height, not only the thin capsule. The close timer counts the pointer on
  the capsule as on the notch (`timerHovered`): `hoverCloseDelay` is 50 ms,
  so without it the popup closed again right after the click. The popup
  is made on its first opening, so `openOverlay` waits a tick
  (`Qt.callLater`) when it isn't there yet.
- Tried and dropped by the user: a ring in the waveform's place, the
  notch's own edge as the progress, and the capsule inside the notch
  (in the waveform's place, the notch widened on both sides to keep the
  lyric centred).
- **The notch's white outline** came out of that edge experiment and
  stayed for a while; the user later asked for it gone (2026-12-08), so
  the notch is plain black again. Its `edge(f)` (SVG path data half a
  line width inside the outline, `f` of each side from the bottom's
  middle, one path from end to end since two runs left a seam at the
  middle) is in git history (`1db32a3`) if it's ever wanted back.
- Running out: `Exec.run` plays Ocean's `alarm-clock-elapsed.oga` with
  `pw-play` (paplay as fallback), even in Do Not Disturb, and `Alerts`
  shows `"timer"` with `ms` 0, which has no hide timer. It goes when the
  notch is entered (`CompactPill` calls `Alerts.dismissTimer()`; the
  panel's notch opens the control center, whose `paused` clears it too).
  An alert in between shows for its time, then `hide()` brings the
  timer's back (`timerRinging`). Ran out with the control center open:
  only the sound.
- Over a fullscreen game with `alertOnly`, the floating notch lets the
  pointer through, so it can't be touched: main.qml dismisses the timer's
  alert there after `Theme.alertOverGameMs`.
- Offscreen tests of it: put a stub `pw-play` first in `PATH`, or the
  alarm really rings.
- **Typing the time** (`TimerPanel`): the digits are a `TextInput` that
  takes minutes or `m:ss` (`Countdown.parse`, up to 99:59; no dot, "1.5"
  read as 1:05 surprised). Until it has focus, a `MouseArea` over it takes
  the first click and selects everything, so typing replaces the time.
  While it has focus, `ExpandedPanel.typing` keeps the control center
  open, so every other button (−, +, a preset, Start) drops its focus.
  Start and Enter read what was typed; Esc and an unreadable time put the
  field back. `qmltestrunner` drives it offscreen (`mouseClick`,
  `keyClick`).

## Copy and download progress

- `Jobs` is a second `NM.Notifications` with `showNotifications: false`,
  `showJobs: true`: Plasma's job tracker, which Dolphin (KIO) and the
  browser (Plasma Integration) report to. Its `jobsPercentage` already
  merges every running job; `activeJobsCount` says whether any runs.
  Nothing polls.
- `JobLine` draws it along the notch's edge between its round corners,
  `Theme.jobLineInset` in (on top for a bottom panel). When the last job
  ends it runs to full, holds `Theme.jobDoneHold`, then fades; no alert.
  The fill only eases while fully shown, so a new job's line doesn't
  start by shrinking from the last one's full width.
- Can't be tested with real jobs outside plasmashell: the job server's
  DBus name belongs to plasmashell, so a model in the `qml` tool never
  gets any. Offscreen, set `JobLine.running`/`fraction` by hand.

## Notifications

- Plasma removes a notification from its history when the app closes it
  (chat apps do, once read), so `Notifs` keeps its own copy (up to 100, in
  memory). Formatted bodies arrive as XHTML starting with `<?xml`; the copy
  strips them to plain text.
- **ZapZap shows as WhatsApp** (`Notifs.aliases`, matched on the desktop
  entry `com.rtosta.zapzap` or the app's name). WhatsApp's logo isn't in
  the repo: it's Meta's trademark and artwork, which an MIT repo can't
  license. It's read from `contents/local/whatsapp.svg`, which git
  ignores; without it the panel shows ZapZap's own icon (the icon is drawn
  twice, the app's icon showing when the logo's `status` is `Error`).
- ZapZap saves each chat's photo, already round, as
  `~/.local/share/ZapZap/tmp/<chat name>.png` and sends that path as the
  notification's icon. One file per chat, overwritten, never deleted.
- **Pictures sent as pixels** (`ImageRole`, a QImage) live in
  `Notifs.images` by id, beside the history (a ListModel can't hold one),
  and the panel reads them with `Notifs.imageOf(nid)`. Every other way
  lost the QImage: through `groups` (a Repeater model) it came out
  `undefined`, and `Notifs.images[nid]` read from another component, or a
  map assigned from outside the singleton, an invalid QVariant (truthy, so
  `!!image` can't tell). `KQCA.QImageItem` (what Plasma's notifications
  use) draws it and its `null` says when it's empty; most notifications
  send an empty one. Tested with a stand-in singleton, not in a panel
  harness, which can only write from outside.
- **Clicking a notification** runs Plasma's default action for it
  (`invokeDefaultAction`, what a click on Plasma's pop-up does) while
  Plasma still has it and the app offered one: ZapZap opens that chat.
  Chat apps close their notifications once read, and the island's copy
  outlives them; then there's nothing to run, and main.qml only brings
  the app's window forward (`Windows.pick`, after `Theme.raiseDelay`, as
  on Wayland the app can't raise itself), or starts it with `kstart
  --application` when it has no window. That entry comes from the
  notification, which any app can send, so only a plain desktop file
  name (`[A-Za-z0-9._-]`) goes into the command.
- **Mute is Plasma's Do Not Disturb.** Writing `NM.Server.inhibited` only
  changes what Plasma announces to apps over DBus: its pop-ups filter on
  `Settings.notificationsInhibitedUntil` (Plasma's `Globals.qml`) and kept
  showing. `toggleMute()` does what Plasma's DND button does: set that date
  a year ahead (or `undefined` plus `revokeApplicationInhibitions()`) on an
  `NM.Settings` and `save()`; Plasma's own copy reloads `plasmanotifyrc`
  through `KConfigWatcher`. `muted` reads `Server.inhibited`, which Plasma
  sets from its result. Checked from a separate `qml` process: `busctl
  --user get-property org.freedesktop.Notifications
  /org/freedesktop/Notifications org.freedesktop.Notifications Inhibited`
  turns true and back.
- **The tray bell only for Do Not Disturb.** Plasma's notifications entry
  is "relevant" (`effectiveStatus`) with Do Not Disturb, but also with
  unread notifications, running jobs or dismissed resident ones. Unread
  means created or updated after `lastRead`, which only Plasma's popup
  resets (on close). `lastRead` lives on the shared source model
  (`NotificationsModel::createNotificationsModel()`, a static weak_ptr), so
  `Notifs.markRead()` sets it to now from the island's model on every row
  added or changed, and Plasma's applet recounts (checked from a separate
  `qml` process: the other model gets `lastReadChanged`). On an ungrouped
  model it emits no row signals, so the handlers don't loop. Jobs still
  show the bell.
- Layers of a notification's picture: the pixels, else its icon or file
  (ZapZap's photo), else the app's icon (`status === Error` on the one
  above), else a bell.

## Recording (Spectacle)

- The mode is the short letter (`--record=s`, `w`). To stop, request the same
  recording again with the same `--output`, guarded by `pgrep -x spectacle`;
  SIGINT, SIGTERM or DBus `quit` leave a corrupt mp4 or no file.
- Sound has no command-line flag: `Recorder.start()` writes
  `videoRecordSystemAudio` / `videoRecordMicrophone` to `spectaclerc` with
  `kwriteconfig6` first. A Spectacle window already open ignores them.
- Spectacle is launched through `Recorder`'s own `DataSource`, ending with
  `pgrep -x spectacle`, so the island notices when it exits on its own (it
  sometimes fails to start, for no visible reason).
- The folder picker is `kdialog`, a separate process; a Qt dialog from the
  popup loses its parent window.

## Coffee mode

- A logind inhibitor (`systemd-inhibit`) doesn't stop PowerDevil dimming the
  screen, and KDE drops an inhibition when the DBus connection that asked for
  it closes, so `coffee.py` holds three of them for as long as it runs.
- `pkill -f coffee.py` killed the `sh -c` running it, whose command line
  contains the same name; match `^python3 <full path>` instead.
- To check (allow ~5 s, PowerDevil delays new inhibitions):

  ```bash
  busctl --user get-property org.kde.Solid.PowerManagement \
    /org/kde/Solid/PowerManagement/PolicyAgent \
    org.kde.Solid.PowerManagement.PolicyAgent ActiveInhibitions
  ```

## Wi-Fi list

- **The networks come from plasma-nm, live.** `WifiList.qml` holds
  `org.kde.plasma.networkmanagement`'s `NetworkModel`, the model KDE's own
  network applet lists. `ConnPanel` loads it only in Wi-Fi mode, by file
  name, so the model exists only while that panel is open; without
  plasma-nm the list stays empty and the rest of the panel works. The
  model is filled the moment it's created (from NetworkManager's own list,
  over DBus) and follows NetworkManager's changes, so nothing is polled.
- **Nothing here scans.** The list used to come from `nmcli device wifi
  list` every 8 s. By default that asks for a scan and waits for it
  (3.3 s, measured) whenever NetworkManager's list is over 30 s old, which
  was nearly always: the "Searching…" on every opening. NetworkManager
  scans on its own, about every 2 min while connected, so its list is at
  most that old. KDE's applet scans on opening and every 10 s while open;
  the island doesn't.
- **On a scan NetworkManager may drop every network it isn't connected
  to and add them back about 2 s later** (seen with wpa_supplicant: 34
  rows to 9 and back). It also drops networks it hasn't seen in a while.
  Listed as is, the panel would blink empty, so a network that leaves the
  model stays listed for `graceMs` (10 s), as it was but not in use. A
  burst of changes makes one rebuild (150 ms), and the cards are only
  rebuilt when the list's JSON changed.
- **The refresh button is the island's only scan** (`WifiList.scan()`,
  the Handler's `requestScan`). It turns from the click until the scan's
  networks come in as a burst of new rows (600 ms after the last), or 8 s
  for a scan that finds nothing new. The Handler's `scanning` is no help:
  it's true only while the request is sent. The Handler holds back a
  request made within 10 s of the last scan and sends it later. With the
  list empty, "Searching…" shows only during such a scan, otherwise "No
  networks found".
- **Each network's signal is lit arcs over the dim full arcs**
  (`Theme.signalBars`, glyphs `Icons.wifiSteps`, rest at
  `Theme.signalRestAlpha`), in the panel and on the control center's
  toggle: none lit under 20 %, then
  the dot, the dot and one arc, and all from 80 %. 20 and 80 are where
  KDE's tray has its weakest and strongest steps, read off the model's
  `ConnectionIcon` (`network-wireless-20` … `-100`, changing at
  20/40/60/80). The font's locked arcs don't step (its 4-bar one is drawn
  empty) and it has no `android_wifi_1_bar`/`_2_bar`, so a protected
  network's lock is a badge on the disc's corner, in the card's colour.
- Actions: a saved network connects and disconnects through the
  `Handler`, as in KDE's applet. Its failure is read from the model: the
  row went activating, then back to deactivated (plus the Handler's
  `connectionActivationFailed` for a request that failed outright, and
  30 s if it never got to activating). Joining a new network stays on
  `Net.joinNet` (nmcli): KDE's applet never calls the Handler without a
  password for a protected network, and nmcli's way to KDE's password
  dialog is tested. Forgetting is `nmcli connection delete uuid …`: the
  Handler's `removeConnection` pops a "Connection … has been removed"
  notification.
- The model's roles in QML: `PlasmaNM.NetworkModel.SsidRole` etc. with
  `nm.data(nm.index(i, 0), role)`. A saved network out of range has no
  `SpecificPath` (access point). `PlasmaNM.Enums.SecurityType` is -1 for
  unknown and 0 for none. `NetworkModel` works in a plain `qml` process
  (offscreen), so it can be tried outside plasmashell.
- The panel's switch is live too: `EnabledConnections.wirelessEnabled`
  (`WifiList.radioOn`); it still toggles through `Net.toggleWifi`, which
  also flips the control center's toggle. Turned on, the list searches
  until NetworkManager's own first scan comes in. `radioOn` changes once
  while `WifiList` is created (false, then its real value, before
  `Component.onCompleted`), so that change is ignored (`ready`).
- Still nmcli, every 8 s while the control center is open: the control
  center's toggle, the connected network's name and the connectivity
  check (`Net.baseCmd`). Also the toggle's signal (`Net.signal_`, -1
  unknown): the line in use of `nmcli … device wifi list --rescan no`
  (16–19 ms, of a tick's ~80 ms). Without `--rescan no` it would scan and
  wait 3 s again. plasma-nm has nothing light with the number: its
  `ConnectionIcon` only names KDE's 5-step icon. That line is the access
  point in use; the panel's row is the network's strongest one, so a
  network with many access points can be a step apart in the two.

## Other gotchas

- The power panel is one row of buttons (icon over name, all as wide as
  the widest name) on a sheet its own size: `PowerView` sets
  `implicitWidth`, and `overlayBox` takes it when a panel does. It was a
  title bar and a full-width row per action, which left a long empty
  strip right of each name. No close button: a click on the dimmed
  island closes it, as with every panel. `overlayBox` keeps its last
  size after closing; falling back to the full size made a small sheet
  grow while it faded out.

- **The panel island follows the bar's height.** The notch, art and
  waveform always did (`reach`, `capsuleHeight`); the dots and the clock
  had fixed sizes for a 34 px bar and stayed big when the bar went to
  30 px. They now scale by `sizeRatio` (bar ÷ `Theme.islandBaseHeight`)
  and sit on whole pixels (a 7 px dot centred on a half pixel blurs).
  Their 1 px lift went too: on 30 px it read as too high. The text
  inside the notch keeps its size. The track peek was two lines, title
  over artist (12/10 px, 26.6 px tall with Inter): on a 30 px bar that
  left 2 px of air above and below, and even scaled to 11/9 it looked
  cramped. It is now one line, "Title - Artist", in the lyric line's
  font (`labelMedium`, Medium), with the title extra bold (800) so the
  two parts tell apart; plain bold (700) was too close to the artist.
  `StyledText`'s `<b>` stops at 700, so it is `Text.RichText` with a
  `font-weight` span (`MarqueeText.textFormat`, plain everywhere else),
  and both names go through `escaped()`: an `&` or `<` in a title would
  otherwise be read as markup.

- Text is white. Secondary text used to be grey (`fgDim` #B3B3B3, the
  media card's `mediaDim` #9A9A9A, the artist line at 85 %) and read as
  washed out; those tokens now equal `fg` and stay as names only, so the
  views need no rewrite. `fgFaint` (#999999) is kept for states: muted,
  paused, waiting, shuffle or repeat off, a day outside the month,
  scrollbars. Don't use it for plain text.

- `qdbus` isn't on `PATH` in Plasma 6 (only `qdbus6`), and `Exec.run`
  swallows the error: use `busctl --user`. `VirtualDesktopInfo` is
  read-only; switch desktop with `busctl --user set-property org.kde.KWin
  /VirtualDesktopManager org.kde.KWin.VirtualDesktopManager current s
  "<uuid>"`.
- plasma-pa's `SinkModel` does say which device is the default, a moment
  after it's created; bind to it rather than reading it once.
- wttr.in sends weather codes outside the standard 48 (149, "Smoky haze");
  those get an icon from the description. Night comes from wttr.in's
  sunrise and sunset against the local clock.
- **Weather's place** comes from KDE's Weather Report widget when the
  Weather city is empty: `awk` prints each `[WeatherStation]` group of
  `plasma-org.kde.plasma.desktop-appletsrc` (6.8: `provider`, `placeInfo`
  = "name|id"; older: `source`). Its data isn't reachable: 6.8's
  `ForecastControl` lives inside the widget's own plugin, and the old
  `weather` data engine gives the same answer. That answer is wrong for
  "now": BBC's observation for Jakarta comes from the station CHRISTMAS
  ISLAND AE (26° while Jakarta's hour said 33°, 2026-11-18). So a BBC
  place is read from `weather-broker-cdn.api.bbci.co.uk/en/forecast/
  aggregated/<id>`, its first hourly report (the coming hour; past hours
  are dropped), with BBC's types 0–30 turned into wttr.in codes
  (`Weather.bbcCodes`). Another provider's place, or BBC failing, goes to
  wttr.in by name.
- The meters, volume and network state are read only while the control
  center is open: always polling cost ~1.6 % of a core and kept the NVIDIA
  GPU awake.
- An invisible item still takes part in anchoring: `Meters` decides its
  column widths once in the parent (`anchoValor`, `anchoLado`).
- Proportional digits make clocks change width: tabular figures plus a
  `TextMetrics` on an all-zeros template.
- The panel's `HH:mm` clock uses Plasma's `Clock` (`org.kde.plasma.clock`,
  `trackSeconds: false`, as Breeze's lock screen does): one tick per
  minute, right at :00 (tested), and it follows a suspend or a change of
  time. A Timer set to the next minute wouldn't, since Qt's timers stand
  still while the machine sleeps. The control center's big clock uses the
  same `Clock` with `trackSeconds` on only while the popup is up: then it
  ticks right on each second (tested: .000), turned on it ticks at once,
  and `dateTime` is read fresh each time. A 1 s Timer ticked wherever in
  the second the popup opened, so near the turn of one its jitter (up to
  ~20 ms in a real window) showed some seconds longer than others.
- **The Bluetooth panel lists paired devices only, as KDE's applet
  does, and pairs a new one in KDE's wizard.** It used to start a 20 s
  search (`bluetoothctl scan on`) on every opening and list what it found,
  read on the next 8 s tick, so it said "Searching…" for seconds each
  time. Unlike NetworkManager with Wi-Fi, bluez never searches on its own
  and forgets an unpaired device 30 s after a search ends
  (`TemporaryTimeout`), so there is no list of nearby devices to read
  without searching. A search also takes the radio, and on some adapters
  makes Bluetooth audio stutter. **Add device** (under the list, so it
  needs no scrolling) opens KDE's wizard the way KDE's applet does:
  `LaunchApp.launchWizard()` from `org.kde.plasma.private.bluetooth`, a
  KIO launch, so the wizard's window gets the focus. `PairWizard.qml`
  holds that import and `ConnPanel` loads it by file name, only on the
  click; without the module it runs `bluedevil-wizard` itself. The control
  center closes on that click (`handedOff`) so it doesn't cover the
  wizard, as for KDE's Wi-Fi password dialog. The search, the pairing
  with `bluetoothctl pair` and "show all" for unnamed devices are gone.
- A connected Bluetooth device's row shows its battery when the device
  reports one (`ConnRow.battery`): BluezQt's `deviceForAddress(mac)`,
  then `battery.percentage`, live, as the connect alert reads it. The
  list itself still comes from `bluetoothctl`. The binding also reads
  `Manager.devices`, since `deviceForAddress` alone wouldn't look again
  when a device comes or goes. Words only, "Connected, 40% battery" (the
  user's choice: no battery icon); red at 15 % and under.
- A Bluetooth device's icon comes from its type as bluez reports it
  (BluezQt `Device.icon`, from the device's class: "audio-headset",
  "input-gaming"...), through `AlertsLib.bluetoothIcon`, the same mapping
  as the connect alert. It used to be guessed from the name, so
  "soundcore R50i NC" and "Wireless Controller" both got the plain
  Bluetooth icon. bluez can't tell earbuds from a headset (both are a
  "wearable headset"), so both show headphones; a type it doesn't know
  keeps the Bluetooth icon in the panel.
- The control center's Bluetooth toggle names the connected device, or
  reads "x devices connected" from two on. It used to name only the first
  of `bluetoothctl devices Connected`, in bluez's order rather than the
  order they connected, so with two the other didn't show at all.
- The Wi-Fi/Bluetooth panel has its scrollbar in the sheet's margin
  (`rightMargin: -8`): over the list it covered the cards' right edge.
- Wi-Fi lists only networks in range, as KDE's applet does: "Current
  network" (marked Connected, or Connected without internet), then
  "Available", where a saved one comes first and marked Saved (`saved`, so
  its row is `isKnown`: it connects with its profile and can be forgotten)
  and the rest show only their name. There
  was a "Saved networks" section with every network ever joined, most of
  them out of range. Saved means the network has a profile (`uuid`),
  matched by the profile's real SSID; with nmcli it was a profile whose
  name was the SSID, a guess.
- A network has many access points (a mesh, an office, 2.4 and 5 GHz).
  nmcli listed each one, and keeping the first line showed a network with
  15 of them as not connected. plasma-nm's model already gives one row
  per network.
- Its list grows until the sheet fills the control center, and only then
  scrolls: ExpandedPanel passes the sheet's room as `maxHeight`, and
  `listMax` is that less the rest of the column (named items, not
  `col.implicitHeight`, which would loop through the list's own height).
  A fixed 250 px showed about four cards. The notifications panel does the
  same (it stopped at 300 px), and both end 4 px under their last card:
  with the sheet's margin that matches the space over the title. Both had
  44, an empty band under a short list. The calendar too: it has no list,
  so its week rows (`filaAlto`) take the room, 36 to 46 px; at a fixed 30
  under columns about 64 px wide the month looked squashed. The months
  view divides the same height in three, so switching views keeps the
  sheet's height.
- **A new Wi-Fi network's password is KDE's to ask.** The panel had its
  own password field and passed it to `nmcli device wifi connect … password`,
  and KDE's Wi-Fi dialog often came up as well: asked twice, and the
  panel's field often didn't work. Now `Net.joinNet` runs nmcli without a
  password; without `--ask` nmcli asks nobody itself, so NetworkManager
  asks KDE's agent (plasma-nm's `networkmanagement` kded module), which
  shows its dialog. The control center closes on that click
  (`ConnPanel.handedOff`): it's a popup above normal windows and would
  cover the dialog. nmcli waits 120 s (`--wait`, 90 by default) and
  `giveUp` 125 s, time to type it.
- The Wi-Fi toggle is white while Wi-Fi is on, connected or not. It used
  to light only once connected, so Wi-Fi on but not yet on a network
  looked switched off. Like other control centers it reads "Wi-Fi" over
  the network's name (it used to be the name over "Connected"); on but on
  no network, as macOS does it: "Not connected" with the waves greyed
  out.
- **No internet** is NetworkManager's word, not ours: `nmcli networking
  connectivity` (in `Net.baseCmd`) gives the result of its own
  connectivity check (`/usr/lib/NetworkManager/conf.d/20-connectivity.conf`
  on Arch), cached, so nothing is pinged on our tick. `limited`, `portal`
  and `none` while connected set `Net.noInternet`: the toggle's and the
  panel row's icon get the waves with "!" (`android_wifi_4_bar_alert`,
  the same waves as `wifi`), and the panel row says "Connected without
  internet". `unknown` (the check turned off) counts as online. It lags
  by up to NetworkManager's check interval (5 min) plus our 8 s.
- Testing offscreen (`qml` with `QT_QPA_PLATFORM=offscreen`) shows layout
  bugs, not the cost of a real popup resize. `console.warn` goes to the
  journal.

## Unexplained startup crash (2026-11-12)

The first start after `f439391` and `b83c7e5` crashed twice in a row about
2 s in, right after Panel Colorizer loaded, then ran fine on the next manual
start. One core was a SIGSEGV in `QV4::MarkStack::drain` (GC), the other in
an AOT-compiled binding in `liborg_kde_plasmacomponents3.so`. Nothing in
those commits matches a known cause. If it happens again: `coredumpctl list
plasmashell`, `coredumpctl info <pid>`, and the journal around it.
