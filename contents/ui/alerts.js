.pragma library

// helpers for Alerts.qml (bluetoothIcon is the Bluetooth panel's too):
// plain functions, no QML, so they can be tested on their own

// the clipboard's preview: the first line with something on it, its runs
// of spaces and tabs as one space. the notch has room for one line; the
// rest is cut off with an ellipsis where it's drawn
function preview(text) {
    var lines = String(text || "").split(/\r?\n/);
    for (var i = 0; i < lines.length; i++) {
        var line = lines[i].replace(/\s+/g, " ").trim();
        if (line !== "")
            return line;
    }
    return "";
}

// a Bluetooth device's freedesktop icon name (BluezQt's Device.icon:
// "audio-headset", "input-gaming", "phone"...) as a Material Symbols name,
// or fallback for a type it doesn't know. the connect alert and the
// Bluetooth panel (ConnPanel) both draw it. bluez can't tell earbuds from
// a headset (both "audio-headset"), so both are headphones; "audio-card"
// is its name for any other audio device, mostly speakers
function bluetoothIcon(iconName, fallback) {
    var name = String(iconName || "");
    if (/headset|headphone/.test(name))
        return "headphones";
    if (/speaker|audio-card/.test(name))
        return "speaker";
    if (/mouse/.test(name))
        return "mouse";
    if (/keyboard/.test(name))
        return "keyboard";
    if (/joystick|gaming|gamepad|joypad/.test(name))
        return "stadia_controller";
    if (/phone/.test(name))
        return "smartphone";
    if (/computer|laptop/.test(name))
        return "computer";
    if (/watch/.test(name))
        return "watch";
    return fallback || "bluetooth_connected";
}

// the battery levels that alert on the way down, highest first
var LOW_LEVELS = [20, 10];

// the low level the battery just went down to (20 or 10), or 0: only on
// battery, and only when it crosses one (from above it to at or under it),
// so each level alerts once on the way down. before < 0: no reading yet
function lowCrossing(before, now, onBattery) {
    if (!onBattery || before < 0)
        return 0;
    for (var i = LOW_LEVELS.length - 1; i >= 0; i--) {
        var level = LOW_LEVELS[i];
        if (before > level && now <= level)
            return level;
    }
    return 0;
}
