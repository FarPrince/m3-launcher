// M3 launcher for Plasma: KRunner's results (org.kde.milou) in a Material 3
// Expressive card, run by Quickshell in its own process.
//   scripts/run.sh                                    start it (stays in the background)
//   qs -p ~/Downloads/m3-launcher ipc call launcher toggle    open or close it
import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import org.kde.milou as Milou
import "core"

ShellRoot {
    id: shell

    // The screen named by Config.launcher.screen (an output name such as
    // "DP-1"), else the first one. KWin does not tell clients which screen
    // has focus, so the launcher cannot follow it.
    readonly property var screen: Array.prototype.find.call(Quickshell.screens, s => s.name === Config.launcher.screen)
        || (Quickshell.screens.length ? Quickshell.screens[0] : null)

    // The runner model starts on first use and then stays, cleared between
    // uses: destroying it while runners are busy can crash.
    property bool open: false
    property bool used: false
    onOpenChanged: {
        if (open) used = true;
        else if (runners.item) runners.item.queryString = "";
    }
    LazyLoader {
        id: runners
        active: shell.used
        Milou.ResultsModel { limit: 30 }
    }

    LazyLoader {
        active: shell.open && shell.screen !== null && !!runners.item

        PanelWindow {
            id: window
            screen: shell.screen
            // Top only: centred across, a little below the top edge.
            anchors.top: true
            margins.top: Math.round(shell.screen.height * 0.14)
            implicitWidth: Math.min(680, shell.screen.width - 32)
            // Sized to the card, so nothing around it is blurred or covered.
            implicitHeight: Math.ceil(launcher.wantedHeight)
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            // Not "desktop": KWin never gives a desktop-type window the keyboard.
            WlrLayershell.namespace: "m3-launcher"
            // On demand, so clicking another window takes the keyboard away;
            // the launcher then closes itself (Launcher.qml).
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

            Launcher {
                id: launcher
                anchors.fill: parent
                model: runners.item
                onCloseRequested: shell.open = false
            }
            // KWin's blur behind the card's rounded shape, while the blur
            // background is chosen. A Loader so the launcher still starts
            // (solid) when the native module is not built.
            Loader {
                source: "BlurBinding.qml"
                onLoaded: {
                    item.window = Qt.binding(() => launcher.Window.window);
                    item.rects = Qt.binding(() => [{ x: 0, y: 0, width: window.width, height: window.height, radius: launcher.radius }]);
                    item.active = Qt.binding(() => launcher.blurred);
                }
            }
        }
    }

    IpcHandler {
        target: "launcher"
        function toggle(): void { shell.open = !shell.open; }
        function open(): void { shell.open = true; }
        function close(): void { shell.open = false; }
    }
}
