import QtQuick
import org.kde.plasma.networkmanagement as PlasmaNM
import "."

// The Wi-Fi panel's networks, live from NetworkManager through plasma-nm's
// NetworkModel, the model KDE's own network applet lists. NetworkManager
// already holds the networks from its own background scans, so the list is
// there the moment the panel opens and changes when NetworkManager's does:
// nothing is polled and nothing here scans. ConnPanel loads this only in
// Wi-Fi mode, so the model exists only while that panel is open, as in
// KDE's applet.
Item {
    id: root

    // one entry per network in range, strongest first: {name, signal,
    // secure, saved, uuid, connected, busy, connPath, devPath, apPath}.
    // saved = it has a profile (uuid), matched by the profile's real SSID
    property var networks: []

    // a saved network being connected through the Handler (by name), and
    // the last one that didn't connect. a new network joins through
    // Net.joinNet, which keeps its own Net.connecting / Net.failed
    property string pending: ""
    property string failed: ""
    // its row has been seen activating, so going back to deactivated means
    // it failed rather than not having started yet
    property bool pendingSeen: false

    // how long a network that drops out of the model stays listed. on a
    // scan NetworkManager (wpa_supplicant here) drops every network it
    // isn't connected to and adds them back about 2 s later: listed as is,
    // the panel would blink empty on every scan, its own background ones too
    readonly property int graceMs: 10000

    // name → {net, at}: each network as last seen in the model, and when
    property var seen: ({})
    property string lastJson: ""

    // a scan asked for with scan() (the panel's refresh button): from the
    // click until the networks it found come in, at most scanCap. the
    // Handler's own `scanning` is true only while the request is sent, not
    // while the radio scans
    property bool refreshing: false
    property double refreshedAt: 0

    // Wi-Fi's radio, live: the panel's switch. Net.wifiEnabled, which the
    // control center's toggle shows, is only read every 8 s
    readonly property bool radioOn: radio.wirelessEnabled
    // turned on, NetworkManager scans by itself: searching until its
    // networks come in. not on creation, where it changes too (false to
    // its real value, before Component.onCompleted)
    property bool ready: false
    onRadioOnChanged: {
        if (root.ready && root.radioOn)
            root.awaitScan();
    }

    PlasmaNM.NetworkModel {
        id: nm
        onRowsInserted: {
            root.changed();
            // the scan's networks arrive as one burst of rows; rows that
            // come in right after the click are from before it
            if (root.refreshing && Date.now() - root.refreshedAt > 500)
                scanSettle.restart();
        }
        onRowsRemoved: root.changed()
        onDataChanged: root.changed()
        onModelReset: root.changed()
        onLayoutChanged: root.changed()
    }

    PlasmaNM.EnabledConnections {
        id: radio
    }

    PlasmaNM.Handler {
        id: handler
        // the activation call itself failed (the request, not the network)
        onConnectionActivationFailed: (path, message) => {
            if (root.pending !== "")
                root.settle(false);
        }
    }

    // a burst of changes (a scan adds or drops dozens of rows at once)
    // makes one rebuild
    Timer {
        id: coalesce
        interval: 150
        onTriggered: root.rebuild()
    }

    // drops a held network once its grace runs out (interval set by rebuild)
    Timer {
        id: expire
        onTriggered: root.rebuild()
    }

    // NetworkManager never got to activating it
    Timer {
        id: giveUp
        interval: 30000
        onTriggered: root.settle(false)
    }

    // the scan's burst of new rows is over
    Timer {
        id: scanSettle
        interval: 600
        onTriggered: root.refreshing = false
    }

    // a scan takes 2 to 4 s. one that finds nothing new adds no rows, so
    // nothing else would end it. the Handler holds back a request made
    // within 10 s of the last scan and sends it later: then the list is
    // fresh already, and the late scan's networks come in quietly
    Timer {
        id: scanCap
        interval: 8000
        onTriggered: root.refreshing = false
    }

    function changed(): void {
        if (!coalesce.running)
            coalesce.start();
    }

    function rebuild(): void {
        const R = PlasmaNM.NetworkModel;
        const E = PlasmaNM.Enums;
        const now = Date.now();

        const fresh = {};
        for (let i = 0; i < nm.rowCount(); i++) {
            const ix = nm.index(i, 0);
            // skip wired, VPN and the rest, and the rows KDE's applet hides too
            if (nm.data(ix, R.TypeRole) !== E.Wireless || nm.data(ix, R.SlaveRole) || nm.data(ix, R.DuplicateRole))
                continue;
            const name = nm.data(ix, R.SsidRole) ?? "";
            const ap = nm.data(ix, R.SpecificPathRole) ?? "";
            // a saved network out of range has no access point, a hidden one no name
            if (!name || !ap)
                continue;
            const state = nm.data(ix, R.ConnectionStateRole);
            const uuid = nm.data(ix, R.UuidRole) ?? "";
            const net = {
                name: name,
                signal: nm.data(ix, R.SignalRole) || 0,
                // UnknownSecurity is -1, NoneSecurity 0
                secure: nm.data(ix, R.SecurityTypeRole) > E.NoneSecurity,
                saved: uuid !== "",
                uuid: uuid,
                connected: state === E.Activated,
                busy: state === E.Activating,
                connPath: nm.data(ix, R.ConnectionPathRole) ?? "",
                devPath: nm.data(ix, R.DevicePathRole) ?? "",
                apPath: ap
            };
            // an SSID with two saved profiles is two rows: keep the one in use
            if (fresh[name] && !net.connected && !net.busy)
                continue;
            fresh[name] = net;
        }

        const next = {};
        const list = [];
        let soonest = 0;
        for (const name in fresh) {
            next[name] = {
                net: fresh[name],
                at: now
            };
            list.push(fresh[name]);
        }
        // hold a network that just dropped out, as it was but not in use
        for (const name in root.seen) {
            const s = root.seen[name];
            const left = s.at + root.graceMs - now;
            if (next[name] || left <= 0)
                continue;
            next[name] = s;
            list.push(Object.assign({}, s.net, {
                connected: false,
                busy: false
            }));
            soonest = soonest === 0 ? left : Math.min(soonest, left);
        }
        root.seen = next;
        if (soonest > 0) {
            expire.interval = soonest + 50;
            expire.restart();
        }

        list.sort((a, b) => b.signal - a.signal);

        if (root.pending !== "") {
            const p = fresh[root.pending];
            if (p && p.connected)
                root.settle(true);
            else if (p && p.busy)
                root.pendingSeen = true;
            else if (root.pendingSeen)
                root.settle(false);
        }

        // a new array rebuilds every card, so only when something shows changed
        const json = JSON.stringify(list);
        if (json !== root.lastJson) {
            root.lastJson = json;
            root.networks = list;
        }
    }

    function settle(ok: bool): void {
        giveUp.stop();
        if (!ok)
            root.failed = root.pending;
        root.pending = "";
        root.pendingSeen = false;
    }

    // a saved network, as KDE's applet connects it
    function connect(net): void {
        if (!net || !net.saved)
            return;
        root.failed = "";
        Net.failed = "";
        root.pending = net.name;
        root.pendingSeen = false;
        giveUp.restart();
        handler.activateConnection(net.connPath, net.devPath, net.apPath);
    }

    function disconnect(net): void {
        if (net && net.connPath)
            handler.deactivateConnection(net.connPath, net.devPath);
    }

    // the island's only scan, and only on a click: NetworkManager's own
    // scans keep the list otherwise
    function scan(): void {
        root.awaitScan();
        handler.requestScan();
    }

    function awaitScan(): void {
        root.refreshing = true;
        root.refreshedAt = Date.now();
        scanSettle.stop();
        scanCap.restart();
    }

    Component.onCompleted: {
        root.rebuild();
        root.ready = true;
    }
}
