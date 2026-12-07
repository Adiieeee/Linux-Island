pragma ComponentBehavior: Bound

import QtQuick
import "."

// timer panel, opened from the control center's big clock. with no timer:
// the minutes to count down (− and +, the mouse wheel, or a preset), then
// Start. while one runs or is paused: a big ring with the time left, +1
// min, pause or resume, and cancel. the notch shows it meanwhile
// (CompactPill, TimerRing); the countdown itself is Countdown.qml
Item {
    id: popup

    signal closed

    // just the content: ExpandedPanel's overlay box pads it
    implicitHeight: col.implicitHeight

    // the minutes picked before Start; the last length started to begin with
    property int minutes: Math.max(1, Math.round(Countdown.lastSeconds / 60))
    readonly property int maxMinutes: Math.floor(Countdown.maxSeconds / 60)

    function step(by: int): void {
        popup.minutes = Math.max(1, Math.min(popup.maxMinutes, popup.minutes + by));
    }

    readonly property var presets: [1, 3, 5, 10, 15, 25, 30, 60]

    // a round icon button (− and +)
    component RoundButton: Rectangle {
        id: rb
        property string icon: ""
        property int iconSize: 20
        signal clicked

        width: 40
        height: width
        radius: width / 2
        color: rbMa.containsMouse ? Theme.surfaceHigh : Theme.surfaceAlt

        Behavior on color {
            ColorAnimation {
                duration: Theme.durShort
            }
        }

        Text {
            anchors.centerIn: parent
            text: rb.icon
            color: Theme.fg
            font.family: Theme.fontIcons
            font.pixelSize: rb.iconSize
        }

        MouseArea {
            id: rbMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: rb.clicked()
        }
    }

    // a wide button with an icon and a word. strong: the main action, in
    // the inverted colours
    component WideButton: Rectangle {
        id: wb
        property string icon: ""
        property string text: ""
        property bool strong: false
        signal clicked

        height: 44
        radius: Theme.shapeMd
        color: wb.strong ? Theme.inverted : wbMa.containsMouse ? Theme.surfaceHigh : Theme.surfaceAlt
        opacity: wb.strong && wbMa.containsMouse ? 0.88 : 1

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
                text: wb.icon
                color: wb.strong ? Theme.invertedFg : Theme.fg
                font.family: Theme.fontIcons
                font.pixelSize: 20
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: wb.text
                color: wb.strong ? Theme.invertedFg : Theme.fg
                font.family: Theme.font
                font.pixelSize: Theme.bodyMedium
                font.weight: Font.Medium
            }
        }

        MouseArea {
            id: wbMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: wb.clicked()
        }
    }

    Column {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: 14

        // ── title bar ──
        Item {
            width: parent.width
            height: 26

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: Cfg.t("TEMPORIZADOR")
                color: Theme.fgDim
                font.family: Theme.font
                font.pixelSize: Theme.labelSmall
                font.letterSpacing: Theme.labelSpacing
            }

            Rectangle {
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

        // ── no timer: pick the minutes ──
        Column {
            width: parent.width
            spacing: 14
            visible: !Countdown.active

            // − 05:00 +; the wheel over it steps too
            Item {
                width: parent.width
                height: 56

                RoundButton {
                    anchors.right: pickedText.left
                    anchors.rightMargin: 24
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "remove"
                    onClicked: popup.step(-1)
                }

                TextMetrics {
                    id: pickedMetrics
                    font: pickedText.font
                    text: "00:00"
                }

                Text {
                    id: pickedText
                    anchors.centerIn: parent
                    width: pickedMetrics.advanceWidth
                    horizontalAlignment: Text.AlignHCenter
                    text: String(popup.minutes).padStart(2, "0") + ":00"
                    color: Theme.fg
                    font.family: Theme.fontDots
                    font.features: Theme.numFeatures
                    font.pixelSize: Theme.displayLarge
                    font.weight: Font.Bold
                }

                RoundButton {
                    anchors.left: pickedText.right
                    anchors.leftMargin: 24
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "add"
                    onClicked: popup.step(1)
                }

                WheelHandler {
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    onWheel: event => popup.step(event.angleDelta.y > 0 ? 1 : event.angleDelta.y < 0 ? -1 : 0)
                }
            }

            // presets: set the minutes above, Start starts
            Row {
                id: presetRow
                width: parent.width
                spacing: 6

                Repeater {
                    model: popup.presets

                    Rectangle {
                        id: chip
                        required property int modelData
                        readonly property bool picked: popup.minutes === chip.modelData

                        width: (presetRow.width - presetRow.spacing * (popup.presets.length - 1)) / popup.presets.length
                        height: 34
                        radius: height / 2
                        color: chip.picked ? Theme.inverted : chipMa.containsMouse ? Theme.surfaceHigh : Theme.surfaceAlt

                        Behavior on color {
                            ColorAnimation {
                                duration: Theme.durShort
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: chip.modelData + " " + Cfg.t("min")
                            color: chip.picked ? Theme.invertedFg : Theme.fg
                            font.family: Theme.fontDots
                            font.features: Theme.numFeatures
                            font.pixelSize: Theme.bodySmall
                            font.weight: Font.Medium
                        }

                        MouseArea {
                            id: chipMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: popup.minutes = chip.modelData
                        }
                    }
                }
            }

            WideButton {
                width: parent.width
                strong: true
                icon: "play_arrow"
                text: Cfg.t("Iniciar")
                onClicked: Countdown.start(popup.minutes * 60)
            }
        }

        // ── a timer running or paused ──
        Column {
            width: parent.width
            spacing: 14
            visible: Countdown.active

            TimerRing {
                anchors.horizontalCenter: parent.horizontalCenter
                size: 150
                thickness: 6
                label: Countdown.clock
                labelSize: Theme.displayLarge
            }

            Row {
                id: runRow
                width: parent.width
                spacing: 8

                readonly property real third: (width - 2 * spacing) / 3

                WideButton {
                    width: runRow.third
                    icon: "add"
                    text: Cfg.t("1 min")
                    onClicked: Countdown.add(60)
                }

                WideButton {
                    width: runRow.third
                    icon: Countdown.paused ? "play_arrow" : "pause"
                    text: Countdown.paused ? Cfg.t("Reanudar") : Cfg.t("Pausar")
                    onClicked: Countdown.paused ? Countdown.resume() : Countdown.pause()
                }

                WideButton {
                    width: runRow.third
                    icon: "close"
                    text: Cfg.t("Cancelar")
                    onClicked: Countdown.cancel()
                }
            }
        }
    }
}
