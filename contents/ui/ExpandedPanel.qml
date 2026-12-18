import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami
import org.kde.plasma.clock as PlasmaClock
import "."

// interior de la isla abierta, mismo contenido y overlays que hyprland
Item {
    id: root

    // Plasma's popup always draws the theme's dialog frame around this item
    // (translucent and blurred, as wide as the theme's margins). the island
    // reaches into that frame and leaves only Theme.popupRing of it showing,
    // and this item shrinks by the same amount so the island keeps its size.
    // the padding is read by name from the popup window: outside a Plasma
    // popup it's undefined and the reach is 0
    function pad(side) {
        const w = root.Window.window;
        return w ? (w[side + "Padding"] ?? 0) : 0;
    }
    function reach(side) {
        return Math.max(0, root.pad(side) - Theme.popupRing);
    }
    readonly property real reachTop: root.reach("top")
    readonly property real reachBottom: root.reach("bottom")
    readonly property real reachLeft: root.reach("left")
    readonly property real reachRight: root.reach("right")

    implicitWidth: Theme.expandedWidth - reachLeft - reachRight

    // main.qml closes the control center once neither this nor the notch
    // holds the pointer. HoverHandler stays hovered while a press that began
    // inside is held, so dragging a slider past the edge doesn't count as
    // leaving; it lets go on release
    readonly property bool engaged: popupHover.hovered || typing
    // the popup window has the keyboard (main.qml hands it back after a
    // hover-open)
    readonly property bool windowActive: root.Window.active
    // a text field has the keyboard (the timer's typed time): stay open while
    // the user types, wherever the pointer is
    readonly property bool typing: {
        const f = root.Window.activeFocusItem;
        return !!f && f.echoMode !== undefined;
    }

    // on the root, not on a child: a hover-enabled MouseArea blocks hover
    // to items under it, but not to its parents. the margin stretches it
    // over Plasma's frame ring around the island, so the pointer coming
    // down from the notch is inside the moment it reaches the popup window
    HoverHandler {
        id: popupHover
        margin: Math.max(root.pad("top"), root.pad("bottom"), root.pad("left"), root.pad("right"))
    }

    // plasma dibuja el popup del tamaño que le pidamos, sale del alto real del contenido
    // this item's height that fits the content; the island adds the reach back
    readonly property real drawnHeight: mainColumn.implicitHeight + 14 + 12 - reachTop - reachBottom

    // the island's height only changes with its content (the brightness
    // row); the SOUND/BRIGHTNESS dropdowns float over
    // the cards and don't change it. every resize of Plasma's popup window
    // costs a frame in the compositor, measured in plasmashell (see README).
    // Plasma reacts to each change of implicitHeight at once, so main.qml sets
    // the Layout heights in an order that never inverts min and max
    implicitHeight: Math.round(drawnHeight) + nudge

    // Plasma restores the size saved at the last hide (popupHeight) when it
    // creates the popup, and only enforces our min/max height when those
    // change while it's shown. if the content changed meanwhile (PowerDevil
    // late, a new version of the widget) the island came out cut off or with
    // a blank strip. a 1 px nudge right after showing makes Plasma apply the
    // real height again
    property int nudge: 0
    Timer {
        id: nudgeBack
        interval: 50
        onTriggered: root.nudge = 0
    }
    Connections {
        target: root.Window.window
        ignoreUnknownSignals: true
        function onVisibleChanged() {
            if (root.Window.window && root.Window.window.visible) {
                root.nudge = 1;
                nudgeBack.restart();
            } else {
                // every opening starts on the main view, not on whatever
                // overlay (notifications, Wi-Fi…) or dropdown (sound,
                // brightness) was up when it closed. done once the window
                // is hidden, so the switch isn't seen
                root.closeOverlay();
                sliderCard.reset();
            }
        }
    }

    // vista activa: "", "wifi", "bt", "rec", "audio", "notif", "cal", "power",
    // "timer"
    property string overlay: ""

    // something opened another window (the media card raised its player,
    // KDE's Wi-Fi password dialog is coming up): main.qml closes the popup
    signal closeRequested

    // a notification was clicked (NotifPanel): main.qml closes the popup
    // and brings that app forward, or starts it
    signal appRequested(string entry, string name, bool invoked)

    // the lyrics button in the bottom row: main.qml flips the showLyrics
    // config key (a view can't write Plasmoid.configuration through Cfg)
    signal lyricsToggled
    // the game button next to it: main.qml flips notchOverGames
    signal gameNotchToggled

    function openOverlay(name) {
        overlay = name;
    }
    function closeOverlay() {
        overlay = "";
    }

    // the island's outline with Theme.islandCorner corners (not a Rectangle
    // radius: a circle can't run parallel to the theme's squircle frame).
    // CurveRenderer antialiases without layer.enabled (hard rule 3)
    component IslandShape: Shape {
        id: shp
        // the glass (Theme.islandFill), unless set
        property color fill: Theme.islandFill
        // the glass's specular rim along the edge (Theme.rim*)
        property bool rim: false

        // the outline as SVG path data, moved in by `inset` with its corners
        // concentric (radius less by inset): the rim is the band between
        // islandPath(0) and islandPath(Theme.rimWidth)
        function islandPath(inset: real): string {
            const i = inset, t = Math.max(0, Theme.islandCorner - i), c = t * Theme.islandCornerPull;
            const x0 = i, y0 = i, x1 = shp.width - i, y1 = shp.height - i;
            if (x1 <= x0 || y1 <= y0)
                return "";
            return `M ${x0 + t} ${y0} L ${x1 - t} ${y0} C ${x1 - c} ${y0} ${x1} ${y0 + c} ${x1} ${y0 + t} `
                + `L ${x1} ${y1 - t} C ${x1} ${y1 - c} ${x1 - c} ${y1} ${x1 - t} ${y1} `
                + `L ${x0 + t} ${y1} C ${x0 + c} ${y1} ${x0} ${y1 - c} ${x0} ${y1 - t} `
                + `L ${x0} ${y0 + t} C ${x0} ${y0 + c} ${x0 + c} ${y0} ${x0 + t} ${y0} Z`;
        }

        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: shp.fill
            strokeWidth: -1

            PathSvg {
                path: shp.islandPath(0)
            }
        }

        // brightest along the top, as if lit from above, faint down the
        // sides and a little brighter again at the bottom. a filled band,
        // odd-even between the outline and its inset copy, not a stroke: a
        // stroke is centred on the path and half of it would fall outside
        ShapePath {
            fillRule: ShapePath.OddEvenFill
            strokeWidth: -1
            fillGradient: LinearGradient {
                x1: 0
                y1: 0
                x2: 0
                y2: shp.height

                GradientStop {
                    position: 0
                    color: Qt.alpha(Theme.fg, Theme.rimTop)
                }
                GradientStop {
                    position: Math.min(0.4, Theme.rimFade / Math.max(1, shp.height))
                    color: Qt.alpha(Theme.fg, Theme.rimSide)
                }
                GradientStop {
                    position: Math.max(0.6, 1 - Theme.rimFade / Math.max(1, shp.height))
                    color: Qt.alpha(Theme.fg, Theme.rimSide)
                }
                GradientStop {
                    position: 1
                    color: Qt.alpha(Theme.fg, Theme.rimBottom)
                }
            }

            PathSvg {
                path: shp.rim ? shp.islandPath(0) + shp.islandPath(Theme.rimWidth) : ""
            }
        }
    }

    Item {
        id: island
        // fills the window and reaches into Plasma's frame (see reach())
        anchors.fill: parent
        anchors.topMargin: -root.reachTop
        anchors.bottomMargin: -root.reachBottom
        anchors.leftMargin: -root.reachLeft
        anchors.rightMargin: -root.reachRight
        clip: true

        IslandShape {
            z: -1
            rim: true
        }

        // ── panel ──
        Item {
            id: panel
            anchors.fill: parent
            anchors.margins: 14
            anchors.bottomMargin: 12

            // se apaga y achica un poco cuando hay overlay encima
            // nada de layer.enabled + multieffect, revienta plasmashell (ver readme)
            Item {
                id: panelContent
                anchors.fill: parent

                opacity: root.overlay !== "" ? 0.45 : 1
                scale: root.overlay !== "" ? 0.97 : 1

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theme.durMedium
                        easing.type: Easing.Bezier
                        easing.bezierCurve: Theme.emphasized
                    }
                }
                Behavior on scale {
                    NumberAnimation {
                        duration: Theme.durMedium
                        easing.type: Easing.Bezier
                        easing.bezierCurve: Theme.emphasized
                    }
                }

                Column {
                    id: mainColumn
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    spacing: 10

                    // ── encabezado: hora grande + fecha ──
                    Item {
                        width: parent.width
                        height: 44

                        // Plasma's clock source, as the panel's clock: with
                        // seconds on it ticks right on each second, so they
                        // step evenly. a 1 s Timer ticked wherever in the
                        // second the popup opened, and near the turn of one
                        // its jitter showed some seconds longer than others.
                        // seconds only while the popup is up (Plasma keeps
                        // this panel after it closes); turned on, it ticks at
                        // once, and dateTime is read fresh each time
                        PlasmaClock.Clock {
                            id: panelClock
                            trackSeconds: root.Window.window?.visible ?? false
                        }

                        // the big clock opens the timer (TimerPanel), as the
                        // date beside it opens the calendar: the same hover
                        // fill, reaching a little past the digits
                        Rectangle {
                            anchors.left: bigClock.left
                            anchors.right: bigClock.right
                            anchors.leftMargin: -6
                            anchors.rightMargin: -6
                            anchors.verticalCenter: parent.verticalCenter
                            height: 42
                            radius: Theme.shapeMd
                            color: relojMa.containsMouse ? Qt.alpha(Theme.fg, Theme.stateHover) : Qt.alpha(Theme.fg, 0)

                            Behavior on color {
                                ColorAnimation {
                                    duration: Theme.durShort
                                }
                            }

                            MouseArea {
                                id: relojMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.openOverlay("timer")
                            }
                        }

                        // hora y segundos separados, un solo Text no deja mezclar tamaños
                        // fixed width from an all-zeros template: tnum makes digits equal in fonts
                        // that support it, this covers user-picked fonts that don't
                        Row {
                            id: bigClock
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 4

                            TextMetrics {
                                id: moldeHora
                                font: horaTxt.font
                                text: horaTxt.text.replace(/[0-9]/g, "0")
                            }

                            Text {
                                id: horaTxt
                                anchors.bottom: parent.bottom
                                width: moldeHora.width
                                text: Qt.formatDateTime(panelClock.dateTime, Cfg.fmtHora)
                                color: Theme.fg
                                font.family: Theme.fontDots
                                font.features: Theme.numFeatures
                                font.pixelSize: Theme.displayLarge
                                font.weight: Font.Bold
                            }

                            TextMetrics {
                                id: moldeSeg
                                font: segTxt.font
                                text: "00"
                            }

                            Text {
                                id: segTxt
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 4
                                width: moldeSeg.width
                                text: Qt.formatDateTime(panelClock.dateTime, "ss")
                                color: Theme.fgDim
                                font.family: Theme.fontDots
                                font.features: Theme.numFeatures
                                font.pixelSize: Theme.displaySmall
                                font.weight: Font.Bold
                            }
                        }

                        // la fecha abre el calendario, mismo sistema de overlay que wifi/bt
                        Rectangle {
                            id: fechaBtn
                            anchors.left: bigClock.right
                            anchors.leftMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            width: fechaCol.implicitWidth + 20
                            height: 42
                            radius: Theme.shapeMd
                            color: fechaMa.containsMouse ? Qt.alpha(Theme.fg, Theme.stateHover) : Qt.alpha(Theme.fg, 0)

                            Behavior on color {
                                ColorAnimation {
                                    duration: Theme.durShort
                                }
                            }

                            Column {
                                id: fechaCol
                                anchors.left: parent.left
                                anchors.leftMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 2

                                Text {
                                    text: Cfg.capFirst(Cfg.locale.toString(panelClock.dateTime, "dddd, d MMMM"))
                                    color: Theme.fg
                                    font.family: Theme.font
                                    font.pixelSize: Theme.labelSize
                                    font.weight: Theme.labelWeight
                                    font.letterSpacing: Theme.labelSpacing
                                }

                                Text {
                                    text: Cfg.t("CALENDARIO")
                                    color: fechaMa.containsMouse ? Theme.fg : Theme.fgDim
                                    font.family: Theme.font
                                    font.pixelSize: Theme.labelSize
                                    font.weight: Theme.labelWeight
                                    font.letterSpacing: Theme.labelSpacing
                                }
                            }

                            MouseArea {
                                id: fechaMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.openOverlay("cal")
                            }
                        }

                        // ── weather, at the header's right end ──
                        // top line: the temperature in the clock's digits
                        // (Theme.weatherTemp, 20 px) with the condition's
                        // icon (the seconds' size, 22 px) at
                        // the far right; under it the description, styled
                        // like the date's CALENDAR line. both lines are
                        // flush right, as the clock is flush left. it takes
                        // what's left of the date button and the
                        // description elides past that; hidden until
                        // wttr.in has answered (offline it stays empty)
                        Column {
                            id: tiempo
                            readonly property real room: parent.width - (fechaBtn.x + fechaBtn.width) - 12
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            // 0, not 1: the two lines then fit the header's
                            // 44 px
                            spacing: 0
                            visible: Weather.ready && tiempo.room > 60

                            Row {
                                anchors.right: parent.right
                                spacing: 6

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: Weather.temp
                                    color: Theme.fg
                                    font.family: Theme.fontDots
                                    font.features: Theme.numFeatures
                                    font.pixelSize: Theme.weatherTemp
                                    font.weight: Font.Bold
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: Weather.icon
                                    color: Theme.fg
                                    font.family: Theme.fontIcons
                                    font.pixelSize: Theme.displaySmall
                                }
                            }

                            Text {
                                anchors.right: parent.right
                                width: Math.min(implicitWidth, tiempo.room)
                                horizontalAlignment: Text.AlignRight
                                text: Cfg.capFirst(Weather.desc.trim().toLowerCase())
                                color: Theme.fgDim
                                font.family: Theme.font
                                font.pixelSize: Theme.labelSize
                                font.weight: Theme.labelWeight
                                font.letterSpacing: Theme.labelSpacing
                                elide: Text.ElideRight
                            }
                        }
                    }

                    // ── red · bluetooth ──
                    StatusPills {
                        width: parent.width
                        onRequestPanel: mode => root.openOverlay(mode)
                    }

                    // ── sound (and brightness): full-width sliders ──
                    SliderCard {
                        id: sliderCard
                        width: parent.width
                        // down to the island's bottom margin (above the notification
                        // strip), from this card's top
                        dropRoom: panel.height - sliderCard.y
                        onRequestPanel: mode => root.openOverlay(mode)
                    }

                    // ── reproductor ──
                    MediaCard {
                        width: parent.width
                        onRaised: root.closeRequested()
                    }

                    // ── grabación + medidores ──
                    RecordMetersRow {
                        width: parent.width
                        onSettingsRequested: root.openOverlay("rec")
                    }

                    // ── modo café + acciones ──
                    QuickActions {
                        width: parent.width
                        onRequestNotifs: root.openOverlay("notif")
                        onRequestPower: root.openOverlay("power")
                        onLyricsToggled: root.lyricsToggled()
                        onGameNotchToggled: root.gameNotchToggled()
                    }
                }
            }

        }

        // ── vistas superpuestas ──
        // cuelgan de la isla entera, no del recuadro interior, si no queda un borde sin oscurecer
        // same outline as the island, or its corners would darken Plasma's frame
        IslandShape {
            fill: "#000000"
            opacity: root.overlay !== "" ? 0.55 : 0
            visible: opacity > 0
            z: 4

            Behavior on opacity {
                NumberAnimation {
                    duration: Theme.durMedium
                    easing.type: Easing.Bezier
                    easing.bezierCurve: Theme.emphasized
                }
            }

            MouseArea {
                anchors.fill: parent
                onClicked: root.closeOverlay()
            }
        }

        Item {
            id: overlayArea
            anchors.fill: parent
            anchors.margins: 14
            anchors.bottomMargin: 12
            z: 5
            visible: overlayBox.opacity > 0

                Rectangle {
                    id: overlayBox
                    anchors.centerIn: parent
                    // as wide as the island, or as its panel when the panel
                    // sets implicitWidth (the power one). after closing, the
                    // last size holds while the sheet fades out: falling
                    // back to the full size made it grow as it faded
                    width: overlayLoader.item ? (overlayLoader.item.implicitWidth > 0 ? Math.min(parent.width, overlayLoader.item.implicitWidth + 28) : parent.width) : overlayBox.lastWidth
                    height: overlayLoader.item ? Math.min(parent.height, overlayLoader.item.implicitHeight + 28) : overlayBox.lastHeight
                    property real lastWidth: parent.width
                    property real lastHeight: parent.height
                    onWidthChanged: if (overlayLoader.item)
                        overlayBox.lastWidth = overlayBox.width
                    onHeightChanged: if (overlayLoader.item)
                        overlayBox.lastHeight = overlayBox.height
                    radius: Theme.shapeLg
                    color: Theme.surface
                    border.width: 1
                    border.color: overlayBox.whiteEdge ? Theme.fg : Theme.overlayEdge
                    clip: true

                    // the notifications', power, recording, Wi-Fi and
                    // Bluetooth sheets are edged in white (the user's
                    // choice), the rest in grey.
                    // set when a panel loads, so it holds while the sheet
                    // fades out
                    property bool whiteEdge: false

                    opacity: root.overlay !== "" ? 1 : 0
                    scale: root.overlay !== "" ? 1 : 0.94

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theme.durShort
                            easing.type: Easing.Bezier
                            easing.bezierCurve: Theme.emphasized
                        }
                    }
                    Behavior on scale {
                        SpringAnimation {
                            spring: 9.0
                            damping: 0.5
                            mass: 0.35
                            epsilon: 0.005
                        }
                    }
                    Behavior on height {
                        NumberAnimation {
                            duration: Theme.durMedium
                            easing.type: Easing.Bezier
                            easing.bezierCurve: Theme.emphasized
                        }
                    }

                    Loader {
                        id: overlayLoader
                        anchors.fill: parent
                        anchors.margins: 14
                        active: root.overlay !== ""
                        onLoaded: overlayBox.whiteEdge = ["notif", "power", "rec", "wifi", "bt"].includes(root.overlay)

                        sourceComponent: {
                            if (root.overlay === "rec")
                                return recComp;
                            if (root.overlay === "wifi" || root.overlay === "bt")
                                return connComp;
                            if (root.overlay === "audio")
                                return audioComp;
                            if (root.overlay === "notif")
                                return notifComp;
                            if (root.overlay === "cal")
                                return calComp;
                            if (root.overlay === "power")
                                return powerComp;
                            if (root.overlay === "timer")
                                return timerComp;
                            return null;
                        }
                    }

                    Component {
                        id: recComp
                        RecordView {
                            onClosed: root.closeOverlay()
                        }
                    }

                    Component {
                        id: connComp
                        ConnPanel {
                            mode: root.overlay
                            // the sheet's full height less its 14 px margins
                            maxHeight: overlayArea.height - 28
                            onClosed: root.closeOverlay()
                            onHandedOff: root.closeRequested()
                        }
                    }

                    Component {
                        id: audioComp
                        AudioPanel {
                            onClosed: root.closeOverlay()
                        }
                    }

                    Component {
                        id: notifComp
                        NotifPanel {
                            // the sheet's full height less its 14 px margins
                            maxHeight: overlayArea.height - 28
                            onClosed: root.closeOverlay()
                            onAppRequested: (entry, name, invoked) => root.appRequested(entry, name, invoked)
                        }
                    }

                    Component {
                        id: calComp
                        CalendarPanel {
                            // the sheet's full height less its 14 px margins
                            maxHeight: overlayArea.height - 28
                            onClosed: root.closeOverlay()
                        }
                    }

                    Component {
                        id: powerComp
                        PowerView {
                            onClosed: root.closeOverlay()
                        }
                    }

                    Component {
                        id: timerComp
                        TimerPanel {
                            onClosed: root.closeOverlay()
                        }
                    }
                }
        }
    }
}
