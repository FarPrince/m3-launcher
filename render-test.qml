// Headless check: renders the launcher to a PNG without opening a window.
// Run through test/render.sh; never run this file directly on a live display.
import QtQuick
import Quickshell
import org.kde.milou as Milou
import "core"

ShellRoot {
    FloatingWindow {
        implicitWidth: 840
        implicitHeight: 640
        color: "#101014"

        Item {
            id: scene
            anchors.fill: parent
            // Stand-in wallpaper, to judge the tinted (blur) card.
            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "#f2a65a" }
                    GradientStop { position: 0.5; color: "#b5446e" }
                    GradientStop { position: 1; color: "#2e4a8f" }
                }
            }
            Launcher {
                y: 40
                width: Math.min(Config.launcher.width, 800)
                x: (840 - width) / 2
                height: wantedHeight
                // M3_RENDER_RUNNER limits the search to one runner (e.g. "krunner_services"),
                // so screenshots do not show personal files.
                model: Milou.ResultsModel { limit: 30; singleRunner: Quickshell.env("M3_RENDER_RUNNER") || "" }
                Component.onCompleted: {
                    query = Quickshell.env("M3_RENDER_QUERY");
                    // M3_RENDER_SETTINGS=1 shows the settings page.
                    settingsOpen = Quickshell.env("M3_RENDER_SETTINGS") === "1";
                }
            }
        }

        Timer {
            interval: parseInt(Quickshell.env("M3_RENDER_DELAY") || "5000")
            running: true
            onTriggered: scene.grabToImage(result => {
                console.warn("RENDER saved:", result.saveToFile(Quickshell.env("M3_RENDER_OUT")));
                Qt.quit();
            })
        }
    }
}
