import QtQuick
import org.kde.plasma.private.bluetooth as PlasmaBt

// KDE's Bluetooth pairing wizard, opened the way KDE's own Bluetooth
// applet opens it ("Pair Device…"): LaunchApp starts it through KIO, so the
// wizard's window gets the focus. ConnPanel loads this by file name and only
// on the click, so without bluedevil's module the panel still loads, and
// runs bluedevil-wizard itself instead
Item {
    function open(): void {
        PlasmaBt.LaunchApp.launchWizard();
    }
}
