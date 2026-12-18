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
    // yet on a network looked the same as Wi-Fi off. as in other control
    // centers it reads "Wi-Fi" over the network's name; on but on no
    // network, macOS's way: "Not connected" and the waves greyed out.
    // a network without internet gets the waves with "!", and the Wi-Fi
    // panel spells it out
    readonly property bool isEthernet: Net.connected && !Net.isWifi
    // Net.connected trails a switch-off by up to a tick, wifiEnabled doesn't
    readonly property bool wifiConnected: Net.wifiEnabled && Net.connected && Net.isWifi
    readonly property bool lit: Net.wifiEnabled || root.isEthernet
    // Wi-Fi on, not on a network and no cable
    readonly property bool idle: Net.wifiEnabled && !root.wifiConnected && !root.isEthernet
    // on a Wi-Fi network with internet and its signal known: the icon
    // shows the signal in steps. unknown (-1) keeps the full waves
    readonly property bool signalShown: root.wifiConnected && !Net.noInternet && Net.signal_ >= 0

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

            // connected to Wi-Fi: all the arcs dim under the ones lit for
            // its signal, as in the Wi-Fi panel (Theme.signalBars)
            Text {
                anchors.centerIn: parent
                visible: root.signalShown
                text: Icons.wifi
                color: Qt.alpha(netIcon.color, Theme.signalRestAlpha)
                font.family: Theme.fontIcons
                font.pixelSize: 18
            }

            Text {
                id: netIcon
                anchors.centerIn: parent
                text: {
                    if (!root.lit)
                        return "wifi_off";
                    if (root.isEthernet)
                        return "lan";
                    if (root.wifiConnected && Net.noInternet)
                        return "android_wifi_4_bar_alert";
                    return root.signalShown ? Icons.wifiSteps[Theme.signalBars(Net.signal_)] : "wifi";
                }
                // greyed out (a state, so grey) while on no network
                color: root.idle ? Theme.mezcla(Theme.inverted, Theme.invertedFg, 0.55) : root.lit ? Theme.inverted : Theme.fgDim

                Behavior on color {
                    ColorAnimation {
                        duration: Theme.durMedium
                    }
                }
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
                text: root.isEthernet ? "Ethernet" : "Wi-Fi"
                color: root.lit ? Theme.invertedFg : Theme.fg
                font.family: Theme.font
                font.pixelSize: Theme.labelSize
                font.weight: Theme.labelWeight
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                text: {
                    if (root.wifiConnected)
                        return Net.connectionName || Cfg.t("CONECTADO");
                    if (root.isEthernet)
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
        // two or more connected: "2 devices connected" in place of a name,
        // since only one would fit and the rest wouldn't show at all
        readonly property int connectedCount: Net.btConnected.length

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
                font.pixelSize: Theme.labelSize
                font.weight: Theme.labelWeight
                elide: Text.ElideRight
            }

            Item {
                width: parent.width
                height: btSub.implicitHeight

                Text {
                    id: btSub
                    width: parent.width
                    visible: !btPill.on || btPill.connectedCount < 2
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

                // the count in the numbers' font, the words in the label's
                Row {
                    visible: btPill.on && btPill.connectedCount >= 2

                    Text {
                        id: btCount
                        text: btPill.connectedCount
                        color: btSub.color
                        font.family: Theme.fontDots
                        font.features: Theme.numFeatures
                        font.pixelSize: Theme.labelSize
                        font.weight: Theme.labelWeight
                    }

                    Text {
                        width: Math.min(implicitWidth, btSub.width - btCount.width)
                        text: " " + Cfg.t("dispositivos conectados")
                        color: btSub.color
                        font: btSub.font
                        elide: Text.ElideRight
                    }
                }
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
