//@ pragma Env QT_QUICK_CONTROLS_STYLE=
// Quickshell forces the Fusion controls style on its own process, and every
// app the launcher starts inherits it, so Kirigami apps (KDE Connect, Merkuro)
// came up with square Fusion buttons. An empty value lets each app pick the
// desktop style again; the launcher itself uses no Qt Quick Controls.
// M3 launcher for Plasma: KRunner's results (org.kde.milou) in a Material 3
// Expressive card, run by Quickshell in its own process.
//   scripts/run.sh                                    start it (stays in the background)
//   qs -p ~/Downloads/m3-launcher ipc call launcher toggle    open or close it
// The global shortcut reaches it over D-Bus (activation.py) instead.
import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import org.kde.milou as Milou
import "core"

ShellRoot {
    id: shell

    // Keeps Qt from quitting the launcher when a KDE job ends
    // (native/keeprunning.h). Only then load the runners, for a quick first
    // open: loading them ends jobs too.
    Loader {
        source: "StayRunning.qml"
        onLoaded: shell.runnersWanted = true
    }

    // The screen named by Config.launcher.screen (an output name such as
    // "DP-1"), else the first one. KWin does not tell clients which screen
    // has focus, so the launcher cannot follow it.
    readonly property var screen: Array.prototype.find.call(Quickshell.screens, s => s.name === Config.launcher.screen)
        || (Quickshell.screens.length ? Quickshell.screens[0] : null)

    // The runner model loads at startup, or on first open without the native
    // module, and then stays, cleared between uses: destroying it while
    // runners are busy can crash.
    property bool open: false
    property bool runnersWanted: false
    // The last query, for Config.launcher.keepSearch (the card is rebuilt on
    // every open, so it is kept here).
    property string lastQuery: ""
    onOpenChanged: {
        if (open) runnersWanted = true;
        else if (runners.item) runners.item.queryString = "";
    }
    LazyLoader {
        id: runners
        active: shell.runnersWanted
        Milou.ResultsModel { limit: Config.launcher.limit }
    }

    // KRunner keeps a search history per activity. File the launcher's under
    // the current one too, so the two share it. Asked once, then followed
    // by watching for changes, instead of a D-Bus call on every open.
    property string activityId: ""
    readonly property var runnerManager: runners.item ? runners.item.runnerManager : null
    function applyActivity() {
        if (runnerManager && activityId) runnerManager.setHistoryEnvironmentIdentifier(activityId);
    }
    onActivityIdChanged: applyActivity()
    onRunnerManagerChanged: applyActivity()
    Process {
        id: activity
        command: ["gdbus", "call", "--session", "--timeout", "2", "--dest", "org.kde.ActivityManager",
                  "--object-path", "/ActivityManager/Activities", "--method", "org.kde.ActivityManager.Activities.CurrentActivity"]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = /'([^']+)'/.exec(text);
                if (m) shell.activityId = m[1];
            }
        }
    }
    // gdbus monitor waits for the activity manager and follows it across
    // restarts; each time it gets a (new) owner, ask again, since a change
    // may have been missed meanwhile.
    Process {
        id: activityWatch
        running: shell.runnersWanted
        command: ["gdbus", "monitor", "--session", "--dest", "org.kde.ActivityManager",
                  "--object-path", "/ActivityManager/Activities"]
        stdout: SplitParser {
            onRead: line => {
                const m = /CurrentActivityChanged \('([^']+)'/.exec(line);
                if (m) shell.activityId = m[1];
                else if (/ is owned by /.test(line)) activity.running = true;
            }
        }
        // Only if gdbus itself dies: start it again shortly.
        onExited: activityRetry.restart()
    }
    Timer { id: activityRetry; interval: 10000; onTriggered: activityWatch.running = true }

    LazyLoader {
        active: shell.open && shell.screen !== null && !!runners.item

        PanelWindow {
            id: window
            screen: shell.screen
            // Top only: centred across, a little below the top edge.
            anchors.top: true
            margins.top: Math.round(shell.screen.height * Config.launcher.top)
            implicitWidth: Math.min(Config.launcher.width, shell.screen.width - 32)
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
                // Never taller than the screen below the card's top edge.
                maxListHeight: Math.max(120, shell.screen.height * (1 - Config.launcher.top) - 120)
                onCloseRequested: shell.open = false
                // Kept as it changes: the card may already be gone by the
                // time anything here hears that it closed.
                onKeptQueryChanged: shell.lastQuery = keptQuery
                Component.onCompleted: if (Config.launcher.keepSearch) restore(shell.lastQuery)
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

    // The shortcut's way in. The desktop entry is DBusActivatable, so KDE's
    // shortcut service calls this name over D-Bus instead of starting
    // "m3-launcher toggle" (a systemd scope, bash, then a whole "qs ipc call"
    // process): about 5 ms instead of 40 or more, so letters typed right
    // after the shortcut reach the card instead of the window behind it.
    // activation.py owns the name and prints each request as a line.
    readonly property string busName: "io.github.farprince.m3launcher"
    Process {
        id: activation
        running: true
        command: ["/usr/bin/python3", "-I", Quickshell.shellPath("activation.py"), shell.busName]
        // Never written to: the helper exits when this pipe closes with qs.
        stdinEnabled: true
        stdout: SplitParser {
            onRead: line => {
                if (line === "toggle") shell.open = !shell.open;
                else if (line === "open" || line === "close") shell.open = line === "open";
            }
        }
        // It only exits if it crashes or loses the bus (while another
        // instance holds the name it waits in the bus's queue): try again
        // later. The IPC handler below still works meanwhile.
        onExited: activationRetry.restart()
    }
    Timer { id: activationRetry; interval: 10000; onTriggered: activation.running = true }

    IpcHandler {
        target: "launcher"
        function toggle(): void { shell.open = !shell.open; }
        function open(): void { shell.open = true; }
        function close(): void { shell.open = false; }
    }
}
