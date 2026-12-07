pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import "."

// the countdown (Countdown.qml) as a ring that empties clockwise from the
// top, with what's left inside: the minutes, rounded up, then the seconds
// in the last minute. in the notch where the waveform goes while a song
// plays, small and without a number beside the time in the notch's middle,
// and big in TimerPanel. dim while paused, as the waveform is. a Shape with
// CurveRenderer: antialiased without a layer (hard rule 3)
Item {
    id: root

    property real size: 24
    property real thickness: Math.max(2, Math.round(root.size * 0.09))
    property real fraction: Countdown.fraction
    property bool showLabel: true
    property string label: Countdown.secondsLeft >= 60 ? String(Math.ceil(Countdown.secondsLeft / 60)) : String(Countdown.secondsLeft)
    property real labelSize: Math.round(root.size * 0.42)
    property color color: Countdown.paused ? Theme.fgFaint : Theme.fg

    implicitWidth: root.size
    implicitHeight: root.size

    // the ring steps once a second; eased in between
    property real shown: root.fraction
    Behavior on shown {
        NumberAnimation {
            duration: Theme.durMedium
            easing.type: Easing.Bezier
            easing.bezierCurve: Theme.standard
        }
    }

    readonly property real radius: (root.size - root.thickness) / 2

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        // the time gone, faint
        ShapePath {
            fillColor: "transparent"
            strokeColor: Qt.alpha(Theme.fg, Theme.timerTrackAlpha)
            strokeWidth: root.thickness

            PathAngleArc {
                centerX: root.size / 2
                centerY: root.size / 2
                radiusX: root.radius
                radiusY: root.radius
                startAngle: -90
                sweepAngle: 360
            }
        }

        // the time left: ends at the top, its start runs clockwise after
        // the hand of a clock
        ShapePath {
            fillColor: "transparent"
            strokeColor: root.shown > 0.002 ? root.color : "transparent"
            strokeWidth: root.thickness
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: root.size / 2
                centerY: root.size / 2
                radiusX: root.radius
                radiusY: root.radius
                startAngle: -90 + 360 * (1 - root.shown)
                sweepAngle: 360 * root.shown
            }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: root.showLabel
        text: root.label
        color: root.color
        font.family: Theme.fontDots
        font.features: Theme.numFeatures
        font.pixelSize: root.labelSize
        font.weight: Font.Bold
    }
}
