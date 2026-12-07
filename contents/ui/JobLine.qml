import QtQuick
import "."

// file copies and downloads in progress (Jobs.qml) as a thin line along
// the notch's bottom edge (its top edge on a bottom panel), filling from
// left to right. when the last one ends it runs full, holds a moment and
// fades out; no alert. a job that gives no percentage leaves the faint
// track alone
Item {
    id: root

    property bool running: Jobs.running
    property real fraction: Jobs.fraction

    // the last job just ended: full for a moment, then fade
    property bool holding: false
    onRunningChanged: {
        root.holding = !root.running;
        if (root.holding)
            hold.restart();
    }

    Timer {
        id: hold
        interval: Theme.durMedium + Theme.jobDoneHold
        onTriggered: root.holding = false
    }

    opacity: root.running || root.holding ? 1 : 0
    visible: opacity > 0

    Behavior on opacity {
        NumberAnimation {
            duration: Theme.durMedium
            easing.type: Easing.Bezier
            easing.bezierCurve: Theme.emphasizedDecel
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Qt.alpha(Theme.fg, Theme.notchTrackAlpha)
    }

    Rectangle {
        height: parent.height
        radius: height / 2
        color: Theme.fg
        width: parent.width * (root.running ? root.fraction : 1)

        // eased only while fully shown: a new job's line comes in at its
        // own level, not shrinking from the last one's full width
        Behavior on width {
            enabled: root.opacity === 1
            NumberAnimation {
                duration: Theme.durMedium
                easing.type: Easing.Bezier
                easing.bezierCurve: Theme.standard
            }
        }
    }
}
