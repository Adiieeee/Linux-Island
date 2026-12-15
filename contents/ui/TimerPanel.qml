pragma ComponentBehavior: Bound

import QtQuick
import "."

// timer panel, opened from the control center's big clock. with no timer:
// the time to count down, typed (minutes, or m:ss; Enter starts) or set
// with − and +, the mouse wheel or a preset, then Start. while one runs or
// is paused: a big ring with the time left, +1 min, pause or resume, and
// cancel. the notch shows it meanwhile (CompactPill); the countdown itself
// is Countdown.qml
Item {
    id: popup

    signal closed

    // just the content: ExpandedPanel's overlay box pads it
    implicitHeight: col.implicitHeight

    // the time picked before Start, in seconds; the last length started to
    // begin with
    property int seconds: Countdown.lastSeconds
    onSecondsChanged: pickedInput.text = popup.fmt(popup.seconds)

    function fmt(s: int): string {
        return String(Math.floor(s / 60)).padStart(2, "0") + ":" + String(s % 60).padStart(2, "0");
    }

    // a whole minute more or less; not below a second
    function step(by: int): void {
        pickedInput.focus = false;
        const next = Math.min(Countdown.maxSeconds, popup.seconds + by * 60);
        if (next >= 1)
            popup.seconds = next;
    }

    // what was typed, if it reads as a time; else the field goes back
    function commit(): void {
        const s = Countdown.parse(pickedInput.text);
        if (s > 0)
            popup.seconds = s;
        pickedInput.text = popup.fmt(popup.seconds);
    }

    function startTimer(): void {
        if (pickedInput.activeFocus)
            popup.commit();
        pickedInput.focus = false;
        Countdown.start(popup.seconds);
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
                font.pixelSize: Theme.labelSize
                font.weight: Theme.labelWeight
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

            // − 05:00 +; the wheel over it steps too. the time itself is a
            // field: a click selects it all, so typing replaces it
            Item {
                width: parent.width
                height: 72

                RoundButton {
                    anchors.right: pickedBox.left
                    anchors.rightMargin: 12
                    anchors.verticalCenter: pickedBox.verticalCenter
                    icon: "remove"
                    onClicked: popup.step(-1)
                }

                TextMetrics {
                    id: pickedMetrics
                    font: pickedInput.font
                    text: "00:00"
                }

                // lit on hover, and a little more while typing
                Rectangle {
                    id: pickedBox
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    width: pickedMetrics.advanceWidth + 28
                    height: 52
                    radius: Theme.shapeMd
                    color: pickedInput.activeFocus ? Qt.alpha(Theme.fg, Theme.statePressed) : pickedMa.containsMouse ? Qt.alpha(Theme.fg, Theme.stateHover) : Qt.alpha(Theme.fg, 0)

                    Behavior on color {
                        ColorAnimation {
                            duration: Theme.durShort
                        }
                    }

                    TextInput {
                        id: pickedInput
                        anchors.centerIn: parent
                        width: pickedMetrics.advanceWidth
                        horizontalAlignment: TextInput.AlignHCenter
                        text: popup.fmt(popup.seconds)
                        color: Theme.fg
                        font.family: Theme.fontDots
                        font.features: Theme.numFeatures
                        font.pixelSize: Theme.displayLarge
                        font.weight: Font.Bold
                        selectByMouse: true
                        selectionColor: Qt.alpha(Theme.fg, 0.25)
                        selectedTextColor: Theme.fg
                        maximumLength: 5
                        inputMethodHints: Qt.ImhPreferNumbers
                        // minutes, or minutes and seconds after a colon
                        validator: RegularExpressionValidator {
                            regularExpression: /^\d{0,2}(:\d{0,2})?$/
                        }

                        onAccepted: popup.startTimer()
                        onActiveFocusChanged: if (!activeFocus)
                            popup.commit()
                        Keys.onEscapePressed: {
                            pickedInput.text = popup.fmt(popup.seconds);
                            pickedInput.focus = false;
                        }
                    }

                    // until it has the keyboard, a click takes it and
                    // selects everything; then the field's own mouse works
                    MouseArea {
                        id: pickedMa
                        anchors.fill: parent
                        enabled: !pickedInput.activeFocus
                        hoverEnabled: true
                        cursorShape: Qt.IBeamCursor
                        onClicked: {
                            pickedInput.forceActiveFocus();
                            pickedInput.selectAll();
                        }
                    }
                }

                // how to type it, while typing
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    opacity: pickedInput.activeFocus ? 1 : 0
                    text: Cfg.t("Minutos o m:ss · Enter para iniciar")
                    color: Theme.fgDim
                    font.family: Theme.font
                    font.pixelSize: Theme.labelMedium

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theme.durShort
                        }
                    }
                }

                RoundButton {
                    anchors.left: pickedBox.right
                    anchors.leftMargin: 12
                    anchors.verticalCenter: pickedBox.verticalCenter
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
                        readonly property bool picked: popup.seconds === chip.modelData * 60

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
                            onClicked: {
                                pickedInput.focus = false;
                                popup.seconds = chip.modelData * 60;
                            }
                        }
                    }
                }
            }

            WideButton {
                width: parent.width
                strong: true
                icon: "play_arrow"
                text: Cfg.t("Iniciar")
                onClicked: popup.startTimer()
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
