import QtQuick
import org.kde.plasma.private.mpris as Mpris

// where a player is in its track, for the times on show (the media card, a
// voice note in the notch). MPRIS only gives the position when asked, so it's
// the last reported one plus the time since, times the rate, as in Lyrics
Item {
    id: root

    property var player: null
    // the time is on screen. off, nothing ticks and the player isn't asked:
    // Plasma keeps the popup's items after it closes
    property bool shown: false

    readonly property bool playing: (root.player?.playbackStatus ?? 0) === Mpris.PlaybackStatus.Playing
    // mpris usa microsegundos, acá todo en segundos
    readonly property real length: (root.player?.length ?? 0) / 1000000
    readonly property bool timed: root.length > 0

    // where the player is now: the last reported position plus the time
    // since, times the rate, so a seek lands where it's aimed (the position
    // is only asked for once a second). basePlaying is whether it was playing
    // from then on: a pause keeps where it got to
    property real basePos: 0
    property double baseAt: 0
    property bool basePlaying: false

    // the player's own position in seconds, read from it each time: a
    // binding on it may not have caught up yet inside the same signal
    function reported(): real {
        return (root.player?.position ?? 0) / 1000000;
    }
    function rebase(pos: real): void {
        root.basePos = pos;
        root.baseAt = Date.now();
        root.basePlaying = root.playing;
    }
    function playhead(): real {
        const since = root.basePlaying ? (Date.now() - root.baseAt) / 1000 * (root.player?.rate ?? 1) : 0;
        return Math.max(0, Math.min(root.length, root.basePos + since));
    }

    Connections {
        target: root.player
        function onPositionChanged() {
            root.rebase(root.reported());
            root.correct();
        }
        // a new track: from its own start, not the last one's position
        function onTrackChanged() {
            root.rebase(root.reported());
            root.showPos();
        }
        function onRateChanged() {
            root.rebase(root.playhead());
            root.showPos();
        }
    }
    // another player: the time on show starts from where the new one is
    onPlayerChanged: {
        root.rebase(root.reported());
        root.showPos();
    }
    onPlayingChanged: {
        root.rebase(root.playhead());
        root.showPos();
    }

    // ── the time on show ──
    // the playhead, stepped on at each of the song's whole seconds by a
    // single-shot timer (as Lyrics does for its lines). shown as each answer
    // came in, the seconds stepped whenever one arrived: this clock asks every
    // second and the lyrics every 5 s, so every fifth second or so one came
    // early and the next one late. now an answer only corrects the playhead,
    // and shows at once only for a jump (a seek) or while paused
    property real shownPos: 0

    function showPos(): void {
        root.shownPos = root.playhead();
        root.nextSecond();
    }

    function correct(): void {
        const now = root.playhead();
        if (!root.basePlaying || Math.abs(now - root.shownPos) > 1)
            root.shownPos = now;
        root.nextSecond();
    }

    function nextSecond(): void {
        secondTick.stop();
        if (!root.basePlaying || !root.shown || !root.timed)
            return;
        const at = root.playhead();
        const rate = Math.max(0.01, root.player?.rate ?? 1);
        // a few ms past the turn, so the new second is the one shown
        secondTick.interval = Math.max(20, Math.round((Math.floor(at) + 1 - at) / rate * 1000) + 10);
        secondTick.start();
    }

    Timer {
        id: secondTick
        onTriggered: root.showPos()
    }

    onShownChanged: root.showPos()
    onTimedChanged: root.nextSecond()

    // refresca posición mientras suena
    // only while the time is on screen: hidden, it asked the player for its
    // position every second for nothing (the island's lyrics resync on their
    // own). at once when it shows, so the progress bar starts right
    Timer {
        interval: 1000
        running: root.player !== null && root.playing && root.shown
        repeat: true
        triggeredOnStart: true
        onTriggered: root.player?.updatePosition()
    }
}
