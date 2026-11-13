pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Launcher settings, stored as JSON in ~/.config/m3-launcher/config.json.
// The colours follow the M3 widgets when they are installed: their `theme`
// section (~/.config/m3-widgets/config.json) is read first, then this file,
// so a `theme` here overrides it. Missing keys fall back to `defaults`.
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    // Where KDE and the widgets keep their settings ($XDG_CONFIG_HOME).
    readonly property string configDir: Quickshell.env("XDG_CONFIG_HOME") || (home + "/.config")
    readonly property string path: Quickshell.env("M3_LAUNCHER_CONFIG") || (configDir + "/m3-launcher/config.json")
    readonly property string widgetsPath: configDir + "/m3-widgets/config.json"

    readonly property var defaults: ({
        // The accent is always Plasma's. mode: auto (Plasma's) | dark | light.
        // tintOpacity: how see-through the card is over the blur.
        theme: { mode: "auto", tintOpacity: 0.55 },
        // background: "blur" (KWin blurs what is behind the card) | "solid".
        // radius: the card's corner radius in px (the search pill keeps its own).
        // screen: output name to open on, e.g. "DP-1"; "" is the first screen.
        // width: the card's width in px; top: its distance from the top of
        // the screen, as a fraction of the screen's height.
        // listHeight: how tall the results grow before they scroll, in px;
        // limit: how many results the runners may return.
        // keepSearch: reopen with the last query, selected.
        // closeOnClickAway: close when another window takes the keyboard.
        // actionButtons: show the selected result's actions as buttons.
        launcher: {
            background: "blur", radius: 36, screen: "", width: 680, top: 0.14,
            listHeight: 470, limit: 30, keepSearch: false, closeOnClickAway: true, actionButtons: true
        }
    })

    property var own: ({})
    property var shared: ({})
    readonly property var data: merge(merge(defaults, { theme: shared.theme }), own)
    readonly property var theme: data.theme
    readonly property var launcher: data.launcher

    function merge(base, over) {
        if (Array.isArray(base) || typeof base !== "object" || base === null)
            return over === undefined ? base : over;
        const out = {};
        for (const k in base)
            out[k] = merge(base[k], over ? over[k] : undefined);
        return out;
    }
    function parse(text, name) {
        try { return text ? JSON.parse(text) : {}; }
        catch (e) { console.warn("m3-launcher:", name, "is not valid JSON, ignoring it:", e); return {}; }
    }

    // Change one section of this file, e.g. set("launcher", { background: "solid" }), and save.
    function set(section, values) {
        const next = JSON.parse(JSON.stringify(own));
        next[section] = Object.assign({}, next[section], values);
        own = next;
        saveTimer.restart();
    }

    // Back to the defaults: empties this file. The widgets' theme, if any,
    // applies again.
    function reset() {
        own = {};
        saveTimer.restart();
    }

    FileView {
        id: file
        path: root.path
        blockLoading: true
        watchChanges: true
        printErrors: false
        onLoaded: root.own = root.parse(text(), "config.json")
        onLoadFailed: root.own = {}
        onFileChanged: reload()
    }
    FileView {
        path: root.widgetsPath
        blockLoading: true
        watchChanges: true
        printErrors: false
        onLoaded: root.shared = root.parse(text(), "the widgets' config.json")
        onLoadFailed: root.shared = {}
        onFileChanged: reload()
    }
    Timer {
        id: saveTimer
        interval: 400
        onTriggered: file.setText(JSON.stringify(root.own, null, 2) + "\n")
    }
}
