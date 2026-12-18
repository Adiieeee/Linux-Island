import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import org.kde.layershell as LayerShell
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.taskmanager as TaskManager
import "."
import "game.js" as Game
import "windows.js" as Windows

// isla dinámica para plasma: píldora en el panel + panel emergente al clic
PlasmoidItem {
    id: root

    preferredRepresentation: compactRepresentation

    // the notch's alerts wait while the control center is open, all but
    // the volume and the brightness (Alerts.paused)
    Binding {
        target: Alerts
        property: "paused"
        value: root.expanded
    }

    // ── preferencias ──
    Binding {
        target: Cfg
        property: "lang"
        value: Plasmoid.configuration.lang
    }
    Binding {
        target: Cfg
        property: "clock24"
        value: Plasmoid.configuration.clock24
    }
    Binding {
        target: Cfg
        property: "ramUsage"
        value: Plasmoid.configuration.ramUsage
    }
    Binding {
        target: Cfg
        property: "showWorkspaces"
        value: Plasmoid.configuration.showWorkspaces
    }
    Binding {
        target: Cfg
        property: "showWeather"
        value: Plasmoid.configuration.showWeather
    }
    Binding {
        target: Cfg
        property: "showClock"
        value: Plasmoid.configuration.showClock
    }
    Binding {
        target: Cfg
        property: "showBattery"
        value: Plasmoid.configuration.showBattery
    }
    Binding {
        target: Cfg
        property: "showMini"
        value: Plasmoid.configuration.showMini
    }
    Binding {
        target: Cfg
        property: "showLyrics"
        value: Plasmoid.configuration.showLyrics
    }
    Binding {
        target: Cfg
        property: "tintIsland"
        value: Plasmoid.configuration.tintIsland
    }
    Binding {
        target: Cfg
        property: "notchOverGames"
        value: Plasmoid.configuration.notchOverGames
    }
    Binding {
        target: Cfg
        property: "alertVolume"
        value: Plasmoid.configuration.alertVolume
    }
    Binding {
        target: Cfg
        property: "alertMic"
        value: Plasmoid.configuration.alertMic
    }
    Binding {
        target: Cfg
        property: "alertOutput"
        value: Plasmoid.configuration.alertOutput
    }
    Binding {
        target: Cfg
        property: "alertBrightness"
        value: Plasmoid.configuration.alertBrightness
    }
    Binding {
        target: Cfg
        property: "alertClipboard"
        value: Plasmoid.configuration.alertClipboard
    }
    Binding {
        target: Cfg
        property: "alertBluetooth"
        value: Plasmoid.configuration.alertBluetooth
    }
    Binding {
        target: Cfg
        property: "alertCharger"
        value: Plasmoid.configuration.alertCharger
    }
    Binding {
        target: Cfg
        property: "alertBattery"
        value: Plasmoid.configuration.alertBattery
    }
    Binding {
        target: Cfg
        property: "alertRecord"
        value: Plasmoid.configuration.alertRecord
    }
    Binding {
        target: Cfg
        property: "weatherCity"
        value: Plasmoid.configuration.weatherCity
    }
    Binding {
        target: Cfg
        property: "colorFondo"
        value: Plasmoid.configuration.colorFondo
    }
    Binding {
        target: Cfg
        property: "colorTarjeta"
        value: Plasmoid.configuration.colorTarjeta
    }
    Binding {
        target: Cfg
        property: "colorInvertida"
        value: Plasmoid.configuration.colorInvertida
    }
    Binding {
        target: Cfg
        property: "colorAlerta"
        value: Plasmoid.configuration.colorAlerta
    }
    Binding {
        target: Cfg
        property: "colorTexto"
        value: Plasmoid.configuration.colorTexto
    }
    Binding {
        target: Cfg
        property: "fuenteUi"
        value: Plasmoid.configuration.fuenteUi
    }
    Binding {
        target: Cfg
        property: "fuenteNumeros"
        value: Plasmoid.configuration.fuenteNumeros
    }
    Binding {
        target: Cfg
        property: "recFolder"
        value: Plasmoid.configuration.recFolder
    }
    Binding {
        target: Cfg
        property: "recMode"
        value: Plasmoid.configuration.recMode
    }

    // the meters, the volume and the Wi-Fi / Bluetooth state are only read
    // while the control center is open (singletons can't see `expanded`)
    Binding {
        target: SysInfo
        property: "open"
        // the game panel shows the meters too
        value: root.expanded || root.gamePanelOpen
    }
    Binding {
        target: Audio
        property: "open"
        value: root.expanded
    }
    Binding {
        target: Net
        property: "open"
        value: root.expanded
    }

    // folder and mode picked in the recording view (Recorder can't write the config)
    Connections {
        target: Recorder
        function onFolderChosen(path) {
            Plasmoid.configuration.recFolder = path;
        }
        function onModeChosen(mode) {
            Plasmoid.configuration.recMode = mode;
        }
    }

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    // ── the keyboard stays where the user was typing ──
    // opening on hover must not take the keyboard. KWin activates every
    // window it shows (Qt.WindowDoesNotAcceptFocus didn't stop it: tested,
    // Qt drops requestActivate() but KWin activates the window on show
    // anyway), so the popup does get it, and is handed straight back: on
    // entering the notch the active window is remembered, and if the popup
    // becomes active within Theme.keyboardReturnWindow after that, the
    // remembered window is activated again. a later activation, a click
    // into the popup (the timer's typed time), keeps the keyboard in the popup.
    // Plasma would close its popup as soon as it lost focus, so that's off;
    // the hover timer below closes it
    hideOnWindowDeactivate: false

    TaskManager.TasksModel {
        id: tasks
        groupMode: TaskManager.TasksModel.GroupDisabled
    }

    // ── a fullscreen window on the island's screen ──
    // for "Keep the notch over games": a fullscreen window (a game, a video)
    // covers the screen the island's panel is on, by KWin's rule (see
    // game.js). read from the same tasks model, recomputed when the active
    // window or any window's state changes (a binding can't see the
    // model's dataChanged)
    property bool gameOnIsland: false

    function refreshGame() {
        const island = root.compactRepresentationItem?.screenRect ?? null;
        const active = tasks.activeTask;
        const windows = [];
        let activeIndex = -1;
        for (let r = 0; r < tasks.count; r++) {
            const idx = tasks.index(r, 0);
            windows.push({
                fullScreen: tasks.data(idx, TaskManager.AbstractTasksModel.IsFullScreen),
                minimized: tasks.data(idx, TaskManager.AbstractTasksModel.IsMinimized),
                screen: tasks.data(idx, TaskManager.AbstractTasksModel.ScreenGeometry)
            });
            if (active.valid && active.row === r)
                activeIndex = r;
        }
        root.gameOnIsland = Game.gameOnIsland(windows, activeIndex, island);
    }

    Connections {
        target: tasks
        function onActiveTaskChanged() {
            root.refreshGame();
        }
        function onDataChanged() {
            root.refreshGame();
        }
        function onCountChanged() {
            root.refreshGame();
        }
    }

    // Plasma expanding on the shortcut, see Plasmoid.onActivated
    onExpandedChanged: if (root.expanded && root.activating)
        root.expanded = false

    // ── the notch over a fullscreen game ──
    // a fullscreen active window sits above Plasma's panels, so the panel's
    // notch is covered. this is a copy of just the notch in its own window,
    // on layer-shell's Overlay layer (above fullscreen windows), pinned to
    // the top edge of the island's screen. it never takes the keyboard, so
    // the game keeps it (prototyped outside plasmashell first: drawn above
    // a fullscreen window, hover and clicks reach it, the fullscreen window
    // stays active and gets every key).
    // with "Keep the notch over games" off it still comes up for an alert
    // (Alerts.qml: the volume, ...), then fades and goes. that one lets
    // every click through to the game and opens nothing
    Window {
        id: gameNotch

        // up only for an alert, not kept over the game
        readonly property bool alertOnly: !Cfg.notchOverGames
        visible: root.gameOnIsland && (Cfg.notchOverGames || Alerts.showing || alertFade.running)
        flags: alertOnly ? (Qt.Window | Qt.WindowTransparentForInput) : Qt.Window
        screen: root.compactRepresentationItem?.islandScreen ?? null
        // closed: the larger of the notch's width and the width it's heading
        // to (a growing notch isn't clipped, and the window is never much
        // wider than the notch, so it doesn't swallow the game's clicks
        // around it). with the game panel open it grows down and, if need
        // be, sideways to hold it; closing shrinks it back
        readonly property real notchWide: Math.ceil(Math.max(gamePill.notchWidth, gamePill.notchTarget))
        readonly property real notchHigh: root.compactRepresentationItem?.notchHeight ?? Theme.collapsedHeight
        width: root.gamePanelOpen ? Math.max(notchWide, gamePanel.implicitWidth) : notchWide
        height: notchHigh + (root.gamePanelOpen ? gamePanel.implicitHeight : 0)
        color: "transparent"

        LayerShell.Window.layer: LayerShell.Window.LayerOverlay
        LayerShell.Window.anchors: LayerShell.Window.AnchorTop
        LayerShell.Window.keyboardInteractivity: LayerShell.Window.KeyboardInteractivityNone
        LayerShell.Window.exclusionZone: -1
        // on the window's own screen (set above), not the active one.
        // layer-shell-qt 6.8 warns that screenConfiguration (used first) is
        // deprecated in favour of this. (its own screen property wants a
        // QScreen, which QML's screen list doesn't give: "Unable to assign
        // QQuickScreenInfo to QScreen")
        LayerShell.Window.wantsToBeOnActiveScreen: false
        LayerShell.Window.scope: "linuxisland-game-notch"

        // it may appear right under the pointer: don't let that open the
        // game panel (CompactPill.hoverArmed). gone (the game left
        // fullscreen, the setting went off): the panel closes and is dropped
        onVisibleChanged: {
            if (visible) {
                gamePill.disarmHover();
            } else {
                root.gamePanelOpen = false;
                root.gamePanelMade = false;
            }
        }

        // the whole window counts as "inside" for the game panel's close
        // timer: the notch, the panel and the transparent corners beside the
        // notch, so going from the notch down into the panel never reads as
        // leaving. on the root, so hover-enabled MouseAreas inside don't hide
        // the pointer from it
        HoverHandler {
            id: gameHover
        }

        // as tall as the panel's notch; the window is exactly its height,
        // so the pill's reach (to the panel's edges) is 0
        CompactPill {
            id: gamePill
            notchOnly: true
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            width: implicitWidth
            height: gameNotch.notchHigh
            onOpenRequested: root.openFromNotch()

            // up for an alert only: fades in with it and out after it
            opacity: gameNotch.alertOnly && !Alerts.showing ? 0 : 1
            Behavior on opacity {
                NumberAnimation {
                    duration: Theme.durMedium
                    easing.type: Easing.Bezier
                    easing.bezierCurve: Theme.emphasizedDecel
                }
            }
        }

        // keeps the window up while the notch fades after an alert
        Timer {
            id: alertFade
            interval: Theme.durMedium
        }

        // a timer's "done" stays until the notch is touched, but this notch
        // lets the pointer through: over the game it goes after a while
        Timer {
            interval: Theme.alertOverGameMs
            running: gameNotch.visible && gameNotch.alertOnly && Alerts.kind === "timer"
            onTriggered: Alerts.dismissTimer()
        }
        Connections {
            target: Alerts
            function onShowingChanged() {
                if (!Alerts.showing)
                    alertFade.restart();
            }
        }

        // ── the game panel ──
        // made on the first open and kept while the floating notch is up, so
        // later hovers show it at once; dropped with the notch. shown right
        // under the notch, as the control center sits under the panel
        Loader {
            id: gamePanel
            active: root.gamePanelMade
            visible: root.gamePanelOpen
            anchors.top: gamePill.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            sourceComponent: GamePanel {}
        }
    }

    // ── the game panel over a fullscreen game ──
    // the floating notch opens this instead of Plasma's popup (see
    // GamePanel.qml for why). gamePanelMade: the panel exists (from the first
    // open until the floating notch goes)
    property bool gamePanelOpen: false
    property bool gamePanelMade: false

    // closes once the pointer has been off the floating notch's window for
    // Theme.hoverCloseDelay, as the control center does
    Timer {
        interval: Theme.hoverCloseDelay
        running: root.gamePanelOpen && !gameHover.hovered
        onTriggered: root.gamePanelOpen = false
    }

    // the window id of whoever had the keyboard when hover opened the popup;
    // empty when there's nothing to hand back
    property string keyboardOwner: ""

    // the active window's id, "" when there's none
    function activeWindowId() {
        const i = tasks.activeTask;
        const ids = i.valid ? tasks.data(i, TaskManager.AbstractTasksModel.WinIdList) : null;
        return ids && ids.length ? String(ids[0]) : "";
    }

    function activateWindowId(id) {
        if (!id)
            return;
        for (let r = 0; r < tasks.count; r++) {
            const idx = tasks.index(r, 0);
            const ids = tasks.data(idx, TaskManager.AbstractTasksModel.WinIdList);
            if (ids && ids.length && String(ids[0]) === id) {
                tasks.requestActivate(idx);
                return;
            }
        }
    }

    function rememberKeyboardOwner() {
        root.keyboardOwner = root.activeWindowId();
        if (root.keyboardOwner)
            keyboardReturn.restart();
    }

    function giveKeyboardBack() {
        const owner = root.keyboardOwner;
        root.keyboardOwner = "";
        keyboardReturn.stop();
        root.activateWindowId(owner);
    }

    // past this, a popup activation is the user's own click, not the show
    Timer {
        id: keyboardReturn
        interval: Theme.keyboardReturnWindow
        onTriggered: root.keyboardOwner = ""
    }

    // the pointer reached a notch: the floating one over a game opens the
    // game panel; the panel's opens the control center and hands the
    // keyboard back afterwards
    function openFromNotch() {
        // the floating notch over a game: its own game panel, not Plasma's
        // popup (which would send the game behind the panel). up only for
        // an alert it opens nothing
        if (gameNotch.visible) {
            if (gameNotch.alertOnly)
                return;
            root.gamePanelMade = true;
            root.gamePanelOpen = true;
            return;
        }
        if (root.expanded)
            return;
        root.rememberKeyboardOwner();
        root.expanded = true;
    }

    // a click on the timer's capsule on the panel: the control center
    // opens straight on the timer's panel (pause, +1 min, cancel). not
    // over a game, where opening it would send the game behind the panel.
    // the popup is made on its first opening, so it may not be there yet
    function openTimer() {
        if (gameNotch.visible)
            return;
        if (!root.expanded) {
            root.rememberKeyboardOwner();
            root.expanded = true;
        }
        if (root.fullRepresentationItem)
            root.fullRepresentationItem.openOverlay("timer");
        else
            Qt.callLater(() => root.fullRepresentationItem?.openOverlay("timer"));
    }

    // ── a notification's app ──
    // a notification was clicked in the control center: it closes, and a
    // moment later the app's window comes forward (Windows.pick: by its
    // desktop entry, else its name). with no window, and no default action
    // run that would open one, the app is started
    property string openingEntry: ""
    property string openingName: ""
    property bool openingInvoked: false

    function openApp(entry, name, invoked) {
        root.openingEntry = entry;
        root.openingName = name;
        root.openingInvoked = invoked;
        root.expanded = false;
        openAppLater.restart();
    }

    Timer {
        id: openAppLater
        interval: Theme.raiseDelay
        onTriggered: {
            const best = Windows.pick(tasks, TaskManager.AbstractTasksModel, 0, root.openingEntry, root.openingName);
            if (best)
                tasks.requestActivate(best);
            // the entry comes from the notification, which any app can
            // send: only a plain desktop file name goes into the command
            else if (!root.openingInvoked && /^[A-Za-z0-9._-]+$/.test(root.openingEntry))
                Exec.run("kstart --application " + root.openingEntry);
        }
    }

    // the control center closes on its own once the pointer has been off
    // the panel's notch, the timer's capsule and the popup for
    // Theme.hoverCloseDelay
    Timer {
        interval: Theme.hoverCloseDelay
        running: root.expanded && !(root.compactRepresentationItem?.notchHovered ?? false) && !(root.compactRepresentationItem?.timerHovered ?? false) && !(root.fullRepresentationItem?.engaged ?? false)
        onTriggered: root.expanded = false
    }

    // no tooltip: hovering the island used to show the time and weather after
    // a moment. both empty, explicitly: left unset, Plasma falls back to the
    // applet's name and still shows one
    toolTipMainText: ""
    toolTipSubText: ""

    // the widget's keyboard shortcut (Configure → Keyboard Shortcuts; Meta+Space
    // is the suggested one) flips "Keep the notch over games" instead of
    // opening the control center: in a game it only shows or hides the
    // floating notch and never takes the game's focus. the control center
    // opens by moving the pointer onto a notch.
    // Plasma can't be told not to expand on activation: its own handler
    // runs setExpanded(!(expanded && activationTogglesExpanded)), so with
    // this false it always expands ("never collapse" rather than "don't
    // open"; first read the other way, and live the shortcut flashed the
    // control center and, over a game, the whole panel). so an activation
    // collapses straight back, within the same signal, whichever of
    // Plasma's handler and this one runs first (activating lets
    // onExpandedChanged undo an expand that comes after this handler)
    activationTogglesExpanded: false
    property bool activating: false
    Plasmoid.onActivated: {
        Plasmoid.configuration.notchOverGames = !Plasmoid.configuration.notchOverGames;
        root.activating = true;
        root.expanded = false;
        Qt.callLater(() => root.activating = false);
    }

    // an Item, not a MouseArea: only the notch opens the popup, on hover
    // (CompactPill), not the desktop dots or the empty space beside it
    compactRepresentation: Item {
        id: compact

        readonly property bool horizontal: Plasmoid.formFactor !== PlasmaCore.Types.Vertical

        // reserve exactly what is drawn. a hardcoded width here made the pill
        // spill past its slot into the neighbouring widgets
        readonly property real targetWidth: compactPill.implicitWidth

        Layout.minimumWidth: horizontal ? targetWidth : -1
        Layout.preferredWidth: horizontal ? targetWidth : -1
        Layout.maximumWidth: horizontal ? targetWidth : Infinity
        Layout.fillHeight: horizontal
        Layout.minimumHeight: horizontal ? -1 : Theme.collapsedHeight
        Layout.preferredHeight: horizontal ? -1 : Theme.collapsedHeight

        implicitWidth: targetWidth
        implicitHeight: Theme.collapsedHeight

        // read by the close timer above
        readonly property bool notchHovered: compactPill.notchHovered
        readonly property bool timerHovered: compactPill.timerHovered

        // the island's screen, for refreshGame() (and, later, the floating
        // notch's window): its rect in the virtual desktop's logical
        // coordinates, the same space as TaskManager's ScreenGeometry
        readonly property rect screenRect: Qt.rect(compact.Screen.virtualX, compact.Screen.virtualY, compact.Screen.width, compact.Screen.height)
        onScreenRectChanged: root.refreshGame()
        // the floating notch's window goes on this screen, as tall as this
        // notch (the panel's thickness: it reaches the panel's edges). taken
        // from QML's screen list by name: a QML Window's screen takes those
        // entries (QQuickScreenInfo), and Qt's setter turns anything else,
        // like the panel window's own QScreen, into no screen, which means
        // the primary one
        readonly property var islandScreen: {
            const name = compact.Screen.name;
            const screens = Qt.application.screens;
            for (let i = 0; i < screens.length; i++) {
                if (screens[i].name === name)
                    return screens[i];
            }
            return null;
        }
        readonly property real notchHeight: compactPill.capsuleHeight

        // Plasma's panel wrapper (CompactApplet.qml) marks an open applet
        // with its expandedFeedback item: the theme's "active tab" frame,
        // which Ant-Dark draws as a 3 px pale line along the panel's bottom
        // edge, showing beside the black notch under the dots and the
        // clock. there's no setting for it, so it's found up the parent
        // chain and hidden. assigning visible drops Plasma's
        // "visible: opacity > 0" binding, so it stays hidden. nothing else
        // in Plasma reads expandedFeedback; if a Plasma update renames it,
        // this finds nothing and the line simply comes back
        function hideExpandedFeedback() {
            for (let p = compact.parent; p; p = p.parent) {
                if (p.expandedFeedback !== undefined) {
                    if (p.expandedFeedback)
                        p.expandedFeedback.visible = false;
                    return;
                }
            }
        }
        // Plasma reparents the compact representation after creating it
        onParentChanged: hideExpandedFeedback()
        Component.onCompleted: hideExpandedFeedback()

        // the whole island: desktop dots · notch · (room for the clock). it
        // takes the slot's height and the notch reaches past it to the
        // panel's edges on its own
        CompactPill {
            id: compactPill
            anchors.centerIn: parent
            width: implicitWidth
            height: compact.height
            horizontal: compact.horizontal
            bottomEdge: Plasmoid.location === PlasmaCore.Types.BottomEdge
            onOpenRequested: root.openFromNotch()
            onTimerRequested: root.openTimer()
            asleep: gameNotch.visible
        }
    }

    fullRepresentation: ExpandedPanel {
        id: full

        // the popup took the keyboard when it showed: hand it back
        onWindowActiveChanged: if (windowActive && root.keyboardOwner)
            root.giveKeyboardBack()

        onLyricsToggled: Plasmoid.configuration.showLyrics = !Plasmoid.configuration.showLyrics
        onGameNotchToggled: Plasmoid.configuration.notchOverGames = !Plasmoid.configuration.notchOverGames
        onCloseRequested: root.expanded = false
        onAppRequested: (entry, name, invoked) => root.openApp(entry, name, invoked)

        // smaller than Theme.expandedWidth by the part of Plasma's frame the
        // island covers (ExpandedPanel.reach)
        Layout.minimumWidth: implicitWidth
        Layout.preferredWidth: implicitWidth
        Layout.maximumWidth: implicitWidth

        // min = preferred = max = implicitHeight, set by hand in an order that
        // keeps min <= max at every step. Plasma reacts to each of the three on
        // its own (setMinimumHeight, resize, setMaximumHeight on the popup
        // window); as three bindings, growing went through min 710 / max 524
        // for an instant
        function applyHeight() {
            const h = full.implicitHeight;
            if (h > full.Layout.maximumHeight) {
                full.Layout.maximumHeight = h;
                full.Layout.preferredHeight = h;
                full.Layout.minimumHeight = h;
            } else {
                full.Layout.minimumHeight = h;
                full.Layout.preferredHeight = h;
                full.Layout.maximumHeight = h;
            }
        }
        onImplicitHeightChanged: applyHeight()
        Component.onCompleted: applyHeight()
    }
}
