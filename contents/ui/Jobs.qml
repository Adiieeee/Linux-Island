pragma Singleton

import QtQuick
import org.kde.notificationmanager as NM

// file copies, moves and downloads in progress: Plasma's job tracker (what
// Dolphin's copies and the browser's downloads report to, the same one
// behind the system tray's progress ring), read through a notification
// model that holds jobs only. Plasma merges every running job into one
// percentage; the notch draws it as a line (JobLine). pushed, nothing polls
QtObject {
    id: root

    // typed, not var (hard rule 1)
    readonly property NM.Notifications model: NM.Notifications {
        showNotifications: false
        showJobs: true
    }

    readonly property bool running: root.model.activeJobsCount > 0
    // every running job together, 0..1
    readonly property real fraction: Math.max(0, Math.min(1, root.model.jobsPercentage / 100))
}
