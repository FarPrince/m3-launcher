import QtQuick
import Quickshell
import org.kde.milou as Milou
import "core"

// M3 Expressive front end for KRunner: the same Milou ResultsModel that
// KRunner uses, so every runner (apps, files, settings, calculator, units,
// web shortcuts, …) carries over. Opened with `qs … ipc call launcher toggle`
// (shell.qml); KRunner itself stays installed as a fallback.
//
// Keys: type to search; Up/Down or Tab/Shift+Tab move; Return runs;
// Shift+Return runs the result's first action; Ctrl+1..9 its other actions;
// Escape clears the query, then closes.
Item {
    id: root

    required property Milou.ResultsModel model
    property alias query: search.text
    // Background (Config.launcher.background): "blur" has KWin blur what is
    // behind the window (shell.qml sends the region) under a tint; "solid" is
    // the Material surface. The button in the search field switches it.
    readonly property bool blurred: Config.launcher.background === "blur"
    readonly property real radius: card.radius
    signal closeRequested()

    // Height the window should have: search field plus the results shown.
    readonly property real wantedHeight: 72 + (results.visible ? Math.min(results.contentHeight, 470) + 12 : hint.visible ? hint.height + 8 : 0) + 8

    // Close once the keyboard goes elsewhere (another window clicked).
    property bool wasActive: false
    readonly property bool windowActive: Window.active
    onWindowActiveChanged: {
        if (windowActive) wasActive = true;
        else if (wasActive) closeRequested();
    }

    function reset() {
        search.text = "";
        results.currentIndex = 0;
        search.forceActiveFocus();
    }
    function runCurrent(action) {
        const i = results.currentIndex;
        if (i < 0 || i >= results.count) return;
        const idx = model.index(i, 0);
        const close = action === undefined ? model.run(idx) : model.runAction(idx, action);
        if (close) root.closeRequested();
    }

    // Pick an icon for a category when the result's own icon is missing.
    function fallbackIcon(category) {
        return ({ Applications: "apps", "System Settings": "settings", Calculator: "calculate", Folders: "folder",
                  Documents: "description", Images: "image", Texts: "article", Audio: "music_note", Videos: "movie",
                  Presentations: "slideshow", Spreadsheets: "table_chart", "Web Search": "travel_explore",
                  Dictionary: "menu_book", Bookmarks: "bookmark", "Recent Files": "history", "Software Center": "shopping_bag",
                  Windows: "web_asset", "Unit Conversion": "straighten", "Date and Time": "schedule", Places: "place" })[category] || "search";
    }

    // The card, scaled and faded in on open.
    Rectangle {
        id: card
        anchors.fill: parent
        radius: 36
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
                onTextChanged: { root.model.queryString = text; results.currentIndex = 0; }

                Keys.onPressed: event => {
                    const shift = event.modifiers & Qt.ShiftModifier, ctrl = event.modifiers & Qt.ControlModifier;
                    if (event.key === Qt.Key_Escape) {
                        if (text !== "") text = ""; else root.closeRequested();
                    } else if (event.key === Qt.Key_Down || (event.key === Qt.Key_Tab && !shift) || (ctrl && event.key === Qt.Key_N)) {
                        results.currentIndex = Math.min(results.count - 1, results.currentIndex + 1);
                    } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab || (ctrl && event.key === Qt.Key_P)) {
                        results.currentIndex = Math.max(0, results.currentIndex - 1);
                    } else if (event.key === Qt.Key_PageDown) {
                        results.currentIndex = Math.min(results.count - 1, results.currentIndex + 6);
                    } else if (event.key === Qt.Key_PageUp) {
                        results.currentIndex = Math.max(0, results.currentIndex - 6);
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        root.runCurrent(shift ? 0 : undefined);
                    } else if (ctrl && event.key >= Qt.Key_1 && event.key <= Qt.Key_9) {
                        root.runCurrent(event.key - Qt.Key_1);
                    } else return;
                    event.accepted = true;
                }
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
            // Before typing, the same spot switches the background.
            IconButton {
                anchors.centerIn: clear
                icon: root.blurred ? "blur_on" : "blur_off"
                tonal: root.blurred
                opacity: search.text === "" ? 1 : 0
                scale: search.text === "" ? 1 : 0.6
                enabled: search.text === ""
                Behavior on opacity { NumberAnimation { duration: Motion.effectsFastMs } }
                Behavior on scale { Spatial { duration: Motion.spatialFastMs; easing.bezierCurve: Motion.spatialFast } }
                onClicked: { Config.set("launcher", { background: root.blurred ? "solid" : "blur" }); search.forceActiveFocus(); }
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
            height: Math.min(contentHeight, 470)
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: root.model
            currentIndex: 0
            highlightFollowsCurrentItem: false
            highlightRangeMode: ListView.ApplyRange
            preferredHighlightBegin: 40
            preferredHighlightEnd: height - 40
            WheelScroll { view: results }
            layer.enabled: Theme.effects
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
                required property var category
                required property var actions
                readonly property bool current: ListView.isCurrentItem
                // Most runners give an icon-theme name; applications give a QIcon,
                // so their icon comes from the matching desktop entry instead.
                readonly property string iconName: typeof decoration === "string" ? decoration
                    : category === "Applications" && DesktopEntries.applications.values.length >= 0
                      ? ((DesktopEntries.heuristicLookup(String(display)) || {}).icon || "") : ""
                // Calculator and unit answers are the result itself: shown large.
                readonly property bool answer: category === "Calculator" || category === "Unit Conversion"
                readonly property string iconUrl: iconName ? Quickshell.iconPath(iconName, true) : ""

                width: ListView.view.width
                height: answer ? 72 : 60

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: results.currentIndex = row.index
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
                        asynchronous: true
                    }
                    Icon {
                        anchors.centerIn: parent
                        visible: row.iconUrl === ""
                        text: root.fallbackIcon(row.category)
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
                // The result's own actions (open folder, run in terminal, …), on the selected row.
                Row {
                    id: acts
                    anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    spacing: 2
                    visible: row.current
                    Repeater {
                        model: row.current ? (row.actions || []) : []
                        Item {
                            id: act
                            required property var modelData
                            required property int index
                            width: 40; height: 40
                            Rectangle {
                                anchors.fill: parent
                                radius: 20
                                color: actArea.containsMouse ? Qt.rgba(Theme.fgSecondaryContainer.r, Theme.fgSecondaryContainer.g, Theme.fgSecondaryContainer.b, 0.12) : "transparent"
                            }
                            Image {
                                anchors.centerIn: parent
                                readonly property string url: act.modelData.iconSource ? Quickshell.iconPath(act.modelData.iconSource, true) : ""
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
                                onClicked: { results.currentIndex = row.index; root.runCurrent(act.index); }
                            }
                        }
                    }
                }
            }

            add: Transition {
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Motion.effectsDefaultMs }
            }
            displaced: Transition {
                Spatial { properties: "y"; duration: Motion.spatialFastMs; easing.bezierCurve: Motion.spatialFast }
            }
        }
    }
}
