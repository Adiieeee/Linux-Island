pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import "."

// a running timer on the panel, right of the island's clock (CompactPill):
// its time left (m:ss) in a capsule whose own
// outline is the progress, emptying clockwise from the top's middle like a
// clock's hand (the control center's TimerRing does the same around a
// circle). the time gone stays as a faint track; dim while paused. steps
// once a second with the countdown, unanimated: a running animation would
// redraw the panel at the display's rate. a Shape with CurveRenderer:
// antialiased without a layer (hard rule 3). it grows or shrinks with the
// bar as the clock does (ratio), its digits the clock's size
Item {
    id: root

    property real fraction: Countdown.fraction
    property color color: Countdown.paused ? Theme.fgFaint : Theme.fg
    readonly property real lineWidth: Theme.edgeLine
    // the bar's height over Theme.islandBaseHeight (CompactPill.sizeRatio)
    property real ratio: 1
    readonly property real pad: Math.round(Theme.timerPillPad * root.ratio)

    // as wide as the digits all zeros, so it doesn't move as they change
    implicitWidth: Math.ceil(metrics.advanceWidth) + 2 * root.pad
    implicitHeight: Math.round(Theme.timerPillHeight * root.ratio)

    TextMetrics {
        id: metrics
        font: label.font
        text: Countdown.clock.replace(/[0-9]/g, "0")
    }

    // SVG path data for `f` (0..1) of the capsule's outline, half a line
    // width inside it: from the top's middle, anticlockwise, so the part
    // gone opens clockwise from the top. each round end is two quarter
    // arcs (a half circle in one SVG arc is ambiguous). a full one is
    // closed, so its two ends don't leave a seam
    function outline(f: real): string {
        const w = root.width, h = root.height, half = root.lineWidth / 2;
        if (f <= 0 || w <= 0 || h <= 0)
            return "";
        const r = Math.max(0, h / 2 - half), cy = h / 2;
        const cx1 = Math.min(w / 2, h / 2), cx2 = Math.max(w / 2, w - h / 2);
        const straight = cx2 - cx1, quarter = r * Math.PI / 2;
        // lines: where they end; arcs: centre, from angle a0, anticlockwise
        const segs = [
            { len: straight / 2, x1: cx1, y1: half },
            { len: quarter, cx: cx1, a0: -Math.PI / 2 },
            { len: quarter, cx: cx1, a0: -Math.PI },
            { len: straight, x1: cx2, y1: h - half },
            { len: quarter, cx: cx2, a0: Math.PI / 2 },
            { len: quarter, cx: cx2, a0: 0 },
            { len: straight / 2, x1: w / 2, y1: half }
        ];
        let total = 0;
        for (const s of segs)
            total += s.len;

        let left = f * total;
        let x = w / 2, y = half;
        let d = `M ${x} ${y} `;
        for (const s of segs) {
            if (left <= 0)
                break;
            const part = Math.min(1, s.len > 0 ? left / s.len : 1);
            if (s.cx === undefined) {
                x += (s.x1 - x) * part;
                y += (s.y1 - y) * part;
                d += `L ${x} ${y} `;
            } else if (r > 0) {
                const a = s.a0 - part * Math.PI / 2;
                x = s.cx + r * Math.cos(a);
                y = cy + r * Math.sin(a);
                d += `A ${r} ${r} 0 0 0 ${x} ${y} `;
            }
            left -= s.len;
        }
        return f >= 1 ? d + "Z" : d;
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        // the time gone, faint
        ShapePath {
            fillColor: "transparent"
            strokeColor: Qt.alpha(Theme.fg, Theme.notchTrackAlpha)
            strokeWidth: root.lineWidth

            PathSvg {
                path: root.outline(1)
            }
        }

        // the time left
        ShapePath {
            fillColor: "transparent"
            strokeColor: root.fraction > 0 ? root.color : "transparent"
            strokeWidth: root.lineWidth
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin

            PathSvg {
                path: root.outline(root.fraction)
            }
        }
    }

    Text {
        id: label
        anchors.centerIn: parent
        text: Countdown.clock
        color: root.color
        font.family: Theme.fontDots
        font.features: Theme.numFeatures
        font.pixelSize: Math.round(Theme.islandClock * root.ratio)
        font.weight: Font.Bold
    }
}
