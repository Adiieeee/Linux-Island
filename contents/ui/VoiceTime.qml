import QtQuick
import "."

// the notch's middle while a WhatsApp voice note plays or is paused: what's
// left of it and how long it is ("−0:33 / 0:45"), in the date's style. the
// left part is bold, the length lighter, so the one counting down stands out
Item {
    id: root

    // the voice note's player; null freezes the last time shown, so it
    // doesn't jump to zero while the notch fades it out
    property var player: null
    // on screen (the mode, and the notch's window: a hidden one keeps its
    // items)
    property bool shown: false

    property int totalSec: 0
    property int leftSec: 0

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    function fmt(seconds: int): string {
        const s = seconds % 60;
        return Math.floor(seconds / 60) + ":" + (s < 10 ? "0" : "") + s;
    }

    // whole seconds, so the two always add up to what the card shows as played
    function refresh(): void {
        // not clock.timed: it may not have caught up with the length yet
        if (clock.length <= 0)
            return;
        root.totalSec = Math.floor(clock.length);
        root.leftSec = Math.max(0, root.totalSec - Math.floor(clock.shownPos));
    }

    PlayClock {
        id: clock
        player: root.player
        shown: root.shown && (root.Window.window?.visible ?? false)
        onShownPosChanged: root.refresh()
        onLengthChanged: root.refresh()
    }

    // as wide as the whole length takes, so the notch doesn't shrink as the
    // time left loses a digit (10:00 → 9:59)
    TextMetrics {
        id: molde
        font: leftText.font
        text: "\u2212" + root.fmt(root.totalSec).replace(/\d/g, "0")
    }

    Row {
        id: row
        anchors.centerIn: parent

        Text {
            id: leftText
            width: Math.ceil(molde.advanceWidth)
            horizontalAlignment: Text.AlignRight
            text: "\u2212" + root.fmt(root.leftSec)
            color: Theme.fg
            font.family: Theme.fontDots
            font.features: Theme.numFeatures
            font.pixelSize: Theme.bodySmall
            font.weight: Font.Bold
        }

        Text {
            text: " / " + root.fmt(root.totalSec)
            color: Theme.fg
            font.family: Theme.fontDots
            font.features: Theme.numFeatures
            font.pixelSize: Theme.bodySmall
            font.weight: Font.Medium
        }
    }
}
