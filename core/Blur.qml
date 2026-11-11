pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Plasma's wallpaper image on the primary screen, from scripts/wallpaper.py,
// for the "wallpaper" accent. Follows wallpaper changes.
Singleton {
    id: root

    property string source: ""

    function read() { probe.running = true; }
    Component.onCompleted: read()

    Process {
        id: probe
        command: ["python3", Qt.resolvedUrl("../scripts/wallpaper.py").toString().replace("file://", "")]
        stdout: StdioCollector {
            onStreamFinished: {
                try { const w = JSON.parse(text); root.source = w.image ? "file://" + w.image : ""; }
                catch (e) { root.source = ""; }
            }
        }
    }
    FileView {
        path: Quickshell.env("HOME") + "/.config/plasma-org.kde.plasma.desktop-appletsrc"
        watchChanges: true
        printErrors: false
        onFileChanged: root.read()
    }
}
