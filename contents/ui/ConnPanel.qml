import QtQuick
import org.kde.bluezqt as BluezQt
import "."

// panel de red / bluetooth: interruptor arriba, lista arrastrable abajo
// tres secciones: conectado, conocido (guardado o emparejado), cerca
Item {
    id: popup

    // "wifi" o "bt"
    property string mode: "wifi"
    property bool visible_: true

    signal closed
    // a new protected network was clicked: KDE's Wi-Fi password dialog is
    // about to come up, and the control center (a popup, above normal
    // windows) would cover it, so ExpandedPanel closes it
    signal handedOff

    // with the sheet's 14 px margin this leaves about as much space under the
    // last card or button as over the title (it was 44: a big empty band)
    implicitHeight: col.implicitHeight + 4

    // Wi-Fi's live from plasma-nm (Net's is read every 8 s)
    readonly property bool enabled: mode === "wifi" ? (popup.wifi ? popup.wifi.radioOn : Net.wifiEnabled) : Net.btEnabled

    // the tallest the panel may be: the sheet's room in the control center,
    // set by ExpandedPanel. 0 = unknown, and the list stops at 250
    property real maxHeight: 0

    // the list grows until the sheet fills the control center, then
    // scrolls. a fixed 250 showed about four cards, the rest behind a
    // scroll, with the control center's room unused
    readonly property real listMax: {
        if (popup.maxHeight <= 0)
            return 250;
        // the rest of the column: title bar, switch card, the "add device"
        // button, the spacing between them, and implicitHeight's 4
        const rest = titleBar.height + switchCard.height + 2 * col.spacing + (addBox.visible ? addBox.height + col.spacing : 0) + 4;
        return Math.max(250, popup.maxHeight - rest);
    }

    // a network's or device's card, before it opens
    readonly property int rowH: 52

    // Wi-Fi's networks, live from plasma-nm (WifiList.qml), loaded only in
    // Wi-Fi mode. by file name rather than as a type, so without plasma-nm
    // the list stays empty (and the journal says why) instead of the whole
    // panel failing to load
    Loader {
        id: wifiLoader
        active: popup.mode === "wifi"
        source: "WifiList.qml"
    }
    readonly property QtObject wifi: wifiLoader.item
    readonly property var wifiNets: popup.wifi ? popup.wifi.networks : []

    // ── las tres listas ──
    readonly property var connectedList: mode === "wifi" ? popup.wifiNets.filter(n => n.connected) : Net.btKnown.filter(d => d.connected)

    // Wi-Fi lists only networks in range, as KDE's applet does: a saved
    // network shows among the nearby ones, first and marked Saved, and
    // only while it's in range. a "Saved networks" section listed every
    // network ever joined, most of them nowhere near
    readonly property var known: mode === "wifi" ? [] : Net.btKnown.filter(d => !d.connected)

    // Bluetooth lists only paired devices, as KDE's applet does: nothing
    // nearby, so nothing to search for when it opens. a new device pairs
    // in KDE's wizard (addDevice)
    readonly property var nearby: {
        if (mode !== "wifi")
            return [];
        const cerca = popup.wifiNets.filter(n => !n.connected);
        // saved ones first, each group strongest first (WifiList's order)
        return cerca.filter(n => n.saved).concat(cerca.filter(n => !n.saved));
    }

    // KDE's pairing wizard (PairWizard.qml), loaded only on the click. the
    // control center closes for it, as for KDE's Wi-Fi password dialog: a
    // popup above normal windows, it would cover the wizard
    Loader {
        id: wizardLoader
        active: false
        source: "PairWizard.qml"
    }

    function addDevice(): void {
        wizardLoader.active = true;
        if (wizardLoader.item)
            wizardLoader.item.open();
        else
            Exec.run("bluedevil-wizard");
        popup.handedOff();
    }

    // fila abierta con clic derecho, una sola a la vez
    property string detail: ""

    function toggle(): void {
        if (mode === "wifi")
            Net.toggleWifi();
        else
            Net.toggleBt();
    }

    // mientras el panel está abierto, Net pide las listas largas
    // (Bluetooth only: Wi-Fi's list is WifiList's, live)
    Component.onCompleted: {
        if (popup.mode === "bt") {
            Net.btWatchers++;
            Net.refreshLists();
        }
    }

    Component.onDestruction: {
        if (popup.mode === "bt")
            Net.btWatchers--;
    }

    Item {
        id: card
        anchors.fill: parent

        Column {
            id: col
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            spacing: 10

            // ── barra de título ──
            // la x en su propia fila, si no se confunde con la tarjeta de abajo
            Item {
                id: titleBar
                width: parent.width
                height: 26

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: popup.mode === "wifi" ? Cfg.t("RED") : Cfg.t("DISPOSITIVOS")
                    color: Theme.fgDim
                    font.family: Theme.font
                    font.pixelSize: Theme.labelSize
                    font.weight: Theme.labelWeight
                    font.letterSpacing: Theme.labelSpacing
                }

                // Wi-Fi: ask NetworkManager for a fresh scan. the list is
                // NetworkManager's as it stands (from its own scans, at most
                // about 2 min old), so this is the only scan the island makes
                Rectangle {
                    anchors.right: closeBtn.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    width: 26
                    height: 26
                    radius: height / 2
                    visible: popup.mode === "wifi" && popup.enabled && popup.wifi !== null
                    color: refreshMa.containsMouse ? Theme.surfaceHigh : Theme.surfaceAlt

                    Behavior on color {
                        ColorAnimation {
                            duration: Theme.durShort
                        }
                    }

                    // square, so it turns about the glyph's centre
                    Text {
                        anchors.centerIn: parent
                        width: 16
                        height: 16
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: "refresh"
                        color: refreshMa.containsMouse || (popup.wifi?.refreshing ?? false) ? Theme.fg : Theme.fgDim
                        font.family: Theme.fontIcons
                        font.pixelSize: 15

                        // turns while it scans, and ends its turn upright
                        RotationAnimator on rotation {
                            running: popup.wifi?.refreshing ?? false
                            loops: Animation.Infinite
                            alwaysRunToEnd: true
                            from: 0
                            to: 360
                            duration: Theme.spinMs
                        }
                    }

                    MouseArea {
                        id: refreshMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: popup.wifi?.scan()
                    }
                }

                Rectangle {
                    id: closeBtn
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: 26
                    height: 26
                    radius: height / 2
                    color: closeMa.containsMouse ? Theme.surfaceHigh : Theme.surfaceAlt

                    Behavior on color {
                        ColorAnimation {
                            duration: Theme.durShort
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "close"
                        color: closeMa.containsMouse ? Theme.fg : Theme.fgDim
                        font.family: Theme.fontIcons
                        font.pixelSize: 15
                    }

                    MouseArea {
                        id: closeMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: popup.closed()
                    }
                }
            }

            // ── encabezado con interruptor ──
            Rectangle {
                id: switchCard
                width: parent.width
                height: 46
                radius: Theme.shapeLg
                color: popup.enabled ? Theme.inverted : Theme.surfaceAlt

                Behavior on color {
                    ColorAnimation {
                        duration: Theme.durMedium
                    }
                }

                Text {
                    id: hIcon
                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: popup.mode === "wifi" ? (popup.enabled ? "wifi" : "wifi_off") : (popup.enabled ? "bluetooth" : "bluetooth_disabled")
                    color: popup.enabled ? Theme.invertedFg : Theme.fgDim
                    font.family: Theme.fontIcons
                    font.pixelSize: 20
                }

                Text {
                    anchors.left: hIcon.right
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: popup.mode === "wifi" ? "Wi-Fi" : "Bluetooth"
                    color: popup.enabled ? Theme.invertedFg : Theme.fg
                    font.letterSpacing: Theme.labelSpacing
                    font.family: Theme.font
                    font.pixelSize: Theme.labelSizeLarge
                    font.weight: Theme.labelWeight
                }

                // interruptor m3
                Rectangle {
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: 44
                    height: 24
                    radius: height / 2
                    color: popup.enabled ? Theme.invertedFg : Theme.surfaceHigh
                    border.width: popup.enabled ? 0 : 2
                    border.color: Theme.outline

                    Behavior on color {
                        ColorAnimation {
                            duration: Theme.durMedium
                        }
                    }

                    Rectangle {
                        width: popup.enabled ? 18 : 14
                        height: width
                        radius: width / 2
                        anchors.verticalCenter: parent.verticalCenter
                        x: popup.enabled ? parent.width - width - 3 : 4
                        color: popup.enabled ? Theme.inverted : Theme.fgFaint

                        Behavior on x {
                            NumberAnimation {
                                duration: Theme.durMedium
                                easing.type: Easing.Bezier
                                easing.bezierCurve: Theme.emphasized
                            }
                        }
                        Behavior on width {
                            NumberAnimation {
                                duration: Theme.durShort
                            }
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: popup.toggle()
                }
            }

            // ── botón chico del detalle ──
            component AccionBtn: Rectangle {
                id: ab
                property string etiqueta: ""
                // relleno = acción principal, delineado = la otra
                property bool fuerte: false
                property bool peligro: false
                signal apretado

                width: abTxt.implicitWidth + 28
                height: 32
                radius: height / 2

                color: ab.fuerte ? (abMa.containsMouse ? Qt.lighter(Theme.inverted, 1.1) : Theme.inverted) : Qt.alpha(ab.peligro ? Theme.alert : Theme.fg, abMa.containsMouse ? Theme.stateHover : 0)
                border.width: ab.fuerte ? 0 : 1
                border.color: ab.peligro ? Theme.alert : Theme.outline

                Behavior on color {
                    ColorAnimation {
                        duration: Theme.durShort
                    }
                }

                Text {
                    id: abTxt
                    anchors.centerIn: parent
                    text: ab.etiqueta
                    color: ab.fuerte ? Theme.invertedFg : ab.peligro ? Theme.alert : Theme.fg
                    font.family: Theme.font
                    font.pixelSize: Theme.labelSize
                    font.weight: Theme.labelWeight
                    font.letterSpacing: Theme.labelSpacing
                }

                MouseArea {
                    id: abMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ab.apretado()
                }
            }

            // ── fila reutilizable ──
            component ConnRow: Rectangle {
                id: cr
                property var item: null
                property bool isKnown: false

                // nombre para redes, mac para dispositivos
                readonly property string ident: popup.mode === "wifi" ? (item?.name ?? "") : (item?.mac ?? "")

                readonly property bool isConnected: item?.connected ?? false
                // Wi-Fi also: NetworkManager activating it (from anywhere),
                // or a saved network being connected through WifiList
                readonly property bool isBusy: ident !== "" && (Net.connecting === ident || (popup.mode === "wifi" && ((item?.busy ?? false) || popup.wifi?.pending === ident)))
                readonly property bool didFail: ident !== "" && (Net.failed === ident || (popup.mode === "wifi" && popup.wifi?.failed === ident))

                // Wi-Fi: its signal in four steps of lit arcs (Theme.signalBars)
                readonly property int bars: Theme.signalBars(item?.signal ?? 0)
                readonly property bool noInternet: popup.mode === "wifi" && isConnected && Net.noInternet

                // Bluetooth: a connected device's battery when it reports
                // one, -1 otherwise. from BluezQt, live, as the connect alert
                // (Alerts) and KDE's applet read it. the device is BluezQt's;
                // reading Manager.devices makes this look again when a
                // device comes or goes
                readonly property QtObject btDevice: popup.mode === "bt" && isConnected && BluezQt.Manager.devices.length >= 0 ? BluezQt.Manager.deviceForAddress(item?.mac ?? "") : null
                readonly property int battery: btDevice && btDevice.battery ? btDevice.battery.percentage : -1

                // fila desplegada con clic derecho
                readonly property bool abierto: popup.detail !== "" && popup.detail === ident

                readonly property string detalleTexto: {
                    if (popup.mode !== "wifi")
                        return cr.item?.mac ?? "";
                    const partes = [];
                    if (cr.item?.signal !== undefined)
                        partes.push(Cfg.t("Señal") + " " + cr.item.signal + "%");
                    if (cr.item?.secure !== undefined)
                        partes.push(cr.item.secure ? Cfg.t("Protegida") : Cfg.t("Abierta"));
                    return partes.join(" · ");
                }

                function conectar(): void {
                    const it = cr.item;
                    if (!it)
                        return;

                    if (popup.mode === "wifi") {
                        if (cr.isKnown) {
                            popup.wifi?.connect(it);
                            return;
                        }
                        // a new one: KDE asks for the password of a
                        // protected one (Net.joinNet)
                        if (popup.wifi)
                            popup.wifi.failed = "";
                        Net.joinNet(it.name);
                        if (it.secure)
                            popup.handedOff();
                        return;
                    }

                    Net.connectBt(it.mac);
                }

                function desconectar(): void {
                    if (!cr.item)
                        return;
                    if (popup.mode === "wifi")
                        popup.wifi?.disconnect(cr.item);
                    else
                        Net.disconnectBt(cr.item.mac);
                }

                function olvidar(): void {
                    if (!cr.item)
                        return;
                    if (popup.mode === "wifi")
                        Net.forgetNet(cr.item.uuid);
                    else
                        Net.forgetBt(cr.item.mac);
                    popup.detail = "";
                }

                // each network or device is its own card, like the
                // notifications; it lights up while hovered, busy or open
                readonly property bool lit: crMa.containsMouse || detMa.containsMouse || isBusy || abierto

                width: lista.width
                height: abierto ? popup.rowH + detalle.implicitHeight + 14 : popup.rowH
                radius: Theme.shapeMd
                color: lit ? Theme.surfaceHigh : Theme.surfaceAlt

                Behavior on color {
                    ColorAnimation {
                        duration: Theme.durShort
                    }
                }
                Behavior on height {
                    NumberAnimation {
                        duration: Theme.durMedium
                        easing.type: Easing.Bezier
                        easing.bezierCurve: Theme.emphasized
                    }
                }

                Item {
                    id: fila
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    height: popup.rowH

                    // icon slot on a disc. connected rows get the "on" colour,
                    // so they stand out from saved and nearby ones
                    Item {
                        id: crSlot
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        width: 32
                        height: 32

                        Rectangle {
                            anchors.fill: parent
                            radius: width / 2
                            color: cr.isConnected && !cr.isBusy ? Theme.inverted : cr.lit ? Theme.surfaceTop : Theme.surfaceHigh

                            Behavior on color {
                                ColorAnimation {
                                    duration: Theme.durShort
                                }
                            }
                        }

                        // Wi-Fi: all the arcs, dim, under the ones lit
                        // (crIcon), so the steps read as "2 of 3" and the
                        // weakest, with none lit, still shows its shape
                        Text {
                            anchors.centerIn: parent
                            visible: popup.mode === "wifi" && !cr.isBusy && !cr.noInternet
                            text: "wifi"
                            color: Qt.alpha(crIcon.color, Theme.signalRestAlpha)
                            font.family: Theme.fontIcons
                            font.pixelSize: 19
                        }

                        // icono normal de la fila
                        Text {
                            id: crIcon
                            anchors.centerIn: parent
                            visible: !cr.isBusy
                            text: {
                                if (popup.mode === "wifi")
                                    // the arcs lit for its signal, or the waves
                                    // with "!" for a connected one without internet
                                    return cr.noInternet ? "android_wifi_4_bar_alert" : Icons.wifiSteps[cr.bars];
                                const n = (cr.item?.name ?? "").toLowerCase();
                                if (n.includes("head") || n.includes("buds") || n.includes("audio"))
                                    return "headphones";
                                if (n.includes("phone"))
                                    return "call";
                                if (n.includes("keyboard") || n.includes("teclado"))
                                    return "keyboard";
                                if (n.includes("mouse"))
                                    return "mouse";
                                return "bluetooth";
                            }
                            color: cr.didFail ? Theme.alert : cr.isConnected ? Theme.invertedFg : Theme.fgDim
                            font.family: Theme.fontIcons
                            font.pixelSize: 19

                            Behavior on color {
                                ColorAnimation {
                                    duration: Theme.durShort
                                }
                            }
                        }

                        // spinner aparte del icono, si no queda torcido al frenar
                        Item {
                            id: spinner
                            anchors.centerIn: parent
                            width: 18
                            height: 18
                            visible: cr.isBusy

                            Rectangle {
                                anchors.fill: parent
                                radius: width / 2
                                color: "transparent"
                                border.width: 2
                                // outline is about the disc's own grey
                                border.color: Theme.fgFaint
                            }

                            Item {
                                anchors.fill: parent

                                RotationAnimator on rotation {
                                    running: spinner.visible
                                    loops: Animation.Infinite
                                    from: 0
                                    to: 360
                                    duration: Theme.spinMs
                                }

                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: 0
                                    width: 6
                                    height: 6
                                    radius: 3
                                    color: Theme.fg
                                }
                            }
                        }

                        // a protected network's lock, on the disc's corner in
                        // the card's colour, so it reads as cut out of it. the
                        // font's own locked arcs don't step (its 4-bar one is
                        // drawn empty). a connected row shows none, as before
                        Rectangle {
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            anchors.rightMargin: -3
                            anchors.bottomMargin: -3
                            width: 15
                            height: 15
                            radius: width / 2
                            color: cr.color
                            visible: popup.mode === "wifi" && (cr.item?.secure ?? false) && !cr.isConnected

                            Text {
                                anchors.centerIn: parent
                                text: "lock"
                                color: cr.didFail ? Theme.alert : Theme.fgDim
                                font.family: Theme.fontIcons
                                font.pixelSize: 11
                            }
                        }
                    }

                    Column {
                        anchors.left: crSlot.right
                        anchors.leftMargin: 12
                        anchors.right: crAction.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2

                        Text {
                            width: parent.width
                            text: cr.item?.name || Cfg.t("Desconocido")
                            color: Theme.fg
                            font.family: Theme.font
                            font.pixelSize: Theme.bodyMedium
                            font.weight: cr.isConnected ? Font.Medium : Font.Normal
                            elide: Text.ElideRight
                        }

                        // the state, then a connected device's battery
                        Item {
                            width: parent.width
                            height: subTxt.implicitHeight
                            visible: subTxt.text !== ""

                            Text {
                                id: subTxt
                                width: Math.min(implicitWidth, parent.width - (batRow.visible ? batRow.width + 8 : 0))
                                text: {
                                    if (cr.isBusy)
                                        return Cfg.t("Conectando…");
                                    if (cr.didFail)
                                        return Cfg.t("No se pudo conectar");
                                    if (cr.isConnected)
                                        return popup.mode === "wifi" && Net.noInternet ? Cfg.t("Conectado sin internet") : Cfg.t("Conectado");
                                    if (cr.isKnown)
                                        return Cfg.t("Guardado");
                                    // under Available a Wi-Fi network needs no
                                    // "Available": its name alone, centred
                                    return "";
                                }
                                color: cr.didFail ? Theme.alert : cr.isConnected ? Theme.fg : Theme.fgVariant
                                font.family: Theme.font
                                font.pixelSize: Theme.labelMedium
                                elide: Text.ElideRight
                            }

                            Row {
                                id: batRow
                                anchors.left: subTxt.right
                                anchors.leftMargin: 8
                                anchors.verticalCenter: subTxt.verticalCenter
                                spacing: 2
                                visible: cr.battery >= 0 && cr.isConnected && !cr.isBusy

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: cr.battery > 85 ? Icons.batFull : cr.battery > 60 ? Icons.bat3q : cr.battery > 35 ? Icons.batHalf : cr.battery > 15 ? Icons.batQuarter : Icons.batEmpty
                                    // red only when it's about to run out
                                    color: cr.battery <= 15 ? Theme.alert : Theme.fg
                                    font.family: Theme.fontIcons
                                    font.pixelSize: 14
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: cr.battery + "%"
                                    color: cr.battery <= 15 ? Theme.alert : Theme.fg
                                    font.family: Theme.fontDots
                                    font.features: Theme.numFeatures
                                    font.pixelSize: Theme.labelMedium
                                }
                            }
                        }
                    }

                    // flechita, avisa que la fila se abre (clic derecho hace lo mismo)
                    // a round button of its own, in the card's colour until hovered
                    Rectangle {
                        id: crAction
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        width: 30
                        height: 30
                        radius: width / 2
                        color: detMa.containsMouse ? Theme.surfaceTop : cr.color

                        Behavior on color {
                            ColorAnimation {
                                duration: Theme.durShort
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: "expand_more"
                            color: cr.abierto || detMa.containsMouse ? Theme.fg : Theme.fgDim
                            font.family: Theme.fontIcons
                            font.pixelSize: 19

                            rotation: cr.abierto ? 180 : 0

                            Behavior on rotation {
                                NumberAnimation {
                                    duration: Theme.durMedium
                                    easing.type: Easing.Bezier
                                    easing.bezierCurve: Theme.emphasized
                                }
                            }
                        }

                        MouseArea {
                            id: detMa
                            anchors.fill: parent
                            anchors.margins: -4
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: popup.detail = cr.abierto ? "" : cr.ident
                        }
                    }

                    MouseArea {
                        id: crMa
                        anchors.fill: parent
                        anchors.rightMargin: 44
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        enabled: !cr.isBusy
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) {
                                popup.detail = cr.abierto ? "" : cr.ident;
                                return;
                            }
                            if (cr.isConnected)
                                cr.desconectar();
                            else
                                cr.conectar();
                        }
                    }
                }

                // ── detalle ──
                // olvidar solo aparece en lo ya guardado/emparejado
                Column {
                    id: detalle
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: fila.bottom
                    // lined up with the name, past the icon disc
                    anchors.leftMargin: 54
                    anchors.rightMargin: 12
                    spacing: 12
                    visible: cr.abierto
                    opacity: visible ? 1 : 0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theme.durShort
                        }
                    }

                    Text {
                        width: parent.width
                        visible: cr.detalleTexto !== ""
                        text: cr.detalleTexto
                        color: Theme.fgVariant
                        font.family: Theme.font
                        font.pixelSize: Theme.labelMedium
                        elide: Text.ElideRight
                    }

                    Row {
                        spacing: 8

                        AccionBtn {
                            etiqueta: Cfg.t("CONECTAR")
                            fuerte: true
                            visible: !cr.isConnected
                            onApretado: cr.conectar()
                        }

                        AccionBtn {
                            etiqueta: Cfg.t("DESCONECTAR")
                            fuerte: true
                            visible: cr.isConnected
                            onApretado: cr.desconectar()
                        }

                        AccionBtn {
                            etiqueta: Cfg.t("OLVIDAR")
                            peligro: true
                            visible: cr.isKnown
                            onApretado: cr.olvidar()
                        }
                    }
                }
            }

            component SectionLabel: Text {
                leftPadding: 4
                color: Theme.fgDim
                font.family: Theme.font
                font.pixelSize: Theme.labelSize
                font.weight: Theme.labelWeight
                font.letterSpacing: Theme.labelSpacing
            }

            // ── lista ──
            // todo esto adentro de un Flickable para poder arrastrar con muchas redes
            Item {
                width: parent.width
                height: Math.min(popup.listMax, lista.contentHeight)
                visible: popup.enabled

                Flickable {
                    id: lista
                    anchors.fill: parent
                    contentHeight: dentro.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    flickDeceleration: 3500

                    // a section is its label with its cards: closer to its own
                    // cards than to the section above
                    Column {
                        id: dentro
                        width: lista.width
                        spacing: 16

                        // ── conectados ──
                        Column {
                            width: parent.width
                            spacing: 8
                            visible: popup.connectedList.length > 0

                            SectionLabel {
                                text: popup.mode === "wifi" ? Cfg.t("RED ACTUAL") : Cfg.t("CONECTADOS")
                            }

                            Column {
                                width: parent.width
                                spacing: 6

                                Repeater {
                                    model: popup.connectedList

                                    ConnRow {
                                        required property var modelData
                                        item: modelData
                                        isKnown: true
                                    }
                                }
                            }
                        }

                        // ── conocidos ──
                        Column {
                            width: parent.width
                            spacing: 8
                            visible: popup.known.length > 0

                            SectionLabel {
                                text: popup.mode === "wifi" ? Cfg.t("REDES GUARDADAS") : Cfg.t("DISPOSITIVOS CONOCIDOS")
                            }

                            Column {
                                width: parent.width
                                spacing: 6

                                Repeater {
                                    model: popup.known

                                    ConnRow {
                                        required property var modelData
                                        item: modelData
                                        isKnown: true
                                    }
                                }
                            }
                        }

                        // Bluetooth with no paired device yet
                        Text {
                            width: parent.width
                            visible: popup.mode === "bt" && popup.connectedList.length === 0 && popup.known.length === 0
                            horizontalAlignment: Text.AlignHCenter
                            topPadding: 12
                            bottomPadding: 12
                            text: Cfg.t("Ningún dispositivo emparejado")
                            color: Theme.fgDim
                            font.family: Theme.font
                            font.pixelSize: Theme.bodySmall
                        }

                        // ── cerca ── (Wi-Fi only)
                        Column {
                            width: parent.width
                            spacing: 8
                            visible: popup.mode === "wifi"

                            SectionLabel {
                                text: Cfg.t("DISPONIBLES")
                            }

                            Column {
                                width: parent.width
                                spacing: 6

                                Repeater {
                                    model: popup.nearby

                                    // a saved Wi-Fi network in range is known:
                                    // it connects with its saved profile and
                                    // can be forgotten
                                    ConnRow {
                                        required property var modelData
                                        item: modelData
                                        isKnown: modelData.saved ?? false
                                    }
                                }

                                Text {
                                    width: parent.width
                                    visible: popup.nearby.length === 0
                                    horizontalAlignment: Text.AlignHCenter
                                    topPadding: 12
                                    bottomPadding: 12
                                    // it searches only while a scan asked for runs
                                    text: (popup.wifi?.refreshing ?? false) ? Cfg.t("Buscando…") : Cfg.t("No se encontraron redes")
                                    color: Theme.fgDim
                                    font.family: Theme.font
                                    font.pixelSize: Theme.bodySmall
                                }
                            }
                        }
                    }
                }

                // barrita de scroll, aparece sola si hay más lista de la que entra
                // in the sheet's margin, right of the cards, not over their edge
                Rectangle {
                    anchors.right: parent.right
                    anchors.rightMargin: -8
                    width: 3
                    radius: 1.5
                    color: Theme.fgFaint

                    visible: lista.contentHeight > lista.height
                    height: Math.max(24, lista.height * (lista.height / lista.contentHeight))
                    y: (lista.contentHeight <= lista.height) ? 0 : (lista.contentY / (lista.contentHeight - lista.height)) * (lista.height - height)

                    opacity: lista.moving ? 0.9 : 0.25
                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theme.durMedium
                        }
                    }
                }
            }

            // ── add device (Bluetooth) ──
            // KDE's "Pair Device…": opens KDE's wizard, which searches and
            // pairs. under the list rather than at its end, so it shows
            // without scrolling. outlined, so it doesn't read as one more
            // device. its Item adds 6 px to the column's 10 over it
            Item {
                id: addBox
                width: parent.width
                height: addBtn.height + 6
                visible: popup.mode === "bt" && popup.enabled

                Rectangle {
                    id: addBtn
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 42
                    radius: Theme.shapeLg
                    color: Qt.alpha(Theme.fg, addMa.containsMouse ? Theme.stateHover : 0)
                    border.width: 1
                    border.color: Theme.outline

                    Behavior on color {
                        ColorAnimation {
                            duration: Theme.durShort
                        }
                    }

                    Row {
                        anchors.centerIn: parent
                        spacing: 8

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "add"
                            color: addMa.containsMouse ? Theme.fg : Theme.fgDim
                            font.family: Theme.fontIcons
                            font.pixelSize: 18
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: Cfg.t("AÑADIR DISPOSITIVO")
                            color: Theme.fg
                            font.family: Theme.font
                            font.pixelSize: Theme.labelSize
                            font.weight: Theme.labelWeight
                            font.letterSpacing: Theme.labelSpacing
                        }
                    }

                    MouseArea {
                        id: addMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: popup.addDevice()
                    }
                }
            }

            Text {
                width: parent.width
                visible: !popup.enabled
                horizontalAlignment: Text.AlignHCenter
                topPadding: 10
                bottomPadding: 10
                text: popup.mode === "wifi" ? Cfg.t("Wi-Fi apagado") : Cfg.t("Bluetooth apagado")
                color: Theme.fgDim
                font.family: Theme.font
                font.pixelSize: Theme.bodySmall
            }
        }
    }
}
