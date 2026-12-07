pragma Singleton

import QtQuick
import "."

// the countdown timer: set in the control center (TimerPanel, opened from
// the big clock), shown in the notch (its time, and its progress along the
// notch's edge: CompactPill, NotchShape). it counts from the moment
// it ends, not by adding up ticks, so it never drifts and a suspend in
// between is caught up at once. nothing ticks while no timer runs: one
// single-shot Timer is set for the next moment the whole seconds left
// change, as Lyrics does for its lines. not kept across a plasmashell
// restart
QtObject {
    id: root

    // the length it was started with, plus any minute added, in ms (the
    // ring's full circle); 0 = no timer
    property double total: 0
    // while running: when it ends, on Date.now()'s clock
    property double endsAt: 0
    property bool paused: false
    // ms left, refreshed as each second goes
    property double left: 0

    readonly property bool active: root.total > 0
    readonly property int secondsLeft: Math.ceil(root.left / 1000)
    // what's left as m:ss ("4:32", "25:00")
    readonly property string clock: Math.floor(root.secondsLeft / 60) + ":" + String(root.secondsLeft % 60).padStart(2, "0")
    // how much of the ring is still there, 1 → 0
    readonly property real fraction: root.total > 0 ? Math.max(0, Math.min(1, root.left / root.total)) : 0
    // the most it can be set to: 99:59
    readonly property int maxSeconds: 99 * 60 + 59

    // it ran out (not cancelled): Alerts shows it
    signal finished

    // KDE's alarm sound (Ocean, else the freedesktop theme's), rung once
    // when it runs out, through PipeWire, else PulseAudio. even in Do Not
    // Disturb: the user set it
    readonly property string soundCmd: 'f=/usr/share/sounds/ocean/stereo/alarm-clock-elapsed.oga; [ -e "$f" ] || f=/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga; pw-play "$f" || paplay "$f"'

    readonly property Timer tick: Timer {
        repeat: false
        onTriggered: root.update()
    }

    // the length last started: TimerPanel offers it again
    property int lastSeconds: 5 * 60

    function start(seconds: int): void {
        root.lastSeconds = Math.max(1, Math.min(root.maxSeconds, seconds));
        const ms = root.lastSeconds * 1000;
        root.total = ms;
        root.paused = false;
        root.endsAt = Date.now() + ms;
        root.update();
    }

    function pause(): void {
        if (!root.active || root.paused)
            return;
        root.update();
        root.tick.stop();
        root.paused = true;
    }

    function resume(): void {
        if (!root.active || !root.paused)
            return;
        root.endsAt = Date.now() + root.left;
        root.paused = false;
        root.update();
    }

    function cancel(): void {
        root.tick.stop();
        root.total = 0;
        root.paused = false;
        root.left = 0;
    }

    // add time to a running or paused timer, up to maxSeconds left. the
    // ring's circle grows with it when it would go past full
    function add(seconds: int): void {
        if (!root.active)
            return;
        const ms = Math.min(root.maxSeconds * 1000, root.left + seconds * 1000);
        root.left = ms;
        root.total = Math.max(root.total, ms);
        if (!root.paused) {
            root.endsAt = Date.now() + ms;
            root.update();
        }
    }

    // a typed length in seconds, or -1: minutes ("25"), or minutes and
    // seconds after a colon ("1:30", ":45", "5:"). seconds past 59
    // don't read; past maxSeconds it's maxSeconds
    function parse(text: string): int {
        const m = /^\s*(\d*)(?::(\d*))?\s*$/.exec(text ?? "");
        if (!m || (m[1] === "" && (m[2] ?? "") === ""))
            return -1;
        const min = m[1] === "" ? 0 : parseInt(m[1], 10);
        const sec = (m[2] ?? "") === "" ? 0 : parseInt(m[2], 10);
        if (sec > 59)
            return -1;
        const total = min * 60 + sec;
        return total > 0 ? Math.min(root.maxSeconds, total) : -1;
    }

    // what's left now, and the timer for the next whole second
    function update(): void {
        if (!root.active || root.paused)
            return;
        const ms = root.endsAt - Date.now();
        if (ms <= 0) {
            root.cancel();
            Exec.run(root.soundCmd);
            root.finished();
            return;
        }
        root.left = ms;
        // the seconds shown are rounded up: they change when what's left
        // reaches the next whole second down
        root.tick.interval = Math.max(1, ms - (Math.ceil(ms / 1000) - 1) * 1000);
        root.tick.restart();
    }
}
