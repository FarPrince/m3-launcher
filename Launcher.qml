import QtQuick
import Quickshell
import Quickshell.Io
import org.kde.milou as Milou
import "core"

// M3 Expressive front end for KRunner: the same Milou ResultsModel that
// KRunner uses, so every runner (apps, files, settings, calculator, units,
// web shortcuts, …) carries over. Opened by the global shortcut over D-Bus or
// with `qs … ipc call launcher toggle` (shell.qml); KRunner itself stays
// installed as a fallback.
//
// Keys: type to search; Up/Down or Tab/Shift+Tab move (held, they repeat);
// Return runs;
// Shift+Return runs the result's first action; Ctrl+1..9 its actions 1 to 9;
// Escape clears the query, then closes. The ⋮ button in the empty field
// opens the settings (SettingsPage.qml) in place of the results.
Item {
    id: root

    required property Milou.ResultsModel model
    property alias query: search.text
    // Background (Config.launcher.background): "blur" has KWin blur what is
    // behind the window (shell.qml sends the region) under a tint; "solid" is
    // the Material surface.
    readonly property bool blurred: Config.launcher.background === "blur"
    // The settings page shows in place of the results. Typing closes it.
    property bool settingsOpen: false
    readonly property real radius: card.radius
    // The results list's height cap: the setting, unless the screen is shorter.
    property real maxListHeight: 100000
    readonly property real listHeight: Math.min(Config.launcher.listHeight, maxListHeight)
    signal closeRequested()

    // The search to keep for next time (Config.launcher.keepSearch): what is
    // in the field, or else what Escape last cleared, since the usual way to
    // close is Escape twice and the first one empties the field.
    property string clearedQuery: ""
    readonly property string keptQuery: search.text || clearedQuery

    // Reopen with the last query, selected, so typing replaces it.
    function restore(text) {
        if (!text) return;
        completing = true;
        search.text = text;
        search.selectAll();
        completing = false;
    }

    // KRunner's history setting (krunnerrc [General] historyBehavior), so the
    // launcher and KRunner behave alike: "Disabled" keeps no history,
    // "CompletionSuggestion" shows a past search greyed after what you typed
    // (Right or End takes it), and "ImmediateCompletion" types it in, with the
    // added part selected. The history itself is KRunner's: shell.qml files
    // it under the current activity, as KRunner does.
    property string historyBehavior: "ImmediateCompletion"
    readonly property var runnerManager: model ? model.runnerManager : null
    function applyHistory() {
        if (runnerManager) runnerManager.historyEnabled = historyBehavior !== "Disabled";
    }
    onHistoryBehaviorChanged: applyHistory()
    onRunnerManagerChanged: applyHistory()
    WatchedFile {
        path: Config.configDir + "/krunnerrc"
        onLoaded: root.historyBehavior = Theme.kconfigValue(text(), "General", "historyBehavior") || "ImmediateCompletion"
    }
    // The greyed rest of a suggested past search ("CompletionSuggestion").
    property string completion: ""
    property bool completing: false     // the text is being set by completion, not typed
    property int typedLength: 0
    function complete() {
        const typed = search.text;
        if (historyBehavior === "Disabled" || !runnerManager || typed === "" || search.cursorPosition !== typed.length) return;
        const past = String(runnerManager.getHistorySuggestion(typed) || "");
        if (past.length <= typed.length || !past.toLowerCase().startsWith(typed.toLowerCase())) return;
        if (historyBehavior === "ImmediateCompletion") {
            completing = true;
            search.text = typed + past.slice(typed.length);
            search.select(search.text.length, typed.length);
            completing = false;
            // Count only what was typed: the next key replaces the selected
            // rest, which shortens the text but is still typing on.
            typedLength = typed.length;
        } else {
            completion = past.slice(typed.length);
        }
    }
    function acceptCompletion() {
        completing = true;
        search.text += completion;
        search.cursorPosition = search.text.length;
        completion = "";
        completing = false;
    }

    // Height the window should have: search field plus the results shown.
    readonly property real wantedHeight: 72 + (settings.item ? settings.height + 8
        : results.visible ? Math.min(results.contentHeight, listHeight) + 12 : hint.visible ? hint.height + 8 : 0) + 8

    // Close once the keyboard goes elsewhere (another window clicked).
    property bool wasActive: false
    readonly property bool windowActive: Window.active
    onWindowActiveChanged: {
        if (windowActive) wasActive = true;
        else {
            held.stop();
            if (wasActive && Config.launcher.closeOnClickAway) closeRequested();
        }
    }

    // Move the selection by delta rows, staying on a result. Never -1: a
    // ListView keeps an index cleared by hand even after results arrive.
    function move(delta) {
        if (settings.item) settings.item.scrollBy(delta * 40);
        else if (results.count > 0)
            results.currentIndex = Math.max(0, Math.min(results.count - 1, results.currentIndex + delta));
    }
    // Holding a move key moves one row, then repeats after Plasma's repeat
    // delay, at its rate. The launcher repeats them itself, so this works
    // even with key repeat turned off in Plasma (kcminputrc KeyRepeat=nothing).
    property int repeatDelay: 600     // Plasma's defaults, until kcminputrc says otherwise
    property int repeatRate: 25       // per second
    WatchedFile {
        path: Config.configDir + "/kcminputrc"
        onLoaded: {
            const delay = parseInt(Theme.kconfigValue(text(), "Keyboard", "RepeatDelay"));
            const rate = parseFloat(Theme.kconfigValue(text(), "Keyboard", "RepeatRate"));
            root.repeatDelay = delay > 0 ? delay : 600;
            root.repeatRate = rate > 0 ? rate : 25;
        }
    }
    Timer {
        id: held
        property int key: 0
        property int step: 0
        repeat: true
        onTriggered: {
            root.move(step);
            interval = Math.max(10, Math.round(1000 / root.repeatRate));
        }
    }
    // Shift+Tab arrives as Backtab, but if Shift is let go first, Tab's release
    // arrives as plain Tab. Count them as one key, so that release still stops.
    function baseKey(key) { return key === Qt.Key_Backtab ? Qt.Key_Tab : key; }
    // A fresh press of a move key: one step now, the rest while it is held.
    function press(event, delta) {
        if (event.isAutoRepeat) return;   // the system's own repeat; ours is steadier
        move(delta);
        held.key = baseKey(event.key);
        held.step = delta;
        held.interval = repeatDelay;
        held.restart();
    }

    function runCurrent(action) {
        const i = results.currentIndex;
        if (i < 0 || i >= results.count) return;
        const idx = model.index(i, 0);
        const close = action === undefined ? model.run(idx) : model.runAction(idx, action);
        if (close) root.closeRequested();
    }

    // Results are told apart by their match id, which starts with the runner's
    // own prefix. Category names are translated, so they only work in English.
    readonly property var fallbackIcons: [
        ["exec:", "apps"], ["applications:", "apps"], ["file:", "description"], ["calculator", "calculate"],
        ["unitconverter", "straighten"], ["krunner_systemsettings", "settings"], ["krunner_keys", "keyboard"],
        ["krunner_webshortcuts", "travel_explore"], ["krunner_bookmarks", "bookmark"], ["krunner_dictionary", "menu_book"],
        ["krunner_appstream", "shopping_bag"], ["krunner_kwin", "web_asset"], ["krunner_recentdocuments", "history"],
        ["krunner_placesrunner", "place"], ["org.kde.datetime", "schedule"], ["krunner_shell", "terminal"]
    ]
    // A Material icon for a result whose own icon is missing.
    function fallbackIcon(matchId) {
        const id = String(matchId || "");
        const hit = fallbackIcons.find(p => id.startsWith(p[0]));
        return hit ? hit[1] : "search";
    }
    // Calculator and unit answers are the result itself: shown large.
    function isAnswer(matchId) {
        const id = String(matchId || "");
        return id.startsWith("calculator") || id.startsWith("unitconverter");
    }

    // Hover selects a row only when the pointer really moved: rows that scroll
    // under a resting pointer (keyboard navigation) must not take the selection.
    property point pointer: Qt.point(-1, -1)
    function pointerMoved(item, x, y) {
        const p = item.mapToGlobal(x, y);
        const moved = p.x !== pointer.x || p.y !== pointer.y;
        pointer = p;
        return moved;
    }

    // The card, scaled and faded in on open.
    Rectangle {
        id: card
        anchors.fill: parent
        radius: Config.launcher.radius
        color: root.blurred ? Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, Config.theme.tintOpacity)
             : Theme.surfaceContainer
        border.width: 1
        border.color: Theme.outlineVariant
        opacity: 0
        scale: 0.96
        transform: Translate { id: drop; y: -16 }
        Component.onCompleted: enter.start()
        ParallelAnimation {
            id: enter
            NumberAnimation { target: card; property: "opacity"; to: 1; duration: Motion.effectsDefaultMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.effectsDefault }
            Spatial { target: card; property: "scale"; to: 1 }
            Spatial { target: drop; property: "y"; to: 0 }
        }

        // Dither over the blur, under everything else: KWin's 8-bit blur shows
        // bands in soft gradients, most of all with little tint. Only with the
        // blur and the GPU renderer (shaders don't run on the software one).
        ShaderEffect {
            anchors.fill: parent
            visible: root.blurred && Theme.effects
            readonly property size itemSize: Qt.size(width, height)
            readonly property real radius: card.radius
            readonly property real strength: 2.5 / 255
            fragmentShader: Qt.resolvedUrl("assets/shaders/dither.frag.qsb")
        }

        // Search pill.
        Rectangle {
            id: field
            x: 8; y: 8
            width: parent.width - 16
            height: 64
            radius: 32
            color: Theme.surfaceContainerHighest

            Icon {
                id: lead
                anchors { left: parent.left; leftMargin: 22; verticalCenter: parent.verticalCenter }
                text: "search"
                size: 26
                color: root.model.querying ? Theme.primary : Theme.fgSurfaceVariant
                Behavior on color { Fade {} }
                // Turns while runners are still answering.
                RotationAnimator on rotation { running: root.model.querying; from: -12; to: 12; duration: 420; loops: Animation.Infinite; easing.type: Easing.InOutSine }
                onRotationChanged: if (!root.model.querying && rotation !== 0) rotation = 0
            }
            TextInput {
                id: search
                anchors { left: lead.right; leftMargin: 14; right: clear.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                color: Theme.fgSurface
                selectionColor: Theme.primary
                selectedTextColor: Theme.fgPrimary
                font: Theme.font("titleLarge")
                clip: true
                focus: true
                selectByMouse: true
                onTextChanged: {
                    root.model.queryString = text;
                    results.currentIndex = 0;
                    if (text !== "") root.settingsOpen = false;
                    // Complete only when typing added to the text, never on
                    // deleting: the cursor has moved by the time this runs.
                    const grew = text.length > root.typedLength;
                    root.typedLength = text.length;
                    if (root.completing) return;
                    root.completion = "";
                    if (grew) Qt.callLater(root.complete);
                }

                Keys.onPressed: event => {
                    const shift = event.modifiers & Qt.ShiftModifier, ctrl = event.modifiers & Qt.ControlModifier;
                    if (event.key === Qt.Key_Escape) {
                        if (text !== "") { root.clearedQuery = text; text = ""; }
                        else if (root.settingsOpen) root.settingsOpen = false;
                        else root.closeRequested();
                    } else if (event.key === Qt.Key_Down || (event.key === Qt.Key_Tab && !shift) || (ctrl && event.key === Qt.Key_N)) {
                        root.press(event, 1);
                    } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab || (ctrl && event.key === Qt.Key_P)) {
                        root.press(event, -1);
                    } else if (event.key === Qt.Key_PageDown) {
                        root.press(event, 6);
                    } else if (event.key === Qt.Key_PageUp) {
                        root.press(event, -6);
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        root.runCurrent(shift ? 0 : undefined);
                    } else if (ctrl && event.key >= Qt.Key_1 && event.key <= Qt.Key_9) {
                        root.runCurrent(event.key - Qt.Key_1);
                    } else if ((event.key === Qt.Key_Right || event.key === Qt.Key_End) && root.completion !== "" && cursorPosition === text.length) {
                        root.acceptCompletion();
                    } else return;
                    event.accepted = true;
                }
                // Letting go of the held key (not a repeat's synthetic release) stops it.
                Keys.onReleased: event => {
                    if (root.baseKey(event.key) === held.key && !event.isAutoRepeat) held.stop();
                }
            }
            // A suggested past search, greyed after the typed text.
            Text {
                x: search.x + search.cursorRectangle.x + search.cursorRectangle.width
                anchors.verticalCenter: search.verticalCenter
                width: Math.max(0, search.x + search.width - x)
                visible: root.completion !== "" && search.cursorPosition === search.text.length
                text: root.completion
                font: search.font
                color: Theme.fgSurfaceVariant
                opacity: 0.6
                elide: Text.ElideRight
            }
            Label {
                anchors.fill: search
                verticalAlignment: Text.AlignVCenter
                visible: search.text === ""
                text: "Search apps, files, settings…"
                role: "titleLarge"
                color: Theme.fgSurfaceVariant
            }
            IconButton {
                id: clear
                anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                icon: "close"
                opacity: search.text !== "" ? 1 : 0
                scale: search.text !== "" ? 1 : 0.6
                enabled: search.text !== ""
                Behavior on opacity { NumberAnimation { duration: Motion.effectsFastMs } }
                Behavior on scale { Spatial { duration: Motion.spatialFastMs; easing.bezierCurve: Motion.spatialFast } }
                onClicked: { search.text = ""; search.forceActiveFocus(); }
            }
            // Before typing, the same spot opens the settings.
            IconButton {
                anchors.centerIn: clear
                icon: "more_vert"
                tonal: root.settingsOpen
                opacity: search.text === "" ? 1 : 0
                scale: search.text === "" ? 1 : 0.6
                enabled: search.text === ""
                Behavior on opacity { NumberAnimation { duration: Motion.effectsFastMs } }
                Behavior on scale { Spatial { duration: Motion.spatialFastMs; easing.bezierCurve: Motion.spatialFast } }
                onClicked: { root.settingsOpen = !root.settingsOpen; search.forceActiveFocus(); }
            }
        }

        Loader {
            id: settings
            active: root.settingsOpen
            anchors { top: field.bottom; topMargin: 8; left: parent.left; right: parent.right; margins: 8 }
            // As tall as the results list may grow, so changing that setting
            // shows its height live.
            height: item ? Math.min(item.contentHeight, root.listHeight) : 0
            sourceComponent: SettingsPage {
                onCloseRequested: root.closeRequested()
                historyBehavior: root.historyBehavior
                repeatDelay: root.repeatDelay
                repeatRate: root.repeatRate
                opacity: 0
                Component.onCompleted: fadeIn.start()
                NumberAnimation on opacity { id: fadeIn; running: false; to: 1; duration: Motion.effectsDefaultMs }
            }
        }

        // Typed but nothing (yet): say so. Before typing: just the field.
        Label {
            id: hint
            visible: !results.visible && search.text !== ""
            anchors { top: field.bottom; topMargin: 12; left: parent.left; leftMargin: 30; right: parent.right; rightMargin: 30 }
            text: root.model.querying ? "Searching…" : "No results"
            role: "bodyMedium"
            color: Theme.fgSurfaceVariant
        }

        ListView {
            id: results
            visible: count > 0 && search.text !== ""
            anchors { top: field.bottom; topMargin: 8; left: parent.left; right: parent.right; margins: 8 }
            height: Math.min(contentHeight, root.listHeight)
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: root.model
            currentIndex: 0
            highlightFollowsCurrentItem: false
            highlightRangeMode: ListView.ApplyRange
            preferredHighlightBegin: 40
            preferredHighlightEnd: height - 40
            WheelScroll { view: results }
            // The fade costs an offscreen pass every frame: only while the list scrolls.
            layer.enabled: Theme.effects && contentHeight > height
            layer.effect: EdgeFade { view: results }

            section.property: "category"
            section.criteria: ViewSection.FullString
            section.delegate: Label {
                required property string section
                width: ListView.view.width
                leftPadding: 20
                topPadding: 10
                bottomPadding: 4
                text: section
                role: "labelMedium"
                color: Theme.primary
            }

            // The selection: a tonal pill that glides between rows.
            highlight: Rectangle {
                width: results.width
                height: results.currentItem ? results.currentItem.height : 0
                y: results.currentItem ? results.currentItem.y : 0
                radius: 24
                color: Theme.secondaryContainer
                Behavior on y { Spatial { duration: Motion.spatialFastMs; easing.bezierCurve: Motion.spatialFast } }
                Behavior on height { Spatial { duration: Motion.spatialFastMs; easing.bezierCurve: Motion.spatialFast } }
            }

            delegate: Item {
                id: row
                required property int index
                required property var display
                required property var decoration
                required property var subtext
                required property var matchId
                required property var actions
                readonly property bool current: ListView.isCurrentItem
                // Runners give an icon-theme name. A result with a QIcon instead
                // (older Plasma for applications) gets the icon of the desktop
                // entry with the same name; the length read re-runs this once
                // the entries have loaded.
                readonly property string iconName: typeof decoration === "string" ? decoration
                    : DesktopEntries.applications.values.length >= 0
                      ? ((DesktopEntries.heuristicLookup(String(display)) || {}).icon || "") : ""
                readonly property bool answer: root.isAnswer(matchId)
                readonly property string iconUrl: iconName ? Quickshell.iconPath(iconName, true) : ""

                width: ListView.view.width
                height: answer ? 72 : 60

                MouseArea {
                    id: hover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPositionChanged: mouse => { if (root.pointerMoved(hover, mouse.x, mouse.y)) results.currentIndex = row.index; }
                    onClicked: { results.currentIndex = row.index; root.runCurrent(); }
                }

                // Icon tile: squircle, rounder on the selected row.
                Rectangle {
                    id: tile
                    anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
                    width: 42; height: 42
                    radius: row.current ? 21 : 13
                    color: row.current ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh
                    Behavior on radius { Spatial { duration: Motion.spatialFastMs; easing.bezierCurve: Motion.spatialFast } }
                    Image {
                        anchors.centerIn: parent
                        visible: row.iconUrl !== ""
                        source: row.iconUrl
                        sourceSize: Qt.size(28, 28)
                        width: 28; height: 28
                        // Never asynchronous: that renders the icon on Qt's
                        // image thread while iconPath() above looks icons up on
                        // this one, and KIconLoader isn't thread-safe (it crashes).
                    }
                    Icon {
                        anchors.centerIn: parent
                        visible: row.iconUrl === ""
                        text: root.fallbackIcon(row.matchId)
                        size: 22
                        color: Theme.fgSurfaceVariant
                    }
                }
                Column {
                    anchors { left: tile.right; leftMargin: 14; right: acts.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    spacing: 1
                    Label {
                        width: parent.width
                        text: String(row.display || "")
                        textFormat: Text.PlainText
                        role: row.answer ? "headlineSmall" : "bodyLarge"
                        emphasized: row.answer
                        color: row.current ? Theme.fgSecondaryContainer : Theme.fgSurface
                    }
                    Label {
                        width: parent.width
                        visible: text !== ""
                        text: String(row.subtext || "")
                        textFormat: Text.PlainText
                        elide: Text.ElideMiddle
                        role: "bodySmall"
                        color: row.current ? Theme.fgSecondaryContainer : Theme.fgSurfaceVariant
                        opacity: 0.85
                    }
                }
                // Room for the action buttons, which are drawn on the highlight
                // (actionBar below) so they glide with it.
                Item {
                    id: acts
                    anchors { right: parent.right; rightMargin: 8 }
                    width: row.current && Config.launcher.actionButtons ? (row.actions || []).length * 42 : 0
                }
            }

            add: Transition {
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Motion.effectsDefaultMs }
            }
            displaced: Transition {
                Spatial { properties: "y"; duration: Motion.spatialFastMs; easing.bezierCurve: Motion.spatialFast }
            }
        }

        // The selected result's own actions (copy, open folder, run in terminal,
        // …). They sit on the highlight pill and follow its animated position,
        // so they glide between rows with it instead of jumping. Placed in the
        // list's content so they scroll, clip and fade with the rows, above them
        // so they get the clicks.
        Item {
            id: actionBar
            parent: results.contentItem
            z: 3
            readonly property Item pill: results.highlightItem
            readonly property var acts: results.currentItem && results.currentItem.actions ? results.currentItem.actions : []
            visible: Config.launcher.actionButtons && results.visible && pill !== null && acts.length > 0
            x: results.width - width - 8
            y: pill ? Math.round(pill.y + (pill.height - height) / 2) : 0
            width: bar.implicitWidth
            height: 40

            Row {
                id: bar
                spacing: 2
                // A count, not the list itself: rows with the same number of
                // actions keep their buttons, which only change icon.
                Repeater {
                    model: actionBar.acts.length
                    Item {
                        id: act
                        required property int index
                        readonly property var action: actionBar.acts[index] || ({})
                        width: 40; height: 40
                        // New buttons pop in as the highlight arrives.
                        opacity: 0
                        scale: 0.6
                        Component.onCompleted: { popIn.start(); }
                        ParallelAnimation {
                            id: popIn
                            NumberAnimation { target: act; property: "opacity"; to: 1; duration: Motion.effectsDefaultMs }
                            Spatial { target: act; property: "scale"; to: 1; duration: Motion.spatialFastMs; easing.bezierCurve: Motion.spatialFast }
                        }
                        Rectangle {
                            anchors.fill: parent
                            radius: actArea.pressed ? 12 : 20
                            color: actArea.containsMouse ? Qt.rgba(Theme.fgSecondaryContainer.r, Theme.fgSecondaryContainer.g, Theme.fgSecondaryContainer.b, 0.12) : "transparent"
                            Behavior on radius { Spatial { duration: Motion.spatialFastMs; easing.bezierCurve: Motion.spatialFast } }
                            Behavior on color { Fade {} }
                        }
                        Image {
                            anchors.centerIn: parent
                            readonly property string url: act.action.iconSource ? Quickshell.iconPath(act.action.iconSource, true) : ""
                            visible: url !== ""
                            source: url
                            sourceSize: Qt.size(20, 20)
                            width: 20; height: 20
                        }
                        MouseArea {
                            id: actArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.runCurrent(act.index)
                        }
                    }
                }
            }
        }
    }
}
