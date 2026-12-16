import QtQuick
import "."

// calendario, mismo overlay que wifi/bt
// dos vistas: cuadrícula del mes, y los doce meses tocando el título
Item {
    id: popup

    signal closed

    // as tall as what it holds: with the sheet's 14 px margin this leaves
    // about as much space under the footer as over the title. it was 44,
    // an empty band (the Wi-Fi and notifications panels had the same)
    implicitHeight: col.implicitHeight + 4

    // the tallest the panel may be: the sheet's room in the control center,
    // set by ExpandedPanel. 0 = unknown
    property real maxHeight: 0

    // a week's row: as tall as the room allows, 36 to 46 px. at a fixed 30
    // under columns about 64 px wide the month looked squashed
    readonly property real filaAlto: {
        if (popup.maxHeight <= 0)
            return 40;
        // the rest of the column: title bar, month bar, footer, the
        // weekday initials with their gap, the spacing between them, and
        // implicitHeight's 4
        const resto = titleBar.height + mesBar.height + pie.height + 22 + vistaDias.spacing + 3 * col.spacing + 4;
        return Math.max(36, Math.min(46, Math.floor((popup.maxHeight - resto) / 6)));
    }

    // ── fechas ──
    // reviso hoy cada minuto, así no se pega en el día de ayer si queda toda la noche abierto
    property date hoy: new Date()

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: {
            const ahora = new Date();
            if (ahora.getDate() !== popup.hoy.getDate() || ahora.getMonth() !== popup.hoy.getMonth() || ahora.getFullYear() !== popup.hoy.getFullYear())
                popup.hoy = ahora;
        }
    }

    // mes que se está mirando
    property int verMes: hoy.getMonth()
    property int verAnio: hoy.getFullYear()

    // día elegido a mano, vacío = ninguno
    property date elegido: new Date(NaN)
    readonly property bool haySeleccion: !isNaN(elegido.getTime())

    // false = cuadrícula del mes, true = los doce meses
    property bool eligiendoMes: false

    readonly property var loc: Cfg.locale

    // lunes primero en español, domingo si no
    readonly property int primerDia: loc.firstDayOfWeek

    function mover(meses) {
        let m = popup.verMes + meses;
        let a = popup.verAnio;
        while (m < 0) {
            m += 12;
            a--;
        }
        while (m > 11) {
            m -= 12;
            a++;
        }
        popup.verMes = m;
        popup.verAnio = a;
    }

    function volverAHoy() {
        popup.verMes = popup.hoy.getMonth();
        popup.verAnio = popup.hoy.getFullYear();
        popup.elegido = new Date(popup.hoy.getFullYear(), popup.hoy.getMonth(), popup.hoy.getDate());
        popup.eligiendoMes = false;
    }

    function mismoDia(a, b) {
        return a.getDate() === b.getDate() && a.getMonth() === b.getMonth() && a.getFullYear() === b.getFullYear();
    }

    // semana iso: la 1 contiene el primer jueves del año
    function semanaDe(d) {
        const x = new Date(d.getFullYear(), d.getMonth(), d.getDate());
        const dia = (x.getDay() + 6) % 7;     // lunes = 0
        x.setDate(x.getDate() - dia + 3);     // jueves de esta semana
        const primerJueves = new Date(x.getFullYear(), 0, 4);
        const dia2 = (primerJueves.getDay() + 6) % 7;
        primerJueves.setDate(primerJueves.getDate() - dia2 + 3);
        return 1 + Math.round((x - primerJueves) / (7 * 24 * 3600 * 1000));
    }

    // 42 días fijos (6 semanas), si no el panel cambia de alto al pasar de página
    readonly property var dias: {
        const primero = new Date(popup.verAnio, popup.verMes, 1);
        let corrimiento = primero.getDay() - popup.primerDia;
        if (corrimiento < 0)
            corrimiento += 7;

        const salida = [];
        for (var i = 0; i < 42; i++) {
            const d = new Date(popup.verAnio, popup.verMes, 1 - corrimiento + i);
            salida.push({
                fecha: d,
                dia: d.getDate(),
                esteMes: d.getMonth() === popup.verMes
            });
        }
        return salida;
    }

    Column {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: 10

        // ── barra de título ──
        Item {
            id: titleBar
            width: parent.width
            height: 26

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: Cfg.t("CALENDARIO")
                color: Theme.fg
                font.family: Theme.font
                font.pixelSize: Theme.labelSize
                font.weight: Theme.labelWeight
                font.letterSpacing: Theme.labelSpacing
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                // volver a hoy, solo si hace falta
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: hoyTxt.implicitWidth + 20
                    height: 26
                    radius: height / 2
                    color: hoyMa.containsMouse ? Theme.inverted : Theme.surfaceAlt
                    visible: popup.verMes !== popup.hoy.getMonth() || popup.verAnio !== popup.hoy.getFullYear()

                    Behavior on color {
                        ColorAnimation {
                            duration: Theme.durShort
                        }
                    }

                    Text {
                        id: hoyTxt
                        anchors.centerIn: parent
                        text: Cfg.t("HOY")
                        color: hoyMa.containsMouse ? Theme.invertedFg : Theme.fgDim
                        font.family: Theme.font
                        font.pixelSize: Theme.labelSize
                        font.weight: Theme.labelWeight
                        font.letterSpacing: Theme.labelSpacing
                    }

                    MouseArea {
                        id: hoyMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: popup.volverAHoy()
                    }
                }

                Rectangle {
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
        }

        // ── mes y año, con flechas ──
        component Flecha: Rectangle {
            id: fl
            property string icono: ""
            signal apretada

            width: 30
            height: 30
            radius: height / 2
            color: fMa.containsMouse ? Qt.alpha(Theme.fg, Theme.stateHover) : Qt.alpha(Theme.fg, 0)

            Behavior on color {
                ColorAnimation {
                    duration: Theme.durShort
                }
            }

            Text {
                anchors.centerIn: parent
                text: fl.icono
                color: fMa.containsMouse ? Theme.fg : Theme.fgDim
                font.family: Theme.fontIcons
                font.pixelSize: 20
            }

            MouseArea {
                id: fMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: fl.apretada()
            }
        }

        Item {
            id: mesBar
            width: parent.width
            height: 34

            Flecha {
                id: atras
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                icono: "chevron_left"
                // en la vista de meses las flechas cambian el año
                onApretada: popup.eligiendoMes ? popup.verAnio-- : popup.mover(-1)
            }

            // el título abre y cierra la vista de meses
            Rectangle {
                anchors.left: atras.right
                anchors.right: adelante.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 4
                anchors.rightMargin: 4
                height: 32
                radius: height / 2
                color: tituloMa.containsMouse || popup.eligiendoMes ? Qt.alpha(Theme.fg, Theme.stateHover) : Qt.alpha(Theme.fg, 0)

                Behavior on color {
                    ColorAnimation {
                        duration: Theme.durShort
                    }
                }

                Text {
                    anchors.centerIn: parent
                    text: {
                        if (popup.eligiendoMes)
                            return String(popup.verAnio);
                        const d = new Date(popup.verAnio, popup.verMes, 1);
                        return Cfg.capFirst(popup.loc.standaloneMonthName(d.getMonth(), Locale.LongFormat)) + " " + popup.verAnio;
                    }
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: Theme.labelSizeLarge
                    font.weight: Theme.labelWeight
                    font.letterSpacing: Theme.labelSpacing
                }

                MouseArea {
                    id: tituloMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: popup.eligiendoMes = !popup.eligiendoMes
                }
            }

            Flecha {
                id: adelante
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                icono: "chevron_right"
                onApretada: popup.eligiendoMes ? popup.verAnio++ : popup.mover(1)
            }
        }

        // ── vista de los días ──
        // the weekday initials and six weeks; the months view fits the same
        Item {
            width: parent.width
            height: 22 + vistaDias.spacing + 6 * popup.filaAlto
            clip: true

            // las dos vistas se cruzan, días sube mientras entran los meses
            Column {
                id: vistaDias
                width: parent.width
                spacing: 4

                opacity: popup.eligiendoMes ? 0 : 1
                visible: opacity > 0
                y: popup.eligiendoMes ? -14 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theme.durShort
                    }
                }
                Behavior on y {
                    NumberAnimation {
                        duration: Theme.durMedium
                        easing.type: Easing.Bezier
                        easing.bezierCurve: Theme.emphasizedDecel
                    }
                }

                // iniciales de los días de la semana
                Row {
                    width: parent.width

                    Repeater {
                        model: 7

                        Text {
                            required property int index
                            width: vistaDias.width / 7
                            height: 22
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            text: {
                                // el 0 de qt es domingo, se corre según el idioma
                                const d = (popup.primerDia + index) % 7;
                                return Cfg.capFirst(popup.loc.dayName(d, Locale.ShortFormat).substring(0, 2));
                            }
                            color: Theme.fg
                            font.family: Theme.font
                            font.pixelSize: Theme.labelSize
                            font.weight: Theme.labelWeight
                            font.letterSpacing: Theme.labelSpacing
                        }
                    }
                }

                // cuadrícula de seis semanas
                Grid {
                    width: parent.width
                    columns: 7
                    rows: 6

                    Repeater {
                        model: popup.dias

                        Item {
                            id: celda
                            required property var modelData
                            required property int index

                            width: vistaDias.width / 7
                            height: popup.filaAlto

                            readonly property bool esHoy: popup.mismoDia(modelData.fecha, popup.hoy)
                            readonly property bool esElegido: popup.haySeleccion && popup.mismoDia(modelData.fecha, popup.elegido)

                            Rectangle {
                                anchors.centerIn: parent
                                width: Math.min(36, popup.filaAlto - 4)
                                height: width
                                radius: height / 2

                                // hoy relleno, elegido a mano solo con contorno
                                color: celda.esHoy ? Theme.inverted : dMa.containsMouse ? Qt.alpha(Theme.fg, Theme.stateHover) : Qt.alpha(Theme.fg, 0)
                                border.width: celda.esElegido && !celda.esHoy ? 1.5 : 0
                                border.color: Theme.fgDim

                                Behavior on color {
                                    ColorAnimation {
                                        duration: Theme.durShort
                                    }
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: celda.modelData.dia
                                    color: {
                                        if (celda.esHoy)
                                            return Theme.invertedFg;
                                        return celda.modelData.esteMes ? Theme.fg : Theme.fgFaint;
                                    }
                                    font.family: Theme.fontDots
                                    font.features: Theme.numFeatures
                                    font.pixelSize: 15
                                    font.weight: Font.Bold
                                }

                                MouseArea {
                                    id: dMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        popup.elegido = celda.modelData.fecha;
                                        // tocar un día de otro mes lleva a ese mes
                                        if (!celda.modelData.esteMes) {
                                            popup.verMes = celda.modelData.fecha.getMonth();
                                            popup.verAnio = celda.modelData.fecha.getFullYear();
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ── vista de los doce meses ──
            Grid {
                id: vistaMeses
                width: parent.width
                columns: 4
                rows: 3

                opacity: popup.eligiendoMes ? 1 : 0
                visible: opacity > 0
                y: popup.eligiendoMes ? 0 : 14

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theme.durShort
                    }
                }
                Behavior on y {
                    NumberAnimation {
                        duration: Theme.durMedium
                        easing.type: Easing.Bezier
                        easing.bezierCurve: Theme.emphasizedDecel
                    }
                }

                Repeater {
                    model: 12

                    Item {
                        id: mesItem
                        required property int index
                        width: vistaMeses.width / 4
                        height: vistaMeses.parent.height / 3

                        readonly property bool esteMes: index === popup.hoy.getMonth() && popup.verAnio === popup.hoy.getFullYear()

                        Rectangle {
                            anchors.centerIn: parent
                            width: parent.width - 8
                            height: parent.height - 12
                            radius: Theme.shapeMd
                            color: {
                                if (mesItem.index === popup.verMes)
                                    return Theme.inverted;
                                return mMa.containsMouse ? Theme.surfaceHigh : Theme.surfaceAlt;
                            }
                            border.width: mesItem.esteMes && mesItem.index !== popup.verMes ? 1.5 : 0
                            border.color: Theme.fgDim

                            Behavior on color {
                                ColorAnimation {
                                    duration: Theme.durShort
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: Cfg.capFirst(popup.loc.standaloneMonthName(mesItem.index, Locale.ShortFormat))
                                color: mesItem.index === popup.verMes ? Theme.invertedFg : Theme.fg
                                font.family: Theme.font
                                font.pixelSize: Theme.labelSize
                                font.weight: Theme.labelWeight
                                font.letterSpacing: Theme.labelSpacing
                            }

                            MouseArea {
                                id: mMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    popup.verMes = mesItem.index;
                                    popup.eligiendoMes = false;
                                }
                            }
                        }
                    }
                }
            }
        }

        // ── pie: día elegido, escrito entero ──
        Rectangle {
            id: pie
            width: parent.width
            height: 46
            radius: Theme.shapeLg
            color: Theme.surfaceAlt

            readonly property date foco: popup.haySeleccion ? popup.elegido : popup.hoy

            Text {
                id: numGrande
                anchors.left: parent.left
                anchors.leftMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                text: pie.foco.getDate()
                color: Theme.fg
                font.family: Theme.fontDots
                font.features: Theme.numFeatures
                font.pixelSize: 24
                font.weight: Font.Bold
            }

            Column {
                anchors.left: numGrande.right
                anchors.leftMargin: 12
                anchors.right: parent.right
                anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1

                Text {
                    width: parent.width
                    text: Cfg.capFirst(popup.loc.dayName(pie.foco.getDay(), Locale.LongFormat))
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: Theme.labelSizeLarge
                    font.weight: Theme.labelWeight
                    font.letterSpacing: Theme.labelSpacing
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    text: {
                        const f = pie.foco;
                        const mes = Cfg.capFirst(popup.loc.standaloneMonthName(f.getMonth(), Locale.LongFormat));
                        return mes + " " + f.getFullYear() + " · " + Cfg.t("Semana") + " " + popup.semanaDe(f);
                    }
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: Theme.labelSize
                    font.weight: Theme.labelWeight
                    font.letterSpacing: Theme.labelSpacing
                    elide: Text.ElideRight
                }
            }
        }
    }
}
