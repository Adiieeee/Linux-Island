pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import "."

// the panel island's outline: a notch hanging from the screen's top edge,
// like a laptop's or an iPhone X's. flat along the top, round bottom corners
// (radius), and at each top corner a concave flare (ear) that curves the
// side out into the screen edge, so the ears take `ear` px on each side of
// the body. CurveRenderer antialiases without layer.enabled (hard rule 3).
//
// a running timer draws its progress along the edge (progress, edge()).
//
// it can be tinted with the album art's colours, the way the media card in
// the control center is: three soft blobs in the cover's palette under a
// dark veil that keeps white text readable. each layer is one more
// ShapePath over the same outline, so the colour stays inside the notch's
// curves with no clip or mask (a layer would be needed for that, and
// layer effects crash plasmashell)
Shape {
    id: shp

    property color fill: Theme.surface
    property real radius: Theme.notchCorner
    property real ear: Theme.notchEar
    // flat side at the bottom instead, for a panel on the screen's bottom edge
    property bool flipped: false

    // the cover's three colours (MediaCard.tonos), and how much they show:
    // 0 = plain fill, 1 = tinted like the media card
    property var tones: []
    property real tint: 0

    Behavior on tint {
        NumberAnimation {
            duration: Theme.durLong
            easing.type: Easing.Bezier
            easing.bezierCurve: Theme.emphasizedDecel
        }
    }

    // a body too narrow or short for the full radius gets a smaller one
    readonly property real r: Math.max(0, Math.min(shp.radius, (shp.width - 2 * shp.ear) / 2, shp.height - shp.ear))

    // ── the timer along the edge ──
    // Countdown.fraction, 1 → 0, or -1 for none. a line just inside the
    // outline (its edge flush with the notch's), from the middle of the
    // bottom out to both top tips, shrinking from the tips back to the
    // middle as the time runs out. the time gone stays as a faint track.
    // steps once a second with the countdown, never animated: a running
    // animation would redraw the panel at the display's rate
    property real progress: -1
    property color progressColor: Theme.fg
    readonly property real lineWidth: Theme.timerEdge

    // SVG path data for the part of the edge `f` (0..1) covers: `f` of each
    // side's length, measured from the bottom's middle. each side: the
    // bottom's straight part, the round corner, the straight side, and the
    // ear's arc up to the screen edge (y 0). the line's centre runs half its
    // width inside the outline, so the arcs' radii change by that much: the
    // corner's shrinks, the ear's (whose fill is outside its circle) grows,
    // and the ear's arc stops where it reaches y 0. one path from the left
    // end through the middle to the right end: two runs meeting in the
    // middle left a seam there
    function edge(f: real): string {
        if (f <= 0 || shp.width <= 0 || shp.height <= 0)
            return "";
        const w = shp.width, h = shp.height, e = shp.ear, r = shp.r, half = shp.lineWidth / 2;
        const rb = Math.max(0, r - half), rd = e + half;
        const tip = rd > 0 ? Math.asin(Math.min(1, e / rd)) : 0;
        const segs = [
            { kind: "line", len: Math.max(0, w / 2 - e - r), x1: e + r, y1: h - half },
            { kind: "arc", len: rb * Math.PI / 2, cx: e + r, cy: h - r, rad: rb, a0: Math.PI / 2, dir: 1 },
            { kind: "line", len: Math.max(0, h - r - e), x1: e + half, y1: e },
            { kind: "arc", len: rd * tip, cx: 0, cy: e, rad: rd, a0: 0, dir: -1 }
        ];
        let total = 0;
        for (const s of segs)
            total += s.len;

        // the left side's steps out from the middle: where each ends, and for
        // an arc its radius and SVG sweep (1 = clockwise on screen)
        const steps = [];
        let left = f * total;
        let x = w / 2, y = h - half;
        for (const s of segs) {
            if (left <= 0)
                break;
            const part = Math.min(1, s.len > 0 ? left / s.len : 1);
            if (s.kind === "line") {
                x += (s.x1 - x) * part;
                y += (s.y1 - y) * part;
                steps.push({ x: x, y: y, rad: 0, sweep: 0 });
            } else if (s.rad > 0) {
                const a = s.a0 + s.dir * (s.len > 0 ? part * s.len / s.rad : 0);
                x = s.cx + s.rad * Math.cos(a);
                y = s.cy + s.rad * Math.sin(a);
                steps.push({ x: x, y: y, rad: s.rad, sweep: s.dir > 0 ? 1 : 0 });
            }
            left -= s.len;
        }
        if (steps.length === 0)
            return "";

        const cmd = (st, px, py, sweep) => st.rad > 0 ? `A ${st.rad} ${st.rad} 0 0 ${sweep} ${px} ${py} ` : `L ${px} ${py} `;
        // in from the left end to the middle: each step backwards, its arc
        // turning the other way
        const last = steps[steps.length - 1];
        let d = `M ${last.x} ${last.y} `;
        for (let i = steps.length - 1; i >= 0; i--) {
            const to = i > 0 ? steps[i - 1] : { x: w / 2, y: h - half };
            d += cmd(steps[i], to.x, to.y, 1 - steps[i].sweep);
        }
        // out to the right end: the left side mirrored, its arcs turning the
        // other way too
        for (const st of steps)
            d += cmd(st, w - st.x, st.y, 1 - st.sweep);
        return d;
    }

    // the outline as SVG path data, shared by every layer. arcs: sweep 1 is
    // clockwise on screen (the ears), 0 counterclockwise (the bottom corners)
    readonly property string outline: {
        const w = shp.width, h = shp.height, e = shp.ear, r = shp.r;
        return `M 0 0 A ${e} ${e} 0 0 1 ${e} ${e} L ${e} ${h - r} A ${r} ${r} 0 0 0 ${e + r} ${h} L ${w - e - r} ${h} A ${r} ${r} 0 0 0 ${w - e} ${h - r} L ${w - e} ${e} A ${e} ${e} 0 0 1 ${w} 0 Z`;
    }

    preferredRendererType: Shape.CurveRenderer
    transform: Scale {
        origin.y: shp.height / 2
        yScale: shp.flipped ? -1 : 1
    }

    // one blob of colour: a radial gradient centred at cx (a fraction of the
    // width). size, places and stacking copy the media card's blobs, so the
    // island looks like the card: each is 1.4 times the width across (radius
    // 0.7), centred where the card's blob is halfway along its path, stacked
    // in the card's order (tones[0] at the bottom, mostly covered by the
    // other two). an earlier layout (smaller blobs, tones[0] alone at the
    // left end) showed colours the card hides, e.g. a blue the card covered
    // with tan and maroon. the card's blobs move and these don't, so the two
    // match on average, not frame by frame. the stops follow the card's
    // curve, 1 - e^(-1.15·(1 - t²)): it fills
    // most of the blob and only fades to nothing at the edge
    component Blob: ShapePath {
        id: blob
        property real cx: 0.5
        property color tone: Theme.surface
        readonly property real a: shp.tint

        strokeWidth: -1
        fillGradient: RadialGradient {
            centerX: shp.width * blob.cx
            centerY: shp.height / 2
            centerRadius: shp.width * 0.7
            focalX: centerX
            focalY: centerY

            GradientStop {
                position: 0
                color: Qt.alpha(blob.tone, 0.683 * blob.a)
            }
            GradientStop {
                position: 0.25
                color: Qt.alpha(blob.tone, 0.660 * blob.a)
            }
            GradientStop {
                position: 0.5
                color: Qt.alpha(blob.tone, 0.578 * blob.a)
            }
            GradientStop {
                position: 0.75
                color: Qt.alpha(blob.tone, 0.394 * blob.a)
            }
            GradientStop {
                position: 0.9
                color: Qt.alpha(blob.tone, 0.196 * blob.a)
            }
            GradientStop {
                position: 1
                color: Qt.alpha(blob.tone, 0)
            }
        }

        PathSvg {
            path: shp.outline
        }
    }

    ShapePath {
        fillColor: shp.fill
        strokeWidth: -1

        PathSvg {
            path: shp.outline
        }
    }

    // MediaCard's blobs travel 0.15 ↔ 0.55, 0.75 ↔ 0.35 and 0.45 ↔ 0.85 of
    // the width
    Blob {
        cx: 0.35
        tone: shp.tones[0] ?? shp.fill
    }
    Blob {
        cx: 0.55
        tone: shp.tones[1] ?? shp.fill
    }
    Blob {
        cx: 0.65
        tone: shp.tones[2] ?? shp.fill
    }

    // dark veil, as on the media card, so white text stays readable
    ShapePath {
        fillColor: Qt.alpha(Theme.surfaceAlt, 0.45 * shp.tint)
        strokeWidth: -1

        PathSvg {
            path: shp.outline
        }
    }

    // ── the timer along the edge: the time gone, faint, then what's left ──
    ShapePath {
        fillColor: "transparent"
        strokeColor: shp.progress >= 0 ? Qt.alpha(Theme.fg, Theme.notchTrackAlpha) : "transparent"
        strokeWidth: shp.progress >= 0 ? shp.lineWidth : -1
        capStyle: ShapePath.FlatCap
        joinStyle: ShapePath.RoundJoin

        PathSvg {
            path: shp.progress >= 0 ? shp.edge(1) : ""
        }
    }

    ShapePath {
        fillColor: "transparent"
        strokeColor: shp.progress > 0 ? shp.progressColor : "transparent"
        strokeWidth: shp.progress > 0 ? shp.lineWidth : -1
        capStyle: ShapePath.FlatCap
        joinStyle: ShapePath.RoundJoin

        PathSvg {
            path: shp.progress > 0 ? shp.edge(shp.progress) : ""
        }
    }
}
