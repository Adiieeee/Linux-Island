pragma ComponentBehavior: Bound

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.ksvg as KSvg
import org.kde.plasma.private.mpris as Mpris
import "."

// píldora colapsada, la parte que vive dentro del panel de plasma
// desktop dots · notch · clock · timer. the notch hangs from the screen edge
// (NotchShape): album art · middle · waveform while something plays or is
// paused, just today's date otherwise. the middle is the date, a new song's
// title and artist, or the lyric line being sung (both wider,
// Theme.lyricsWidth). file copies and downloads in progress (Jobs) draw a
// line along the notch's bottom. the dots, the clock and a running timer's capsule
// (TimerPill) sit outside it, on the panel.
// as wide as its content, so main.qml can reserve exactly what is drawn,
// and as tall as the panel itself
Item {
    id: root

    // set by main.qml; only a horizontal panel gets the reach below
    property bool horizontal: true
    // set by main.qml: a panel on the screen's bottom edge hangs the notch
    // from the bottom instead
    property bool bottomEdge: false

    // the pointer entered the notch (not the sides): main.qml opens the
    // popup (only opens, never closes)
    signal openRequested
    // the timer's capsule was clicked: main.qml opens the control center
    // on the timer's panel
    signal timerRequested
    // the pointer is on the timer's capsule: main.qml keeps the control
    // center open as it does over the notch, or the click that opened it
    // would see it close again at once
    readonly property bool timerHovered: timerMa.containsMouse
    // the pointer is on the notch: main.qml keeps the control center open
    readonly property bool notchHovered: notchMa.containsMouse

    // ── media ──
    // no buttons here: previous/play/next live in the control center.
    // always the active player (the one playing), whatever the media card
    // in the control center is set to (see Media.qml)
    readonly property var player: Media.active
    readonly property int playback: player?.playbackStatus ?? Mpris.PlaybackStatus.Stopped
    readonly property bool isPlaying: playback === Mpris.PlaybackStatus.Playing
    // playing or paused, not stopped
    readonly property bool media: Cfg.showMini && player !== null && playback !== Mpris.PlaybackStatus.Stopped
    readonly property string artUrl: Media.art(player)
    // a WhatsApp voice note: the logo as its art, and the time left and its
    // length in the middle
    readonly property bool voice: Media.isWhatsApp(root.player)
    // a video in the browser (YouTube): a play tile where a music player
    // shows ♪ or ♫, since a video without lyrics isn't "a song without
    // lyrics". not Google Drive's audio player, a browser playing a song
    readonly property bool video: Media.isBrowser(root.player) && !Media.isDrive(root.player)
    // any other player than Spotify or a browser (Haruna, VLC, ...): a play
    // disc in the same places. it may play a film or a song, and doesn't say
    readonly property bool other: !Media.isSpotify(root.player) && !Media.isBrowser(root.player)
    // a player with no title isn't playing a song either. the date stays,
    // between the art and the waveform
    readonly property bool untitled: Lyrics.key === ""

    // ── the covers' colours ──
    // worked out here, in the panel's window, which is always on screen
    // (CoverTones: ImageColors can't read a cover in a hidden window).
    // the notch's own, for the tint: only with the tint turned on
    // (Cfg.tintIsland, off by default: the notch is black like the control
    // center); off, the cover isn't loaded a second time
    CoverTones {
        id: notchCover
        url: Cfg.tintIsland ? root.artUrl : ""
    }

    // the media card's (Media.cardTones), for its player, which the card's
    // arrows can set apart from the notch's. not in the copy over a game
    // (notchOnly): the panel's one is still there
    CoverTones {
        id: cardCover
        // a voice note's are fixed: WhatsApp's logo is as much white as green
        url: root.notchOnly || Media.isWhatsApp(Media.cardPlayer) ? "" : Media.art(Media.cardPlayer)
        fallback: root.notchOnly ? [] : Media.tonesFor(Media.cardPlayer)
    }

    Binding {
        target: Media
        property: "cardTones"
        value: cardCover.tones
        when: !root.notchOnly
    }

    // ── what the middle shows ──
    // "date": no song (long form, alone in the notch), or the lyrics turned
    // off (short form, between art and waveform; no track peek either).
    // "peek": a new song's title and artist, for a moment. "lyric": a line
    // is being sung (Lyrics.wide). "gap": a song with lyrics between lines
    // (intro, outro, a break of 4 s or more): one eighth note (♪). "nolyrics":
    // a song without lyrics, or with no title to look up: two beamed eighth
    // notes (♫). "blank": still looking the lyrics up (usually hidden by the
    // peek). the notes follow the Windhawk island this is modelled on.
    // "video": a browser video (YouTube) when no line is sung, a play tile
    // in place of ♪, ♫ or the blank. "player": the same for any player but
    // Spotify and a browser (Haruna), a play disc. a player with no title
    // shows the date. "voice": a WhatsApp voice note, its time left and its
    // length, with the lyrics off too (without a length, the play disc).
    // pausing changes nothing here: the playhead stops, so Lyrics.wide and
    // the line on show stay as they are, and the waveform resting dim says
    // it's paused
    // "alert" (Alerts.qml: the volume, ...) comes before all of these, with
    // or without a song: the art and the waveform stay, the line goes
    readonly property string mode: {
        if (Alerts.showing)
            return "alert";
        if (root.media && root.voice)
            return (root.player?.length ?? 0) > 0 ? "voice" : "player";
        if (!root.media || !Lyrics.enabled || root.untitled)
            return "date";
        if (root.peeking)
            return "peek";
        if (Lyrics.status === "found" && Lyrics.wide)
            return "lyric";
        if (root.video)
            return "video";
        if (root.other)
            return "player";
        if (Lyrics.status === "found")
            return "gap";
        if (Lyrics.status === "loading")
            return "blank";
        return "nolyrics";
    }

    // ── track peek ──
    // each song gets one peek, the first time it plays: a track change, the
    // first song after plasmashell starts, another player taking over, or a
    // song found paused once it's resumed. the artist often arrives a moment
    // after the title; that is a new key and starts the peek over with it
    // a function called on each change, not a "wantPeek" binding with a
    // handler: the handler sets peekedKey, which the binding reads, and
    // QML reported a binding loop
    property bool peeking: false
    property string peekedKey: ""

    // a title or artist as rich text, which would read < and & as markup
    function escaped(s: string): string {
        return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
    }

    function maybePeek(): void {
        if (!root.media || !root.isPlaying || root.voice || Lyrics.key === "" || Lyrics.key === root.peekedKey)
            return;
        root.peekedKey = Lyrics.key;
        root.peeking = true;
        peekTimer.restart();
    }

    onMediaChanged: root.maybePeek()
    onIsPlayingChanged: root.maybePeek()
    Component.onCompleted: root.maybePeek()

    Connections {
        target: Lyrics
        function onKeyChanged() {
            root.maybePeek();
        }
    }

    Timer {
        id: peekTimer
        interval: Theme.peekDuration
        onTriggered: root.peeking = false
    }
    readonly property real middleWidth: {
        if (root.mode === "date")
            return dateText.implicitWidth;
        if (root.mode === "voice")
            return voiceTime.implicitWidth;
        if (root.mode === "peek" || root.mode === "lyric")
            return Theme.lyricsWidth;
        if (root.mode === "alert")
            return Theme.alertWidth;
        return Theme.noteWidth;
    }

    // today, for the date in the middle
    Timer {
        id: day
        property date now: new Date()
        interval: 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: now = new Date()
    }

    // ── as tall as the panel ──
    // the panel insets every applet by its theme's margins (Ant-Dark: 4 px
    // above and below), which left a gap around the island. the slot is
    // centred, so the gap on each side is half the difference to the panel
    // window; capped at the theme margin so a floating panel, whose window is
    // taller than the bar, isn't overshot
    KSvg.FrameSvgItem {
        id: panelSvg
        imagePath: "widgets/panel-background"
        visible: false
    }

    readonly property real reach: {
        const w = root.Window.window;
        if (!root.horizontal || !w)
            return 0;
        const gap = (w.height - root.height) / 2;
        const cap = Math.max(panelSvg.fixedMargins.top, panelSvg.fixedMargins.bottom);
        return Math.max(0, Math.min(gap, cap));
    }
    readonly property real capsuleHeight: root.height + 2 * root.reach
    // the dots and the clock grow or shrink with the bar,
    // as the art and the waveform below do (Theme.islandBaseHeight)
    readonly property real sizeRatio: root.horizontal && root.capsuleHeight > 0 ? root.capsuleHeight / Theme.islandBaseHeight : 1

    // art and waveform are squares inset from the notch's body by the same
    // amount on every side
    readonly property real inset: Math.round(capsuleHeight * 0.15)
    readonly property real tile: capsuleHeight - 2 * inset
    // the notch's top flares take this much on each side of its body
    readonly property real ear: Theme.notchEar
    // the waveform sits 6 px further in from the right side than the art
    // from the left (from the capsule this replaced, where the plain inset
    // crowded its round end; kept because it looked right)
    readonly property real edge: inset + 6
    readonly property int gap: 16
    // sides when only the date shows
    readonly property int padding: 12

    // what the art and the waveform take on each side, or the padding beside
    // a lone date
    readonly property real leftSide: root.ear + (root.media ? root.inset + root.tile + root.gap : root.padding)
    readonly property real rightSide: root.ear + (root.media ? root.edge + root.tile + root.gap : root.padding)

    // the notch itself, animated as its content changes; notchTarget is
    // where it's heading (the floating notch's window takes the larger of
    // the two, so a growing notch isn't clipped)
    readonly property real notchTarget: root.leftSide + root.middleWidth + root.rightSide
    property real notchWidth: root.notchTarget

    Behavior on notchWidth {
        NumberAnimation {
            duration: Theme.durLong
            easing.type: Easing.Bezier
            easing.bezierCurve: Theme.emphasizedDecel
        }
    }

    // ── outside the notch ──
    // the desktop dots on its left and the clock on its right, on the panel
    // itself, and a running timer's capsule right of the clock. both sides
    // are as wide as the wider of the two (the narrower one gets empty
    // space at its outer end), so the notch, and the popup that opens under
    // the whole widget, stay in the middle of the screen: a timer widens
    // the left side too
    readonly property int sideGap: 12
    readonly property real rightWidth: clock.implicitWidth + (Countdown.active ? Theme.timerGap + timerPill.implicitWidth : 0)
    readonly property real sideWidth: root.notchOnly ? 0 : Math.max(dots.implicitWidth, root.rightWidth) + root.sideGap

    // just the notch, without the dots and the clock: the copy that floats
    // over a fullscreen game (main.qml). the two aren't even created then,
    // so there's no second TasksModel or ticking clock
    property bool notchOnly: false

    // the floating notch over a game is showing (main.qml): this notch is
    // hidden and its waveform stops listening. it's under the game anyway,
    // and while the control center is open over the game the panel shows
    // through, where it would sit under the floating one as a second notch.
    // the dots and the clock stay
    property bool asleep: false

    // hovering opens the control center only once the pointer has come in
    // from outside. a notch that appears under a resting pointer would
    // otherwise open it by itself (offscreen the cursor sat at 0,0, inside
    // the new window, and it did). main.qml disarms the floating notch when
    // it appears; it re-arms when the pointer leaves it, or after
    // Theme.hoverArmDelay if the pointer isn't on it
    property bool hoverArmed: true
    function disarmHover() {
        root.hoverArmed = false;
        hoverArm.restart();
    }
    Timer {
        id: hoverArm
        interval: Theme.hoverArmDelay
        onTriggered: if (!notchMa.containsMouse)
            root.hoverArmed = true
    }

    implicitWidth: 2 * root.sideWidth + root.notchWidth
    implicitHeight: Theme.collapsedHeight

    // on whole pixels: scaled, a dot or the clock can be an odd number of
    // pixels tall, and centred it would sit on a half pixel and blur
    Loader {
        id: dots
        active: !root.notchOnly
        anchors.right: capsule.left
        anchors.rightMargin: root.sideGap
        y: Math.round((root.height - height) / 2) - Theme.dotsLift
        sourceComponent: Workspaces {
            ratio: root.sizeRatio
        }
    }

    Loader {
        id: clock
        active: !root.notchOnly
        anchors.left: capsule.right
        anchors.leftMargin: root.sideGap
        y: Math.round((root.height - height) / 2) - Theme.clockLift
        sourceComponent: Clock {
            ratio: root.sizeRatio
        }
    }

    // ── a running timer: its time left in a capsule whose outline empties
    // as it runs, right of the clock ──
    TimerPill {
        id: timerPill
        visible: !root.notchOnly && Countdown.active
        ratio: root.sizeRatio
        anchors.left: clock.right
        anchors.leftMargin: Theme.timerGap
        anchors.verticalCenter: clock.verticalCenter
    }

    // a click on it opens the control center on the timer's panel. the
    // bar's whole height takes the click, not only the thin capsule
    MouseArea {
        id: timerMa
        visible: timerPill.visible
        x: timerPill.x - Theme.timerGap / 2
        width: timerPill.width + Theme.timerGap
        height: root.height
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.timerRequested()
    }

    // art and waveform come in and out together with the width
    component MediaPart: Item {
        opacity: root.media ? 1 : 0
        scale: root.media ? 1 : 0.6
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.durLong
                easing.type: Easing.Bezier
                easing.bezierCurve: Theme.emphasizedDecel
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Theme.durLong
                easing.type: Easing.Bezier
                easing.bezierCurve: Theme.emphasizedDecel
            }
        }
    }

    // one of the middle's contents, fading in and out as the mode changes
    component Layer: Item {
        property bool on: false

        anchors.fill: parent
        opacity: on ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.durMedium
                easing.type: Easing.Bezier
                easing.bezierCurve: Theme.emphasizedDecel
            }
        }
    }

    Item {
        id: capsule
        visible: !root.asleep
        x: root.sideWidth
        width: root.notchWidth
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.topMargin: -root.reach
        anchors.bottomMargin: -root.reach

        // black like the control center (the same Theme.surface). with the
        // tint setting on, in the cover's colours while a song with art
        // plays or is paused; black again with just the date
        NotchShape {
            anchors.fill: parent
            flipped: root.bottomEdge
            tones: notchCover.tones
            tint: Cfg.tintIsland && root.media && notchCover.ready ? 1 : 0
        }

        // ── album art, round ──
        MediaPart {
            id: artPart
            x: root.ear + root.inset + Theme.artNudge
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: -Theme.artLift
            width: root.tile
            height: root.tile

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: Theme.surfaceHigh
            }

            // no cover (a file in Haruna): the media card's colours for that
            // title behind the note, where it was plain grey. the gradient
            // runs from corner to corner: a turned circle is still a circle.
            // it comes in after Theme.coverWait, as the card's colours do,
            // so it doesn't flash before a browser's cover
            readonly property bool bare: root.artUrl === "" || artImg.status === Image.Error
            readonly property var tones: Media.tonesFor(root.player)

            Rectangle {
                id: bareArt
                property color from: artPart.tones[0] ?? Theme.surfaceHigh
                property color to: artPart.tones[1] ?? Theme.surfaceHigh

                anchors.fill: parent
                radius: width / 2
                rotation: -45
                opacity: artPart.bare && root.media ? 1 : 0
                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: bareArt.from
                    }
                    GradientStop {
                        position: 1
                        color: bareArt.to
                    }
                }

                Behavior on opacity {
                    SequentialAnimation {
                        PauseAnimation {
                            duration: Theme.coverWait
                        }
                        NumberAnimation {
                            duration: Theme.durLong
                        }
                    }
                }
                Behavior on from {
                    ColorAnimation {
                        duration: Theme.durLong
                    }
                }
                Behavior on to {
                    ColorAnimation {
                        duration: Theme.durLong
                    }
                }
            }

            // clip leaves it square; ShadowedImage really rounds it
            Kirigami.ShadowedImage {
                id: artImg
                anchors.fill: parent
                radius: width / 2
                source: root.artUrl
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: 64
                sourceSize.height: 64
                visible: status === Image.Ready
            }

            Text {
                anchors.centerIn: parent
                visible: artPart.bare
                text: Icons.music
                color: Theme.fgDim
                font.family: Theme.fontIcons
                font.pixelSize: 14
            }
        }

        // ── middle: date, track peek, lyric line, voice note or a note ──
        // as wide as the capsule leaves between art and waveform while the
        // width animates, clipped, so a line widening the island is revealed
        // from the centre instead of running over the art
        Item {
            id: middle
            x: root.leftSide
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: -Theme.middleLift
            width: Math.max(0, capsule.width - root.leftSide - root.rightSide)
            height: parent.height
            clip: true

            // "11 November 2026" alone in the notch, "11 Nov 2026" between art
            // and waveform. both in the clock's style (its font, bold,
            // tabular digits): in the interface font at medium weight, with
            // the short one letter-spaced, it looked like another font
            Layer {
                on: root.mode === "date"

                Text {
                    id: dateText
                    anchors.centerIn: parent
                    text: Cfg.locale.toString(day.now, root.media ? "d MMM yyyy" : "d MMMM yyyy")
                    color: Theme.fg
                    font.family: Theme.fontDots
                    font.features: Theme.numFeatures
                    font.pixelSize: Theme.bodySmall
                    font.weight: Font.Bold
                }
            }

            Layer {
                id: voiceLayer
                on: root.mode === "voice"

                VoiceTime {
                    id: voiceTime
                    anchors.centerIn: parent
                    player: root.voice ? root.player : null
                    shown: voiceLayer.on && !root.asleep
                }
            }

            Layer {
                id: peekLayer
                on: root.mode === "peek"

                // "Title - Artist" on one line, in the lyric line's font
                // (LyricLine), so the peek and the lyrics after it read as
                // one strip; the title extra bold, so the two parts tell
                // apart (plain bold, StyledText's <b>, was too close to the
                // artist). two lines, title over artist, were too tight for a
                // 30 px bar
                MarqueeText {
                    anchors.centerIn: parent
                    width: Theme.lyricsWidth
                    textFormat: Text.RichText
                    text: "<span style=\"font-weight:" + Font.ExtraBold + "\">" + root.escaped(Lyrics.track) + "</span>" + (Lyrics.artist !== "" ? " - " + root.escaped(Lyrics.artist) : "")
                    running: peekLayer.visible
                    paused: !root.isPlaying
                    scrollMs: Theme.peekDuration - 2 * Theme.marqueeHold
                    font.pixelSize: Theme.labelMedium
                    font.weight: Font.Medium
                }
            }

            Layer {
                id: lyricLayer
                on: root.mode === "lyric"

                LyricLine {
                    anchors.centerIn: parent
                    width: Theme.lyricsWidth
                    text: Lyrics.text
                    serial: Lyrics.shown
                    running: lyricLayer.visible
                    paused: !root.isPlaying
                    // the line is on screen from its start to the next one;
                    // the slide fits in between, with a hold at each end
                    scrollMs: Math.max(500, (Lyrics.lineEnd - Lyrics.lineStart) * 1000 / Lyrics.rate - 2 * Theme.marqueeHold)
                }
            }

            Layer {
                on: root.mode === "gap"

                NoteGlyph {
                    anchors.centerIn: parent
                    kind: "eighth"
                }
            }

            Layer {
                on: root.mode === "nolyrics"

                NoteGlyph {
                    anchors.centerIn: parent
                    kind: "beamed"
                }
            }

            Layer {
                on: root.mode === "video"

                NoteGlyph {
                    anchors.centerIn: parent
                    kind: "video"
                }
            }

            Layer {
                on: root.mode === "player"

                NoteGlyph {
                    anchors.centerIn: parent
                    kind: "player"
                }
            }

            Layer {
                on: root.mode === "alert"

                AlertView {
                    anchors.centerIn: parent
                    width: Theme.alertWidth
                }
            }
        }

        // ── waveform: the real level of what the speakers play ──
        MediaPart {
            anchors.right: parent.right
            anchors.rightMargin: root.ear + root.edge
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: -Theme.waveLift
            width: root.tile
            height: Math.round(root.tile * 0.75)

            LiveWave {
                anchors.fill: parent
                live: root.media && root.isPlaying && !root.asleep
            }
        }

        // ── file copies and downloads: a line along the notch's edge ──
        // between its round corners, under the art and the waveform
        JobLine {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: root.ear + Theme.notchCorner
            anchors.rightMargin: root.ear + Theme.notchCorner
            anchors.bottom: root.bottomEdge ? undefined : parent.bottom
            anchors.top: root.bottomEdge ? parent.top : undefined
            anchors.bottomMargin: Theme.jobLineInset
            anchors.topMargin: Theme.jobLineInset
            height: Theme.jobLineHeight
        }

        // only the notch opens the popup; the dots and the empty sides don't.
        // entering it opens it at once. clicks do nothing: no buttons are
        // accepted (they fall through to the panel), and the pointer stays
        // the plain arrow, since there's nothing to click. touching it is
        // also what puts away a timer's "done" alert
        MouseArea {
            id: notchMa
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
            onEntered: if (root.hoverArmed) {
                Alerts.dismissTimer();
                root.openRequested();
            }
            onExited: root.hoverArmed = true
        }
    }
}
