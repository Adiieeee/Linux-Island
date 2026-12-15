import QtQuick
import "."

// status cards row: network and bluetooth (sound lives in SliderCard)
Row {
    id: root
    spacing: 8

    property real pillWidth: (width - spacing) / 2

    // la isla escucha esto para abrir el panel correspondiente
    signal requestPanel(string mode)

    // ── red ──
    // lit (white) while Wi-Fi is on, connected or not, or a cable is in:
    // it used to light only once connected, so Wi-Fi switched on but not
    // yet on a network looked the same as Wi-Fi off. the line under the
    // name tells connected from not
    readonly property bool isEthernet: Net.connected && !Net.isWifi
    // Net.connected trails a switch-off by up to a tick, wifiEnabled doesn't
    readonly property bool wifiConnected: Net.wifiEnabled && Net.connected && Net.isWifi
    readonly property bool lit: Net.wifiEnabled || root.isEthernet

    // ethernet si hay cable, wifi si no
    Rectangle {
        id: netPill
        width: root.pillWidth
        height: 52
        radius: Theme.toggleRadius
        color: root.lit ? Theme.inverted : netMa.containsMouse ? Theme.fillHigh : Theme.fillAlt

        Behavior on color {
            ColorAnimation {
                duration: Theme.durMedium
            }
        }

        MouseArea {
            id: netMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton)
                    root.requestPanel("wifi");
                else
                    Net.toggleWifi();
            }
        }

        Rectangle {
            id: netIconBg
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            width: 34
            height: 34
            radius: height / 2
            color: root.lit ? Theme.invertedFg : Theme.fillHigh

            Behavior on color {
                ColorAnimation {
                    duration: Theme.durMedium
                }
            }

            Text {
                anchors.centerIn: parent
                text: !root.lit ? "wifi_off" : root.isEthernet && !root.wifiConnected ? "lan" : "wifi"
                color: root.lit ? Theme.inverted : Theme.fgDim
                font.family: Theme.fontIcons
                font.pixelSize: 18
            }
        }

        Column {
            anchors.left: netIconBg.right
            anchors.leftMargin: 9
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0

            Text {
                width: parent.width
                text: {
                    if (root.wifiConnected)
                        return Net.connectionName || "Wi-Fi";
                    if (root.isEthernet)
                        return "Ethernet";
                    return "Wi-Fi";
                }
                color: root.lit ? Theme.invertedFg : Theme.fg
                font.family: Theme.font
                font.pixelSize: Theme.labelSizeLarge
                font.weight: Theme.labelWeight
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                text: {
                    if (root.wifiConnected || root.isEthernet)
                        return Cfg.t("CONECTADO");
                    if (Net.wifiEnabled)
                        return Cfg.t("NO CONECTADO");
                    return Cfg.t("APAGADO");
                }
                color: root.lit ? Theme.invertedFg : Theme.fgDim
                font.letterSpacing: Theme.labelSpacing
                font.family: Theme.font
                font.pixelSize: Theme.labelSize
                font.weight: Theme.labelWeight
                elide: Text.ElideRight
            }
        }
    }

    // ── bluetooth (clic para encender/apagar) ──
    Rectangle {
        id: btPill
        readonly property bool on: Net.btEnabled
        // read on every network tick, not only with the Bluetooth panel open
        readonly property var connectedDevice: Net.btConnected.length > 0 ? Net.btConnected[0] : null

        width: root.pillWidth
        height: 52
        radius: Theme.toggleRadius
        color: on ? Theme.inverted : btMa.containsMouse ? Theme.fillHigh : Theme.fillAlt

        Behavior on color {
            ColorAnimation {
                duration: Theme.durMedium
            }
        }

        Rectangle {
            id: btIconBg
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            width: 34
            height: 34
            radius: height / 2
            color: btPill.on ? Theme.invertedFg : Theme.fillHigh

            Behavior on color {
                ColorAnimation {
                    duration: Theme.durMedium
                }
            }

            Text {
                anchors.centerIn: parent
                text: btPill.on ? "bluetooth" : "bluetooth_disabled"
                color: btPill.on ? Theme.inverted : Theme.fgDim
                font.family: Theme.fontIcons
                font.pixelSize: 18
            }
        }

        Column {
            anchors.left: btIconBg.right
            anchors.leftMargin: 9
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0

            Text {
                width: parent.width
                text: "Bluetooth"
                color: btPill.on ? Theme.invertedFg : Theme.fg
                font.family: Theme.font
                font.pixelSize: Theme.labelSizeLarge
                font.weight: Theme.labelWeight
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                text: {
                    if (!btPill.on)
                        return Cfg.t("APAGADO");
                    return btPill.connectedDevice?.name ?? Cfg.t("ENCENDIDO");
                }
                color: btPill.on ? Theme.invertedFg : Theme.fgDim
                font.letterSpacing: Theme.labelSpacing
                font.family: Theme.font
                font.pixelSize: Theme.labelSize
                font.weight: Theme.labelWeight
                elide: Text.ElideRight
            }
        }

        MouseArea {
            id: btMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) {
                    root.requestPanel("bt");
                    return;
                }
                Net.toggleBt();
            }
        }
    }
}
