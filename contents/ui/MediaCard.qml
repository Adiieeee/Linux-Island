import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.mpris as Mpris
import org.kde.taskmanager as TaskManager
import "."
import "windows.js" as Windows

// tarjeta del reproductor: carátula, controles, onda
// la onda no es audio real, es un patrón fijo por título de la pista
Item {
    id: root

    // the active player (the one playing) unless the arrows at the card's
    // edges picked another one (see Media.qml)
    readonly property var player: Media.cardPlayer
    readonly property bool active: player !== null

    // on screen: its window is up and nothing hides the card in it. Plasma
    // keeps the control center's items after its popup closes, and the game
    // panel hides this card with the floating notch still up
    readonly property bool shown: root.visible && (root.Window.window?.visible ?? false)

    // the art or the title was clicked and the player was asked to show
    // itself: the control center closes (ExpandedPanel → main.qml)
    signal raised

    // the game panel's card (over a fullscreen game): the colour blobs stand
    // still, so the overlay isn't redrawn every frame over the game, and a
    // click on the art or the title doesn't raise the player, which would
    // pull the game out of the way. both default to the control center's card
    property bool still: false
    property bool raisable: true

    // ── the player's window ──
    // the player being raised (an existing container, not created here)
    property var raising: null

    TaskManager.TasksModel {
        id: tasks
        groupMode: TaskManager.TasksModel.GroupDisabled
    }

    // bring the player's window to the front: windows.js picks it (its
    // process, else its app; the one demanding attention, else the one used
    // last)
    function activateWindow(p): void {
        if (!p)
            return;
        const best = Windows.pick(tasks, TaskManager.AbstractTasksModel, Number(p.instancePid ?? 0), p.desktopEntry ?? "", "");
        if (best)
            tasks.requestActivate(best);
    }

    // ── a skip in progress ──
    // after previous or next, both stay grey and can't be pressed until the
    // player reports the new track, so a second press doesn't land while a
    // browser is still loading. measured: YouTube (through the Plasma
    // Integration extension) reported the new title after ~470 ms and the
    // loaded video (its length) after ~870 ms; Spotify after 10-20 ms. at
    // least skipMin, so a double click doesn't skip twice; at most skipMax,
    // for a player that ignores the command (YouTube sometimes does)
    readonly property int skipMin: 400
    readonly property int skipMax: 1500
    property bool skipping: false
    property string skipFrom: ""
    property real skipLength: 0
    // previous past a song's first seconds restarts it instead (Spotify),
    // and the title stays: the buttons stayed grey for all of skipMax, and
    // the second press, the one that goes back a song, was lost. Spotify
    // reports the restart by no signal at all (measured: no Seeked, no
    // PropertiesChanged; Position reads 0 after ~55 ms), so during a skip
    // back the position is asked for every restartPoll ms, and a jump back
    // on the same track ends the skip at once, skipMin or not. not for a
    // browser (YouTube): it may zero the position before the next video's
    // title arrives, and its skips keep the full wait
    readonly property int restartPoll: 100
    property bool skipBack: false
    property real skipFromPos: 0
    // the new track is in: another title, and its length if the player
    // gives one (a browser sends the title first, the length once loaded)
    readonly property bool skipLanded: root.skipping && (root.player?.track ?? "") !== root.skipFrom && (root.length <= 0 || root.length !== root.skipLength)

    function skip(direction: int): void {
        const p = root.player;
        if (!p || root.skipping)
            return;
        root.skipFrom = p.track ?? "";
        root.skipLength = root.length;
        root.skipBack = direction < 0 && !Media.isBrowser(p);
        root.skipFromPos = root.playhead();
        root.skipping = true;
        skipMinTimer.restart();
        skipMaxTimer.restart();
        if (direction > 0)
            p.Next();
        else
            p.Previous();
    }

    function endSkip(): void {
        skipMinTimer.stop();
        skipMaxTimer.stop();
        root.skipping = false;
    }

    onSkipLandedChanged: {
        if (root.skipLanded && !skipMinTimer.running)
            root.endSkip();
    }
    // another player in the card: whatever it was waiting for is moot, and
    // the time on show starts from where the new one is
    onPlayerChanged: {
        root.endSkip();
        root.rebase(root.reported());
        root.showPos();
    }

    Timer {
        id: skipMinTimer
        interval: root.skipMin
        onTriggered: {
            if (root.skipLanded)
                root.endSkip();
        }
    }
    Timer {
        id: skipMaxTimer
        interval: root.skipMax
        onTriggered: root.endSkip()
    }
    Timer {
        interval: root.restartPoll
        running: root.skipping && root.skipBack
        repeat: true
        onTriggered: root.player?.updatePosition()
    }

    // shuffle and repeat, as the player reports them. Unknown = the player
    // doesn't have them (browsers usually), and the buttons stay hidden
    readonly property int shuffle: player?.shuffle ?? Mpris.ShuffleStatus.Unknown
    readonly property int loop: player?.loopStatus ?? Mpris.LoopStatus.Unknown

    // a small round toggle beside the transport buttons: white with a dot
    // under it while on, the card's dim grey while off
    component ModeButton: Rectangle {
        id: mb

        property string icon: ""
        property bool on: false
        signal activated

        width: 28
        height: 28
        radius: height / 2
        anchors.verticalCenter: parent.verticalCenter
        color: mbMa.containsMouse ? Qt.alpha(Theme.fg, Theme.stateHover) : Qt.alpha(Theme.fg, 0)
        scale: mbMa.pressed ? 0.94 : mbMa.containsMouse ? 1.08 : 1.0

        Behavior on color {
            ColorAnimation {
                duration: Theme.durShort
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Theme.durShort
                easing.type: Easing.Bezier
                easing.bezierCurve: Theme.emphasizedDecel
            }
        }

        Text {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -1
            text: mb.icon
            color: mb.on ? Theme.fg : Theme.fgFaint
            font.family: Theme.fontIcons
            font.pixelSize: 16
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 2
            width: 3
            height: 3
            radius: 1.5
            color: Theme.fg
            visible: mb.on
        }

        MouseArea {
            id: mbMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: mb.activated()
        }
    }

    // room for the arrows at both edges, only with more than one player
    property int side: Media.canStep ? 22 : 0
    Behavior on side {
        NumberAnimation {
            duration: Theme.durMedium
            easing.type: Easing.Bezier
            easing.bezierCurve: Theme.emphasized
        }
    }

    readonly property bool isPlaying: (player?.playbackStatus ?? 0) === Mpris.PlaybackStatus.Playing

    // plasma ya manda la url de la carátula resuelta
    readonly property string artUrl: player?.artUrl ?? ""

    // icono de la app si no hay carátula
    readonly property string appIcon: player?.iconName ?? ""

    // mpris usa microsegundos, acá todo en segundos
    readonly property real length: (player?.length ?? 0) / 1000000
    readonly property real progress: length > 0 ? Math.max(0, Math.min(1, shownPos / length)) : 0
    // the player reports where it is and how long the track is. a browser
    // doesn't always: Zen's own MPRIS player with YouTube reports position 0
    // and no length on some videos, and on the others stops reporting both
    // after any seek (measured: 56 s, Seek +3 s, then 0 s and no length from
    // then on, while the video plays on). the bar then jumped to the start.
    // without a length it's plain and can't be clicked, and the times are
    // hidden. the Plasma Integration browser extension reports the video's
    // real time (see README)
    readonly property bool timed: length > 0
    readonly property bool canSkip: (player?.canGoPrevious ?? false) || (player?.canGoNext ?? false)

    // where the player is now: the last reported position plus the time
    // since, times the rate, as in Lyrics, so a seek lands where it's aimed
    // (the position is only asked for once a second). basePlaying is
    // whether it was playing from then on: a pause keeps where it got to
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
        root.basePlaying = root.isPlaying;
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
            if (root.skipping && root.skipBack && (root.player?.track ?? "") === root.skipFrom && root.reported() < root.skipFromPos - 1)
                root.endSkip();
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
    onIsPlayingChanged: {
        root.rebase(root.playhead());
        root.showPos();
    }

    // ── the time on show ──
    // the playhead, stepped on at each of the song's whole seconds by a
    // single-shot timer (as Lyrics does for its lines). shown as each answer
    // came in, the seconds stepped whenever one arrived: this card asks every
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

    // MPRIS here only seeks relative to where the player is (no SetPosition)
    function seekTo(seconds: real): void {
        const p = root.player;
        if (!p || !root.timed)
            return;
        p.Seek(Math.round((seconds - root.playhead()) * 1000000));
        p.updatePosition();
    }

    // refresca posición mientras suena
    // only while the card is on screen: hidden, it asked the player for its
    // position every second for nothing (the island's lyrics resync on their
    // own). at once when it shows, so the progress bar starts right
    Timer {
        interval: 1000
        running: root.active && root.isPlaying && root.shown
        repeat: true
        triggeredOnStart: true
        onTriggered: root.player?.updatePosition()
    }

    function fmt(seconds) {
        if (!seconds || seconds < 0)
            return "0:00";
        const m = Math.floor(seconds / 60);
        const s = Math.floor(seconds % 60);
        return m + ":" + (s < 10 ? "0" : "") + s;
    }

    implicitHeight: 118

    // the cover's three colours, worked out in the panel's window (see
    // CoverTones): read here, in the hidden popup, they stayed grey until it
    // was opened. grey until the first ones arrive
    readonly property var tonos: Media.cardTones.length === 3 ? Media.cardTones : ["#808080", "#808080", "#808080"]
    // how strong the cover's main colour is under the blobs (fondo.wash)
    readonly property real washAlpha: 0.4

    Item {
        id: card
        anchors.fill: parent
        readonly property real radius: Theme.shapeLg
        clip: true

        // ── manchas de color ──
        // three blobs in the cover's colours drifting behind the card. each
        // is a radial gradient filling the card's own rounded outline (one
        // ShapePath each in `fondo` below, as the notch's tint), so the
        // colour stays inside the card's corners with no clip or mask: clip
        // doesn't round, a layer would (and MultiEffect/layer crash
        // plasmashell), and the corners painted over them in the island's
        // colour before would show as dark squares on the glass.
        // the items below only carry the blobs' moving centres
        Item {
            id: liquido
            anchors.fill: parent
            // the blobs' paths are measured from here, one radius in (where
            // the old clipped canvas sat), so they swing where they did
            anchors.margins: card.radius
            visible: root.artUrl !== ""

            // the control center's popup is on screen. Qt keeps animating
            // items in a hidden window (measured: ~144 updates a second
            // with the window hidden), so the blobs pause while it's closed,
            // and while there's no cover. always running, only paused
            // toggles: running: false would restart the swing from its
            // start, and Qt ignores paused while an animation isn't running
            // ("setPaused() cannot be used"), so a cover arriving with the
            // popup closed set it going unseen
            readonly property bool shown: liquido.Window.window?.visible ?? false

            component Mancha: Item {
                id: mancha
                property int periodo: 9000
                property real desdeX: 0
                property real hastaX: 0
                property real desdeY: 0
                property real hastaY: 0
                // where each swing is, 0 → 1 over one there-and-back
                property real faseX: 0
                property real faseY: 0

                // más ancha que la tarjeta, así se ven como una sola masa y no tres manchas
                width: card.width * 1.4
                height: width
                // cada mancha va y viene sola, tiempos distintos para que no se repita
                // the centre swings from desde to hasta and back, eased as
                // InOutSine both ways: (1 - cos 2πt) / 2. bound to a phase,
                // not animated on x and y: an animation on x took its start
                // from a stale x, and every blob jumped to the card's top
                // left corner the moment it began, then took its 10-20 s
                // swing to come back, the card grey on the right meanwhile
                x: mancha.desdeX + (mancha.hastaX - mancha.desdeX) * (1 - Math.cos(2 * Math.PI * mancha.faseX)) / 2 - mancha.width / 2
                y: mancha.desdeY + (mancha.hastaY - mancha.desdeY) * (1 - Math.cos(2 * Math.PI * mancha.faseY)) / 2 - mancha.height / 2

                NumberAnimation on faseX {
                    from: 0
                    to: 1
                    duration: mancha.periodo * 2
                    loops: Animation.Infinite
                    running: true
                    paused: !liquido.visible || !liquido.shown || root.still
                }
                NumberAnimation on faseY {
                    from: 0
                    to: 1
                    duration: mancha.periodo * 2.8
                    loops: Animation.Infinite
                    running: true
                    paused: !liquido.visible || !liquido.shown || root.still
                }
            }

            Mancha {
                id: mancha0
                periodo: 9000
                desdeX: card.width * 0.15
                hastaX: card.width * 0.55
                desdeY: card.height * 0.15
                hastaY: card.height * 0.8
            }
            Mancha {
                id: mancha1
                periodo: 12000
                desdeX: card.width * 0.75
                hastaX: card.width * 0.35
                desdeY: card.height * 0.85
                hastaY: card.height * 0.2
            }
            Mancha {
                id: mancha2
                periodo: 15000
                desdeX: card.width * 0.45
                hastaX: card.width * 0.85
                desdeY: card.height * 0.35
                hastaY: card.height * 0.95
            }
        }

        Shape {
            id: fondo
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            // the card's rounded outline, shared by every layer
            readonly property string outline: {
                const w = fondo.width, h = fondo.height, r = Math.min(card.radius, w / 2, h / 2);
                return `M ${r} 0 L ${w - r} 0 A ${r} ${r} 0 0 1 ${w} ${r} L ${w} ${h - r} A ${r} ${r} 0 0 1 ${w - r} ${h} L ${r} ${h} A ${r} ${r} 0 0 1 0 ${h - r} L 0 ${r} A ${r} ${r} 0 0 1 ${r} 0 Z`;
            }

            // one blob, centred on its Mancha. the stops follow the curve the
            // canvas painted, 1 - e^(-1.15·(1 - t²)): it fills most of the
            // blob and only fades to nothing at the edge
            component Blob: ShapePath {
                id: blob
                // Item, not Mancha: typed as the inline component, the
                // assignment fails at run time ("Unable to assign Mancha to
                // ANON_QML_IC_Mancha"; found on branch notch-experiment)
                required property Item mancha
                required property color tone
                readonly property real a: liquido.visible ? 1 : 0

                // a new cover's colours fade in, not cut in
                Behavior on tone {
                    ColorAnimation {
                        duration: Theme.durLong
                    }
                }

                strokeWidth: -1
                fillGradient: RadialGradient {
                    centerX: liquido.x + blob.mancha.x + blob.mancha.width / 2
                    centerY: liquido.y + blob.mancha.y + blob.mancha.height / 2
                    centerRadius: blob.mancha.width / 2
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
                    path: fondo.outline
                }
            }

            // the card itself: macOS's grey on the glass
            ShapePath {
                fillColor: Theme.fillAlt
                strokeWidth: -1

                PathSvg {
                    path: fondo.outline
                }
            }

            // the cover's main colour over the whole card, under the blobs.
            // the blobs alone left the card grey wherever none was, as they
            // drift, so it was never all in the cover's colours
            property color wash: root.tonos[0]
            Behavior on wash {
                ColorAnimation {
                    duration: Theme.durLong
                }
            }
            ShapePath {
                fillColor: Qt.alpha(fondo.wash, liquido.visible ? root.washAlpha : 0)
                strokeWidth: -1

                PathSvg {
                    path: fondo.outline
                }
            }

            Blob {
                mancha: mancha0
                tone: root.tonos[0]
            }
            Blob {
                mancha: mancha1
                tone: root.tonos[1]
            }
            Blob {
                mancha: mancha2
                tone: root.tonos[2]
            }

            // velo oscuro para que el texto blanco se siga leyendo
            ShapePath {
                fillColor: Qt.alpha(Theme.surfaceAlt, liquido.visible ? 0.45 : 0)
                strokeWidth: -1

                PathSvg {
                    path: fondo.outline
                }
            }
        }

        // ── fila superior: carátula, título, controles ──
        Item {
            id: art
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.margins: 10
            anchors.leftMargin: 10 + root.side
            width: 46
            height: 46

            // casilla de fondo mientras no hay carátula
            Rectangle {
                anchors.fill: parent
                radius: Theme.shapeSm
                color: Theme.fillHigh
            }

            // loaded without showing, to tell whether the cover loaded (the
            // rounded copy below shows it)
            Image {
                id: artImg
                anchors.fill: parent
                source: root.artUrl
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
                sourceSize.width: 92
                sourceSize.height: 92
                visible: false
            }

            // shadowedimage redondea de verdad, un rectangle+clip la dejaba cuadrada
            Kirigami.ShadowedImage {
                anchors.fill: parent
                radius: Theme.shapeSm
                source: root.artUrl
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: 92
                sourceSize.height: 92
                visible: artImg.status === Image.Ready
            }

            // firefox no manda miniatura por mpris, al menos mostramos el icono de la app
            Kirigami.Icon {
                anchors.centerIn: parent
                width: 26
                height: 26
                visible: artImg.status !== Image.Ready && root.appIcon !== ""
                source: root.appIcon
            }

            Text {
                anchors.centerIn: parent
                visible: artImg.status !== Image.Ready && root.appIcon === ""
                text: Icons.music
                color: Theme.mediaDim
                font.family: Theme.fontIcons
                font.pixelSize: 22
            }
        }

        Column {
            anchors.left: art.right
            anchors.leftMargin: 12
            anchors.right: controls.left
            anchors.rightMargin: 12
            anchors.verticalCenter: art.verticalCenter
            spacing: 1

            // a title too long for the card slides back and forth, so all
            // of it can be read. only on screen, and not in the game panel
            // (still), which mustn't redraw every frame over the game
            MarqueeText {
                width: parent.width
                text: Media.title(root.player) || Cfg.t("Nada reproduciéndose")
                color: Theme.fg
                font.family: Theme.font
                font.pixelSize: Theme.bodyMedium
                font.weight: Font.Medium
                centred: false
                loop: true
                speed: Theme.marqueeSpeed
                running: root.shown && !root.still
            }

            Text {
                width: parent.width
                text: root.player?.artist ?? ""
                color: Qt.alpha(Theme.fg, Theme.mediaArtistAlpha)
                font.family: Theme.font
                font.pixelSize: Theme.bodySmall
                elide: Text.ElideRight
                visible: text !== ""
            }
        }

        // ── open the player ──
        // a click on the art or the title asks the player to show itself
        // (MPRIS Raise): Spotify's window; Firefox-based browsers (Zen) also
        // switch to the tab that plays. on Wayland a browser isn't allowed
        // to bring its own window forward (KWin's focus stealing
        // prevention): Zen switched the tab but stayed behind. so a moment
        // later the card activates the player's window itself, through
        // Plasma's task manager, which plasmashell may do. players that
        // can't be raised (canRaise false) ignore the click
        MouseArea {
            anchors.left: art.left
            anchors.top: art.top
            anchors.bottom: art.bottom
            anchors.right: controls.left
            enabled: root.raisable && (root.player?.canRaise ?? false)
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                root.raising = root.player;
                root.player.Raise();
                raiseLater.restart();
            }
        }

        // after Raise has switched the tab, so a browser window that asked to
        // be shown is marked as demanding attention
        Timer {
            id: raiseLater
            interval: 250
            onTriggered: {
                root.activateWindow(root.raising);
                root.raising = null;
                root.raised();
            }
        }

        // ── controles ──
        Row {
            id: controls
            anchors.right: parent.right
            anchors.rightMargin: 10 + root.side
            anchors.verticalCenter: art.verticalCenter
            spacing: 2

            ModeButton {
                visible: root.shuffle !== Mpris.ShuffleStatus.Unknown
                icon: "shuffle"
                on: root.shuffle === Mpris.ShuffleStatus.On
                onActivated: root.player.shuffle = on ? Mpris.ShuffleStatus.Off : Mpris.ShuffleStatus.On
            }

            Repeater {
                model: 3

                Rectangle {
                    id: btn
                    required property int index
                    readonly property bool isPlay: index === 1

                    width: isPlay ? 40 : 32
                    height: isPlay ? 40 : 32
                    radius: height / 2
                    anchors.verticalCenter: parent.verticalCenter

                    // previous and next wait out a skip (root.skipping), and are
                    // off while the player says it can't go there: YouTube only
                    // offers them inside a playlist (CanGoNext/CanGoPrevious
                    // false otherwise), and a press then did nothing
                    readonly property bool unavailable: index === 0 ? !(root.player?.canGoPrevious ?? false) : index === 2 ? !(root.player?.canGoNext ?? false) : false
                    readonly property bool waiting: !isPlay && (root.skipping || unavailable)

                    // a player with neither (YouTube outside a playlist) shows
                    // no previous and next at all; with one of them both stay,
                    // the missing one grey. kept through a skip, while a browser
                    // between videos may briefly report neither
                    visible: isPlay || root.canSkip || root.skipping

                    color: isPlay ? Theme.fg : bma.containsMouse && !waiting ? Qt.alpha(Theme.fg, Theme.stateHover) : Qt.alpha(Theme.fg, 0)
                    opacity: root.active ? 1 : 0.38

                    // mismo hover/press que los botones de abajo
                    scale: bma.pressed ? 0.94 : bma.containsMouse ? 1.08 : 1.0

                    Behavior on color {
                        ColorAnimation {
                            duration: Theme.durShort
                        }
                    }
                    Behavior on scale {
                        NumberAnimation {
                            duration: Theme.durShort
                            easing.type: Easing.Bezier
                            easing.bezierCurve: Theme.emphasizedDecel
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: {
                            if (btn.index === 0)
                                return Icons.prev;
                            if (btn.index === 2)
                                return Icons.next;
                            return root.isPlaying ? Icons.pause : Icons.play;
                        }
                        color: btn.isPlay ? Theme.surface : btn.waiting ? Theme.fgFaint : Theme.fg
                        font.family: Theme.fontIcons
                        font.pixelSize: btn.isPlay ? 22 : 18

                        Behavior on color {
                            ColorAnimation {
                                duration: Theme.durShort
                            }
                        }
                    }

                    MouseArea {
                        id: bma
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: btn.waiting ? Qt.ArrowCursor : Qt.PointingHandCursor
                        enabled: root.active && !btn.waiting
                        onClicked: {
                            const p = root.player;
                            if (!p)
                                return;
                            if (btn.index === 1)
                                p.PlayPause();
                            else
                                root.skip(btn.index === 2 ? 1 : -1);
                        }
                    }
                }
            }

            // off → repeat all → repeat one, like Spotify's own button
            ModeButton {
                visible: root.loop !== Mpris.LoopStatus.Unknown
                icon: root.loop === Mpris.LoopStatus.Track ? "repeat_one" : "repeat"
                on: root.loop === Mpris.LoopStatus.Playlist || root.loop === Mpris.LoopStatus.Track
                onActivated: {
                    if (root.loop === Mpris.LoopStatus.None)
                        root.player.loopStatus = Mpris.LoopStatus.Playlist;
                    else if (root.loop === Mpris.LoopStatus.Playlist)
                        root.player.loopStatus = Mpris.LoopStatus.Track;
                    else
                        root.player.loopStatus = Mpris.LoopStatus.None;
                }
            }
        }

        // ── onda / barra de progreso ──
        Item {
            id: wave
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 12 + root.side
            anchors.rightMargin: 12 + root.side
            anchors.top: art.bottom
            anchors.topMargin: 8
            height: 30

            readonly property int barCount: 64
            readonly property real barW: width / barCount

            // mismo título, misma onda
            readonly property var pattern: {
                const title = root.player?.track ?? "";
                let seed = 0;
                for (var i = 0; i < title.length; i++)
                    seed = (seed * 31 + title.charCodeAt(i)) & 0x7fffffff;
                if (seed === 0)
                    seed = 12345;

                const out = [];
                for (var b = 0; b < barCount; b++) {
                    // lcg simple, determinista
                    seed = (seed * 1103515245 + 12345) & 0x7fffffff;
                    const r = (seed >>> 8) / 0x7fffff;
                    // extremos más bajos
                    const env = Math.sin(Math.PI * (b + 0.5) / barCount);
                    out.push(0.18 + 0.82 * r * (0.45 + 0.55 * env));
                }
                return out;
            }

            Row {
                anchors.fill: parent
                spacing: 0

                Repeater {
                    model: wave.barCount

                    Item {
                        required property int index
                        width: wave.barW
                        height: wave.height

                        Rectangle {
                            anchors.centerIn: parent
                            width: Math.max(1.5, wave.barW - 1.5)
                            height: Math.max(2, wave.height * (wave.pattern[index] ?? 0.3))
                            radius: width / 2
                            // played: full text colour. not yet: the same colour,
                            // translucent (same RGB, so the fade has no grey flash)
                            color: root.timed && (index / wave.barCount) <= (seekMa.dragging ? seekMa.at : root.progress) ? Theme.primary : Qt.alpha(Theme.primary, Theme.mediaTrackAlpha)

                            Behavior on color {
                                ColorAnimation {
                                    duration: Theme.durShort
                                }
                            }
                        }
                    }
                }
            }

            // click or drag: while held the bar and the elapsed time follow the
            // pointer, and the seek happens on release. dragging past either
            // end clamps there, so the start is easy to reach
            MouseArea {
                id: seekMa
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                enabled: root.active && root.timed && (root.player?.canSeek ?? false)
                preventStealing: true

                property bool dragging: false
                // 0..1 along the bar
                property real at: 0

                function follow(x: real): void {
                    seekMa.at = Math.max(0, Math.min(1, x / width));
                }

                onPressed: mouse => {
                    seekMa.follow(mouse.x);
                    seekMa.dragging = true;
                }
                onPositionChanged: mouse => {
                    if (seekMa.dragging)
                        seekMa.follow(mouse.x);
                }
                onReleased: {
                    if (!seekMa.dragging)
                        return;
                    seekMa.dragging = false;
                    root.seekTo(seekMa.at * root.length);
                }
                onCanceled: seekMa.dragging = false
            }
        }

        // ── tiempos ──
        Text {
            anchors.left: parent.left
            anchors.leftMargin: 12 + root.side
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 6
            text: root.fmt(seekMa.dragging ? seekMa.at * root.length : root.shownPos)
            visible: root.timed
            color: Theme.mediaDim
            font.family: Theme.fontDots
            font.features: Theme.numFeatures
            font.pixelSize: 13
            font.weight: Font.Bold
        }

        Text {
            anchors.right: parent.right
            anchors.rightMargin: 12 + root.side
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 6
            text: root.fmt(root.length)
            visible: root.timed
            color: Theme.mediaDim
            font.family: Theme.fontDots
            font.features: Theme.numFeatures
            font.pixelSize: 13
            font.weight: Font.Bold
        }

        // ── switch player: arrows at the card's edges, only with more than
        // one player (Spotify, a browser tab with YouTube, ...) ──
        Repeater {
            model: [-1, 1]

            Rectangle {
                id: arrow
                required property int modelData

                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.margins: 6
                x: arrow.modelData < 0 ? 4 : parent.width - width - 4
                width: Math.max(0, root.side - 4)
                visible: width > 2
                radius: Theme.shapeSm
                // transparent at rest: fade from Qt.alpha, not "transparent" (hard rule 6)
                color: arrowMa.containsMouse ? Qt.alpha(Theme.fg, Theme.stateHover) : Qt.alpha(Theme.fg, 0)

                Behavior on color {
                    ColorAnimation {
                        duration: Theme.durShort
                    }
                }

                Text {
                    anchors.centerIn: parent
                    text: arrow.modelData < 0 ? "chevron_left" : "chevron_right"
                    color: arrowMa.containsMouse ? Theme.fg : Theme.mediaDim
                    font.family: Theme.fontIcons
                    font.pixelSize: 20
                }

                MouseArea {
                    id: arrowMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Media.step(arrow.modelData)
                }
            }
        }
    }
}
