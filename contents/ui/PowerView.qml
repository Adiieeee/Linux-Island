import QtQuick
import org.kde.plasma.private.sessions as Sessions
import "."

// power panel: sleep, log out, hibernate, restart, shut down. everything goes
// through Plasma's SessionManagement, the same API as KDE's own menus, not
// systemctl: the session closes in order and apps get to save. log out,
// restart and shut down show KDE's own confirmation screen, with its
// countdown and Cancel (ConfirmationMode.Default follows System Settings'
// "Ask for confirmation"); sleep and hibernate run at once, as in KDE
Item {
    id: popup

    signal closed

    // a short row of buttons on a sheet as wide as they are, centred over
    // the island (ExpandedPanel sizes the sheet from implicitWidth). it was
    // a title bar and one full-width row per action, which left a long
    // empty strip right of each name. no title or close button: a click on
    // the dimmed island around it closes it, as with every panel
    implicitWidth: fila.implicitWidth
    implicitHeight: fila.implicitHeight

    // typed, not var (hard rule 1). its canSuspend / canHibernate decide
    // which buttons show, and follow the machine live
    readonly property Sessions.SessionManagement session: Sessions.SessionManagement {}

    // every button as wide as the widest name needs, never under 76
    readonly property real tileWidth: {
        let w = 0;
        for (let i = 0; i < fila.children.length; i++) {
            const c = fila.children[i];
            if (c.labelWidth !== undefined)
                w = Math.max(w, c.labelWidth);
        }
        return Math.max(76, Math.ceil(w) + 20);
    }

    // ── one button: icon over its name ──
    component Opcion: Rectangle {
        id: op
        property string icono: ""
        property string titulo: ""
        // ends the session or powers off: red icon
        property bool pesada: false
        readonly property real labelWidth: nombre.implicitWidth

        // the button was clicked; each one's handler does its action
        signal triggered

        width: popup.tileWidth
        height: 74
        radius: Theme.shapeMd
        color: opMa.pressed ? Theme.surfaceTop : opMa.containsMouse ? Theme.surfaceHigh : Theme.surfaceAlt

        Behavior on color {
            ColorAnimation {
                duration: Theme.durShort
            }
        }

        Column {
            anchors.centerIn: parent
            spacing: 6

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: op.icono
                color: op.pesada ? Theme.alert : Theme.fg
                font.family: Theme.fontIcons
                font.pixelSize: 24
            }

            Text {
                id: nombre
                anchors.horizontalCenter: parent.horizontalCenter
                text: op.titulo
                color: Theme.fg
                font.family: Theme.font
                font.pixelSize: Theme.bodySmall
                font.weight: Font.Medium
            }
        }

        MouseArea {
            id: opMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: op.triggered()
        }
    }

    Row {
        id: fila
        anchors.centerIn: parent
        spacing: 8

        Opcion {
            icono: "bedtime"
            titulo: Cfg.t("SUSPENDER")
            visible: popup.session.canSuspend
            onTriggered: {
                popup.session.suspend();
                popup.closed();
            }
        }

        Opcion {
            icono: "logout"
            titulo: Cfg.t("CERRAR SESIÓN")
            pesada: true
            onTriggered: {
                popup.session.requestLogout(Sessions.SessionManagement.Default);
                popup.closed();
            }
        }

        Opcion {
            icono: "downloading"
            titulo: Cfg.t("HIBERNAR")
            visible: popup.session.canHibernate
            pesada: true
            onTriggered: {
                popup.session.hibernate();
                popup.closed();
            }
        }

        Opcion {
            icono: "restart_alt"
            titulo: Cfg.t("REINICIAR")
            pesada: true
            onTriggered: {
                popup.session.requestReboot(Sessions.SessionManagement.Default);
                popup.closed();
            }
        }

        Opcion {
            icono: "power_settings_new"
            titulo: Cfg.t("APAGAR")
            pesada: true
            onTriggered: {
                popup.session.requestShutdown(Sessions.SessionManagement.Default);
                popup.closed();
            }
        }
    }
}
