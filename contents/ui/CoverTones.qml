import QtQuick
import org.kde.kirigami as Kirigami

// a cover's three colours, for the media card's blobs (Media.cardTones)
// and the notch's tint: the palette's real colours by area (highlight and
// average are computed and can invent a colour that isn't on the cover).
// ImageColors needs the loaded Image, not the URL (given a remote URL it
// returns grey), and it grabs that Image, which only works while the
// Image's window is on screen: in the hidden control center it gave up
// and kept Kirigami's fallback grey, so a new song's card stayed grey
// until the popup had been opened. so both live in the panel's window,
// which is always up
Item {
    id: root

    // the cover's address; "" loads nothing and works nothing out
    property string url: ""
    readonly property bool ready: img.status === Image.Ready

    readonly property var tones: {
        const p = paleta.palette;
        if (!p || p.length === 0)
            return [paleta.dominant, paleta.dominant, paleta.dominant];
        return [p[0].color, p[Math.min(1, p.length - 1)].color, p[Math.min(2, p.length - 1)].color];
    }

    Image {
        id: img
        source: root.url
        asynchronous: true
        sourceSize.width: 92
        sourceSize.height: 92
        visible: false
        // a cover already in Qt's image cache loads at once and status
        // stays Ready, so paleta's source binding never changes and it kept
        // the previous cover's colours (YouTube → Spotify → YouTube stayed
        // blue). recompute after every new picture; callLater runs once the
        // new source has loaded. an uncached cover goes through Loading, so
        // the binding changes and recomputes on its own
        onSourceChanged: Qt.callLater(root.refresh)
    }

    Kirigami.ImageColors {
        id: paleta
        source: img.status === Image.Ready ? img : null
    }

    function refresh() {
        if (img.status === Image.Ready)
            paleta.update();
    }
}
