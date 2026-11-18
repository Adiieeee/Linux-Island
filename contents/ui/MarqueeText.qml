import QtQuick
import "."

// one line of text in a fixed width. centred when it fits; when it doesn't,
// it waits Theme.marqueeHold, slides once until its end shows (over scrollMs)
// and stays there. the slide starts over when the text, the width or
// scrollMs change. with loop on it slides back and forth instead, resting
// Theme.marqueeLoopHold at each end, for as long as it runs, and running
// off eases it back to its start
Item {
    id: root

    property alias text: label.text
    property alias color: label.color
    property alias font: label.font
    // how long the slide itself takes
    property int scrollMs: 3000
    // px per second; above 0 it sets the slide's time instead of scrollMs,
    // so a longer text doesn't slide faster
    property real speed: 0
    // off: at the left edge when it fits, like the lines around it
    property bool centred: true
    // slide back and forth instead of once (see the top)
    property bool loop: false
    // off: back to the start, no slide
    property bool running: true
    // the slide holds where it is (the song is paused) and goes on from
    // there, instead of jumping back to the start like running off does
    property bool paused: false

    readonly property real overflow: Math.max(0, label.implicitWidth - root.width)
    readonly property int slideMs: Math.max(1, root.speed > 0 ? root.overflow * 1000 / root.speed : root.scrollMs)
    property real offset: 0

    implicitHeight: label.implicitHeight
    clip: true

    Text {
        id: label
        anchors.verticalCenter: parent.verticalCenter
        x: root.overflow > 0 ? -root.offset : root.centred ? (root.width - implicitWidth) / 2 : 0
        color: Theme.fg
        font.family: Theme.font
        textFormat: Text.PlainText
    }

    SequentialAnimation {
        id: slide

        PauseAnimation {
            duration: Theme.marqueeHold
        }
        NumberAnimation {
            target: root
            property: "offset"
            from: 0
            to: root.overflow
            duration: root.slideMs
            easing.type: Easing.InOutSine
        }
    }

    // the first wait is the short one: it starts when the pointer comes onto
    // the media card, and should answer soon
    SequentialAnimation {
        id: sweep

        PauseAnimation {
            duration: Theme.marqueeHold
        }
        SequentialAnimation {
            loops: Animation.Infinite

            NumberAnimation {
                target: root
                property: "offset"
                from: 0
                to: root.overflow
                duration: root.slideMs
                easing.type: Easing.InOutSine
            }
            PauseAnimation {
                duration: Theme.marqueeLoopHold
            }
            NumberAnimation {
                target: root
                property: "offset"
                from: root.overflow
                to: 0
                duration: root.slideMs
                easing.type: Easing.InOutSine
            }
            PauseAnimation {
                duration: Theme.marqueeLoopHold
            }
        }
    }

    // a loop stopped halfway (the pointer left the card) goes back to the
    // start in one smooth move, not a jump
    NumberAnimation {
        id: home
        target: root
        property: "offset"
        to: 0
        duration: Theme.durLong
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.emphasizedDecel
    }

    function restart(): void {
        slide.stop();
        sweep.stop();
        home.stop();
        if (root.running && root.overflow > 0) {
            root.offset = 0;
            const anim = root.loop ? sweep : slide;
            anim.start();
            if (root.paused)
                anim.pause();
        } else if (root.loop && root.overflow > 0 && root.offset > 0) {
            home.start();
        } else {
            root.offset = 0;
        }
    }

    // set by hand: a bound `paused` on a stopped animation makes Qt warn
    onPausedChanged: {
        const anim = root.loop ? sweep : slide;
        if (!anim.running)
            return;
        if (root.paused)
            anim.pause();
        else
            anim.resume();
    }

    onTextChanged: Qt.callLater(root.restart)
    onOverflowChanged: Qt.callLater(root.restart)
    onSlideMsChanged: Qt.callLater(root.restart)
    onRunningChanged: Qt.callLater(root.restart)
    onLoopChanged: Qt.callLater(root.restart)
}
