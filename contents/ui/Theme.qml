pragma Singleton

import QtQuick
import "."

// estilo nothing os, no romper estas reglas:
//   1. monocromo estricto: negro, blanco, dos grises. nada más
//   2. rojo solo para estados críticos (temp alta, errores), nunca decorativo.
//      text is white; grey (fgFaint) only marks a state: muted, paused,
//      waiting, off
//   3. all text in the system font, in sentence case (labels were all
//      caps with letterspacing until experiment-ui2, as macOS writes them)
//   4. sin gradientes/sombras/tintes, el contraste hace todo
//   5. pares invertidos (tarjeta blanca+negra) para dar ritmo
//   6. (branch experiment-ui2) the control center is glass: translucent
//      fills on it (fillAlt…), never opaque greys, and a specular rim, the
//      one gradient besides the cover's colours. see "glass" below
QtObject {
    // ── color ──
    // el usuario elige cuatro: fondo, tarjeta, invertida y alerta. los escalones
    // de en medio salen de mezclar esos con el texto, así la rampa queda pareja
    // con cualquier color y no hay que pedirle doce
    readonly property color bg: Cfg.colorFondo         // fondo de la isla
    readonly property color surface: Cfg.colorTarjeta  // tarjetas sobre el fondo
    // the cards' grey and its hover and track steps: #1F1F1F, #2B2B2B and
    // #373737 with the defaults. the cards were #161616, too dark against
    // the island's #0B0B0B; the steps moved up by as much, so hovers keep
    // their contrast
    readonly property color surfaceAlt: mezcla(surface, fg, 0.08)
    readonly property color surfaceHigh: mezcla(surface, fg, 0.13)
    readonly property color surfaceTop: mezcla(surface, fg, 0.18)  // tracks, bordes rellenos
    // the empty part of the hardware meters' bars: #4F4F4F with the defaults.
    // surfaceHigh (#2B2B2B) all but vanished on the card's #1F1F1F, and the
    // bars sit nearly empty most of the time
    readonly property color meterTrack: mezcla(surface, fg, 0.28)

    readonly property color inverted: Cfg.colorInvertida
    // el texto de la tarjeta invertida se decide por brillo, si no desaparece
    // cuando el usuario la deja oscura
    readonly property color invertedFg: brillo(inverted) > 0.5 ? "#000000" : "#FFFFFF"

    readonly property color fg: Cfg.colorTexto
    // text is the text colour itself: secondary text was a grey (#B3B3B3)
    // and read as washed out; it's white now, and fgDim stays only so the
    // views need no rewrite. fgFaint is for a state, never for plain text:
    // muted, paused, waiting, off, a day outside the month, a scrollbar.
    // #999999 with the defaults. outline is for lines and borders only
    readonly property color fgDim: fg
    readonly property color fgFaint: mezcla(fg, bg, 0.4)
    readonly property color outline: mezcla(bg, fg, 0.165)
    // the edge of the sheet the control center's panels open on (Wi-Fi,
    // Bluetooth, recording, sound, notifications, calendar, power): brighter
    // than outline, so the sheet stands out from the island under it
    readonly property color overlayEdge: mezcla(bg, fg, 0.3)
    // the media card's secondary text (times, the album): white too, as
    // everywhere else
    readonly property color mediaDim: fg
    // the media card's artist line: the text colour at this opacity. it was
    // 0.85 (an opaque grey went muddy over a coloured cover); white now
    readonly property real mediaArtistAlpha: 1
    // the media card's three colours for something without a cover (a file
    // in Haruna), where it was plain grey: one of these sets, picked by the
    // title (Media.tonesFor), so each track keeps its own. no green: that's
    // a voice note's
    readonly property var bareTones: [
        ["#7C4DFF", "#3D5AFE", "#E040FB"], // violet, blue, pink
        ["#0091EA", "#00BFA5", "#304FFE"], // blue, teal
        ["#FF6D00", "#D81B60", "#FFAB00"], // orange, rose, amber
        ["#E91E63", "#7B1FA2", "#FF7043"], // pink, purple, coral
        ["#00ACC1", "#5E35B1", "#26C6DA"], // cyan, indigo
        ["#E53935", "#8E24AA", "#FB8C00"] // red, purple, orange
    ]
    // a WhatsApp voice note's: WhatsApp's greens
    readonly property var voiceTones: ["#25D366", "#128C7E", "#57D163"]
    // a player without a cover keeps the last colours this long before it
    // gets its own: a browser sends a video's title before its picture
    readonly property int coverWait: 500

    // único color del sistema, solo estados críticos
    readonly property color alert: Cfg.colorAlerta

    // ── glass (branch experiment-ui2) ──
    // the control center as macOS's liquid glass: its fill lets the desktop
    // show through, blurred by KWin behind Plasma's popup. no blur in here
    // (MultiEffect and layer blur crash plasmashell, hard rule 3), and no
    // refraction either, which would need a shader. Plasma's frame is
    // painted under the whole popup (Ant-Dark: #192124 at 70 %), so the
    // glass is never clearer than that frame. 35 % let about a fifth of
    // the desktop through and read as solid; 10 % lets about 27 % through
    readonly property color islandFill: Qt.alpha(surface, 0.10)
    // the cards on the glass in macOS's grey: the text colour at a low
    // opacity rather than an opaque grey, so the glass shows through them
    // too. a hover from one step to the next keeps the colour and only
    // changes the opacity, so there's no grey flash (hard rule 6). the
    // dropdowns and the panels' sheets keep the opaque greys above: they
    // cover what's under them
    readonly property color fillAlt: Qt.alpha(fg, 0.10)
    readonly property color fillHigh: Qt.alpha(fg, 0.15)
    readonly property color fillTop: Qt.alpha(fg, 0.20)
    // the empty part of the hardware meters' bars, on a glass card
    readonly property color fillTrack: Qt.alpha(fg, 0.22)
    // the glass's specular rim: a 1 px line round the control center's
    // edge, the text colour at these opacities: brightest along the top, as
    // if lit from above, faint down the sides, a little brighter again at
    // the bottom. it fades from top to side (and side to bottom) over
    // rimFade px
    readonly property int rimWidth: 1
    readonly property real rimTop: 0.40
    readonly property real rimSide: 0.08
    readonly property real rimBottom: 0.16
    readonly property int rimFade: 48

    // interpola dos colores, t va de 0 (a) a 1 (b)
    function mezcla(a, b, t) {
        return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1);
    }

    function brillo(c) {
        return 0.299 * c.r + 0.587 * c.g + 0.114 * c.b;
    }

    // aliases para no reescribir cada módulo, en monocromo todo colapsa a blanco
    readonly property color primary: fg
    readonly property color primaryFg: invertedFg
    readonly property color secondary: fgDim
    readonly property color tertiary: fgDim
    readonly property color error: alert
    readonly property color fgVariant: fgDim
    readonly property color outlineVariant: outline
    readonly property color container: surface
    readonly property color containerLow: surface
    readonly property color containerHigh: surfaceAlt
    readonly property color containerHighest: surfaceHigh
    readonly property color primaryContainer: surfaceAlt
    readonly property color primaryContainerFg: fg

    // ── tipografía ──
    // text follows Plasma's general font (System Settings → Fonts) unless the
    // user picks another one in the widget settings. only the icon font ships
    // inside the widget: without it the icons show up as text ("skip_previous")
    readonly property FontLoader cargaIconos: FontLoader {
        source: Qt.resolvedUrl("../fonts/MaterialSymbolsRounded.ttf")
    }

    readonly property string font: Cfg.fuenteUi || Qt.application.font.family  // interface
    readonly property string fontDots: Cfg.fuenteNumeros || font                // numbers (clock, %, times)

    // tabular figures: every digit is equally wide, so numbers don't jiggle as
    // they change. set it on every Text that uses fontDots
    readonly property var numFeatures: ({
            "tnum": 1
        })

    // esta no se cambia: los iconos son ligaduras de material symbols, con
    // cualquier otra fuente vuelve el nombre en texto
    readonly property string fontIcons: cargaIconos.name

    readonly property int displayLarge: 40   // reloj del panel
    readonly property int islandClock: 13    // the panel island's clock (17 and 15 looked too big)
    readonly property int displaySmall: 22
    readonly property int weatherTemp: 20    // the control center's temperature; its icon stays displaySmall
    readonly property int titleMedium: 16
    readonly property int titleSmall: 14
    readonly property int bodyMedium: 13
    readonly property int bodySmall: 12
    readonly property int labelMedium: 11
    readonly property int labelSmall: 10

    // labels are in sentence case now: tracking made for capitals (1.2)
    // looked loose on lower case
    readonly property real labelSpacing: 0
    // and drawn heavier and larger: in lower case at the old 10–11 px and
    // regular weight they looked thin. Bold, as the panel clock, was too
    // heavy on the Wi-Fi/Bluetooth tiles, and DemiBold still a little
    readonly property int labelWeight: Font.Medium
    // the labels' own sizes, a step above bodySmall/bodyMedium/titleSmall
    // (other text shares those; the notch shares labelSmall/labelMedium)
    readonly property int labelSize: 13
    readonly property int labelSizeLarge: 14

    // ── forma ──
    // círculos para acciones sueltas, píldoras con texto, esquinas generosas
    readonly property int shapeXs: 6
    readonly property int shapeSm: 10
    readonly property int shapeMd: 14
    readonly property int shapeLg: 18
    readonly property int shapeXl: 26
    // the Wi-Fi and Bluetooth toggles' corner: as round for their 52 px as
    // the coffee toggle's shapeLg is for its 44 (about 0.41 of the height).
    // shapeLg on them looked boxy next to it
    readonly property int toggleRadius: 22

    // ── movimiento ──
    readonly property var emphasized: [0.2, 0.0, 0.0, 1.0, 1.0, 1.0]
    readonly property var emphasizedDecel: [0.05, 0.7, 0.1, 1.0, 1.0, 1.0]
    readonly property var standard: [0.2, 0.0, 0.0, 1.0, 1.0, 1.0]

    readonly property int durShort: 180
    readonly property int durMedium: 280
    readonly property int durLong: 380
    // following a live value (the waveform's audio level): just enough to
    // smooth the steps between samples
    readonly property int durTick: 70
    // one turn of a busy spinner (a network connecting, a Wi-Fi scan)
    readonly property int spinMs: 1100
    // text too long for its space waits this long before sliding, so its
    // start can be read (MarqueeText)
    readonly property int marqueeHold: 700
    // a looping one (the media card's title) rests this long at each end,
    // and slides at this many px per second, slowly
    readonly property int marqueeLoopHold: 1500
    readonly property real marqueeSpeed: 25
    // how long the panel island shows a new song's title and artist
    readonly property int peekDuration: 4500
    // ── alerts in the notch (Alerts.qml) ──
    // how long each kind stays: a level (volume, brightness, the
    // microphone) 2 s, the clipboard 2.5 s, everything else 3 s. the
    // Windhawk island's times, with its 1.8 s levels stretched a little
    readonly property int alertLevelMs: 2000
    readonly property int alertClipMs: 2500
    readonly property int alertMs: 3000
    // a timer's "done" stays until the notch is touched, except over a
    // fullscreen game with the notch only up for alerts (it lets the
    // pointer through): there it goes after this long
    readonly property int alertOverGameMs: 10000
    // nothing alerts this soon after the widget starts: every source
    // reports its first values then, and those aren't changes
    readonly property int alertArmDelay: 3000
    // after the default output changes, its volume doesn't alert for this
    // long: a new device reports its level as it comes in, and the alert
    // naming the device should stay
    readonly property int alertQuietMs: 800
    // how long the pointer may be off both the notch and the control center
    // before it closes: as good as instant (400 and 200 felt slow), but not
    // 0. moving from the notch into the popup, the notch's leave arrives
    // before the popup's enter, and with no wait at all that moment in
    // between would close it
    readonly property int hoverCloseDelay: 50
    // a notch that appeared under a resting pointer (the floating one, when
    // the shortcut shows it or a game goes fullscreen) waits this long, and
    // for the pointer to leave it, before hovering it can open anything
    readonly property int hoverArmDelay: 300
    // after hover opens the control center, an activation of its window
    // this soon is KWin's own on showing it, and the keyboard goes back to
    // the window the user was typing in; a later one is the user clicking
    // into it. KWin activates a shown window within a frame or two
    readonly property int keyboardReturnWindow: 500
    // after a click asks another app to show itself (a notification's), its
    // window is brought forward this much later: on Wayland an app can't
    // raise itself, and by then it has had its turn (as the media card found
    // for players)
    readonly property int raiseDelay: 250

    // capas de estado, en monocromo blanco translúcido
    readonly property real stateHover: 0.10
    readonly property real statePressed: 0.16
    // the media card's progress bars, the part not played yet: the text
    // colour at this opacity, so it reads over any cover colour. the opaque
    // containerHighest it used was as dark as a dark cover's background
    readonly property real mediaTrackAlpha: 0.3
    // the timer's ring and capsule (TimerRing, TimerPill) and the jobs'
    // line (JobLine), the part gone or still to come: fainter than a progress
    // bar's rest, so the rest stands out on the black notch
    readonly property real notchTrackAlpha: 0.22
    // a Wi-Fi network's signal arcs not lit (ConnPanel): the icon's colour
    // at this opacity, so they read on the grey disc and on a connected
    // row's white one alike
    readonly property real signalRestAlpha: 0.3
    // a Wi-Fi signal (0–100) as steps of lit arcs, for the Wi-Fi panel and
    // the control center's toggle alike: 0 = none lit (under 20), 1 = the
    // dot, 2 = the dot and one arc, 3 = all (80 and up). 20 and 80 are
    // where KDE's tray has its weakest and strongest steps. the glyphs are
    // Icons.wifiSteps
    function signalBars(s) {
        return s < 20 ? 0 : s < 50 ? 1 : s < 80 ? 2 : 3;
    }
    // the timer's capsule's outline (TimerPill)
    readonly property int edgeLine: 2
    // the timer's capsule on the panel, right of the clock: its height, the
    // room beside its digits, and its gap from the clock
    readonly property int timerPillHeight: 20
    readonly property int timerPillPad: 10
    readonly property int timerGap: 8
    // the jobs' line in the notch: its height, how far in from the notch's
    // edge, and how long it stays
    // full once the last job ends
    readonly property int jobLineHeight: 2
    readonly property int jobLineInset: 4
    readonly property int jobDoneHold: 600

    // ── medidas de la isla ──
    readonly property int collapsedHeight: 36
    readonly property int expandedHeight: 502
    readonly property int collapsedWidth: 460
    // the panel island's middle while it shows a lyric line instead of the
    // clock; the same for every line, so the island doesn't resize on each
    readonly property int lyricsWidth: 280
    // the middle's width while an alert shows: the lyric line's, so an
    // alert taking a line's place doesn't resize the notch
    readonly property int alertWidth: lyricsWidth
    // the panel island is a notch (NotchShape): its bottom corners' radius,
    // and how far the concave flares at its top corners reach out sideways
    readonly property int notchCorner: 14
    readonly property int notchEar: 7
    // a music note in the notch's middle (NoteGlyph: ♪ in a song's
    // instrumental break, ♫ for a song without lyrics, a play tile for a
    // browser video, a play disc for any other player): its height, and the
    // middle's width while it shows
    readonly property int noteSize: 9
    readonly property int noteWidth: 20
    // how far above the true centre each part of the panel island sits,
    // tuned by eye on screen. the text and notes first went up 1 px (their
    // ink had more room above than below: ♫ 16 px over 14, text 13 over 12
    // in a 34 px notch), then everything was set part by part. the dots and
    // the clock went back to the true centre when the bar went down to
    // 30 px: 1 px up looked too high there
    readonly property int dotsLift: 0     // desktop dots
    readonly property int artLift: 2      // album art
    readonly property int middleLift: 2   // date, lyrics, notes
    readonly property int waveLift: 1     // waveform
    readonly property int clockLift: 0    // clock
    // the bar height the dots (Workspaces) and islandClock were sized for;
    // on another bar they grow or shrink with it, like the art and waveform
    readonly property int islandBaseHeight: 34
    // and the album art this far right of its plain inset
    readonly property int artNudge: 1
    readonly property int expandedWidth: 520
    readonly property int expandedRadius: shapeXl
    // how much of Plasma's popup frame (the theme's translucent, blurred dialog
    // margin, 12 px with Ant-Dark) stays visible around the open island
    readonly property int popupRing: 4
    // corner of the open island (the control center), running parallel to
    // Plasma's dialog frame so the ring above has the same width all the way
    // round. the author's Ant-Dark dialogs/background.svg had a tight
    // "squircle" corner (control points 4 px from the corner), which made the
    // control center look boxy; it was edited to a quarter circle across its
    // 24 px corner tile (see README). the island's corner is the same circle
    // inset by popupRing: radius 20, control points 1 - 0.5523 of the tile
    // from the corner. another Plasma theme has another corner: measure it
    // there and change these two
    readonly property int islandCorner: 24 - popupRing
    readonly property real islandCornerPull: 1 - 0.5523
    readonly property int topGap: 0
}
