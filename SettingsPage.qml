import QtQuick
import Quickshell
import Quickshell.Io
import "core"

// The launcher's settings, shown in the card in place of the results (the
// ⋮ button in the empty search field). Every change is saved to
// ~/.config/m3-launcher/config.json at once and takes effect live.
// Below them, every keyboard shortcut: the global one (read from KDE, and
// changed in System Settings) and the keys that work inside the launcher.
Flickable {
    id: root

    property int repeatDelay: 600
    property int repeatRate: 25
    property string historyBehavior: ""
    // Asked when a button opens System Settings, which would sit under the card.
    signal closeRequested()

    function openSettings(command) {
        Quickshell.execDetached(command);
        closeRequested();
    }

    // Changing the list height resizes this page; keep the slider in view.
    onHeightChanged: if (listSlider.pressed) {
        const bottom = listSlider.mapToItem(contentItem, 0, listSlider.height).y + 8;
        if (bottom > contentY + height) contentY = Math.min(contentHeight - height, bottom - height);
    }

    contentHeight: column.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    WheelScroll { id: wheel; view: root }
    layer.enabled: Theme.effects && contentHeight > height
    layer.effect: EdgeFade { view: root }

    // Keyboard scrolling from the search field (Launcher.qml).
    function scrollBy(dy) {
        contentY = Math.max(0, Math.min(contentHeight - height, contentY + dy));
    }

    // The global shortcut, as KDE has it now.
    property var globalKeys: []
    Process {
        running: true
        command: ["gdbus", "call", "--session", "--timeout", "3", "--dest", "org.kde.kglobalaccel",
                  "--object-path", "/kglobalaccel", "--method", "org.kde.KGlobalAccel.shortcutKeys",
                  "['io.github.farprince.m3launcher.desktop','_launch','M3 Launcher','M3 Launcher']"]
        // "([([134217760, 0, 0, 0],)],)": one combined Qt key code per chord.
        stdout: StdioCollector {
            // Each sequence becomes one row of chips (a rare multi-chord one, in order).
            onStreamFinished: root.globalKeys = (text.match(/\[[0-9, ]*\]/g) || [])
                .map(seq => [].concat(...seq.slice(1, -1).split(",").map(n => parseInt(n)).filter(n => n > 0).map(root.keyName)))
                .filter(keys => keys.length > 0)
        }
    }

    // A combined Qt key code (modifiers | key) as the words on the keys,
    // e.g. 134217760 -> ["Alt", "Space"].
    readonly property var namedKeys: ({
        0x20: "Space", 0x01000000: "Esc", 0x01000001: "Tab", 0x01000003: "Backspace", 0x01000004: "Return",
        0x01000005: "Enter", 0x01000006: "Insert", 0x01000007: "Delete", 0x01000009: "Print",
        0x01000010: "Home", 0x01000011: "End", 0x01000012: "←", 0x01000013: "↑", 0x01000014: "→",
        0x01000015: "↓", 0x01000016: "Page Up", 0x01000017: "Page Down", 0x01000022: "Meta"
    })
    function keyName(code) {
        const out = [];
        if (code & 0x10000000) out.push("Meta");
        if (code & 0x04000000) out.push("Ctrl");
        if (code & 0x08000000) out.push("Alt");
        if (code & 0x02000000) out.push("Shift");
        const key = code & 0x01ffffff;
        if (namedKeys[key]) out.push(namedKeys[key]);
        else if (key >= 0x01000030 && key <= 0x01000052) out.push("F" + (key - 0x01000030 + 1));
        else if (key > 0x20 && key < 0x7f) out.push(String.fromCharCode(key));
        else out.push("0x" + key.toString(16));
        return out;
    }

    // A setting: its name (and a line about it) on the left, the control on the right.
    component Setting: Item {
        id: setting
        property string title
        property string note
        default property alias control: slot.data
        width: column.width
        height: Math.max(56, texts.implicitHeight + 16)
        Column {
            id: texts
            anchors { left: parent.left; leftMargin: 20; right: slot.left; rightMargin: 16; verticalCenter: parent.verticalCenter }
            Label { width: parent.width; text: setting.title; role: "bodyLarge" }
            Label {
                width: parent.width
                visible: text !== ""
                text: setting.note
                role: "bodySmall"
                color: Theme.fgSurfaceVariant
                wrapMode: Text.Wrap
            }
        }
        Item {
            id: slot
            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
            width: childrenRect.width
            height: childrenRect.height
        }
    }
    // A tonal pill button with a label, for "go elsewhere" actions.
    component PillButton: Rectangle {
        id: pill
        property string text
        property string icon: "open_in_new"
        signal clicked()
        height: 40
        width: pillRow.implicitWidth + 32
        radius: pillArea.pressed ? 12 : 20
        color: Theme.secondaryContainer
        Behavior on radius { Spatial { duration: Motion.spatialFastMs; easing.bezierCurve: Motion.spatialFast } }
        Row {
            id: pillRow
            anchors.centerIn: parent
            spacing: 8
            Label { anchors.verticalCenter: parent.verticalCenter; text: pill.text; role: "labelLarge"; color: Theme.fgSecondaryContainer }
            Icon { anchors.verticalCenter: parent.verticalCenter; text: pill.icon; size: 18; color: Theme.fgSecondaryContainer }
        }
        MouseArea { id: pillArea; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: pill.clicked() }
    }
    component Heading: Label {
        width: column.width
        leftPadding: 20
        topPadding: 14
        bottomPadding: 4
        role: "labelMedium"
        color: Theme.primary
    }
    // Keys pressed together, as chips: ["Ctrl", "N"].
    component Chord: Row {
        property var keys: []
        spacing: 4
        Repeater {
            model: parent.keys
            Rectangle {
                required property string modelData
                height: 26
                width: Math.max(26, name.implicitWidth + 16)
                radius: 8
                color: Theme.surfaceContainerHighest
                border.width: 1
                border.color: Theme.outlineVariant
                Label { id: name; anchors.centerIn: parent; text: parent.modelData; role: "labelMedium" }
            }
        }
    }
    // Several chords that do the same thing, with "or" between them.
    component Chords: Row {
        property var chords: []
        spacing: 6
        Repeater {
            model: parent.chords
            Row {
                required property var modelData
                required property int index
                spacing: 6
                Label {
                    visible: parent.index > 0
                    anchors.verticalCenter: parent.verticalCenter
                    text: "or"
                    role: "bodySmall"
                    color: Theme.fgSurfaceVariant
                }
                Chord { keys: parent.modelData }
            }
        }
    }

    Column {
        id: column
        width: root.width
        bottomPadding: 8

        Heading { text: "Appearance"; topPadding: 6 }
        Setting {
            title: "Background"
            note: "Blur shows what's behind the card"
            Segmented {
                options: [["blur", "Blur"], ["solid", "Solid"]]
                value: Config.launcher.background
                onPicked: v => Config.set("launcher", { background: v })
            }
        }
        Setting {
            title: "Light or dark"
            Segmented {
                options: [["auto", "Plasma"], ["light", "Light"], ["dark", "Dark"]]
                value: Config.theme.mode
                onPicked: v => Config.set("theme", { mode: v })
            }
        }
        Setting {
            title: "Tint"
            note: Config.launcher.background === "blur" ? Math.round(Config.theme.tintOpacity * 100) + "% opaque over the blur"
                                                         : "Only used with the blur background"
            Slider {
                width: 220
                enabled: Config.launcher.background === "blur"
                value: Config.theme.tintOpacity
                onMoved: v => Config.set("theme", { tintOpacity: v })
            }
        }
        Setting {
            title: "Corner radius"
            note: Config.launcher.radius + " px"
            Slider {
                width: 220
                from: 12; to: 40; stepSize: 2
                value: Config.launcher.radius
                onMoved: v => Config.set("launcher", { radius: v })
            }
        }

        Heading { text: "Size and place" }
        Setting {
            title: "Width"
            note: Config.launcher.width + " px"
            // The card grows both ways from the middle, so this slider, at its
            // right edge, moves half the change. It stops where the card
            // would no longer fit the screen (shell.qml keeps 16 px each
            // side), so the card always moves with it.
            Slider {
                width: 220
                drift: 0.5
                shift: root.width / 2
                from: 480; to: Math.max(from, Math.min(1000, Math.floor((Screen.width - 32) / stepSize) * stepSize)); stepSize: 20
                value: Config.launcher.width
                onMoved: v => Config.set("launcher", { width: v })
            }
        }
        Setting {
            title: "Distance from the top"
            note: Math.round(Config.launcher.top * 100) + "% of the screen's height"
            Slider {
                width: 220
                from: 0; to: 0.4; stepSize: 0.01
                value: Config.launcher.top
                onMoved: v => Config.set("launcher", { top: v })
            }
        }
        Setting {
            title: "Results list height"
            note: "Up to " + Config.launcher.listHeight + " px, then it scrolls. This page is as tall."
            Slider {
                id: listSlider
                width: 220
                from: 240; to: 800; stepSize: 10
                value: Config.launcher.listHeight
                onMoved: v => Config.set("launcher", { listHeight: v })
            }
        }
        Setting {
            title: "Screen"
            note: "Where the launcher opens"
            Segmented {
                options: [["", "First"]].concat(Array.prototype.filter.call(Quickshell.screens, s => s.name !== "").map(s => [s.name, s.name]))
                value: Config.launcher.screen
                onPicked: v => Config.set("launcher", { screen: v })
            }
        }

        Heading { text: "Search" }
        Setting {
            title: "Search plugins"
            note: "Choose what the launcher searches, in KRunner's settings"
            PillButton { text: "Choose"; onClicked: root.openSettings(["systemsettings", "kcm_plasmasearch"]) }
        }
        Setting {
            title: "History"
            note: (root.historyBehavior === "Disabled" ? "Off"
                 : root.historyBehavior === "CompletionSuggestion" ? "Suggests a past search as you type; → takes it"
                 : "Completes past searches as you type") + ". Shared with KRunner, and set in its settings."
            PillButton { text: "Change"; onClicked: root.openSettings(["kcmshell6", "plasma/kcms/desktop/kcm_krunnersettings"]) }
        }
        Setting {
            title: "Most results"
            note: Config.launcher.limit + " results at most"
            Slider {
                width: 220
                from: 10; to: 100; stepSize: 5
                value: Config.launcher.limit
                onMoved: v => Config.set("launcher", { limit: v })
            }
        }
        Setting {
            title: "Keep the last search"
            note: "Reopen with it selected, so typing replaces it"
            Switch {
                checked: Config.launcher.keepSearch
                onToggled: v => Config.set("launcher", { keepSearch: v })
            }
        }
        Setting {
            title: "Close when you click away"
            note: "Close when another window takes the keyboard"
            Switch {
                checked: Config.launcher.closeOnClickAway
                onToggled: v => Config.set("launcher", { closeOnClickAway: v })
            }
        }
        Setting {
            title: "Action buttons"
            note: "Show the selected result's actions as buttons. The Shift+Return and Ctrl+1 … 9 keys work either way."
            Switch {
                checked: Config.launcher.actionButtons
                onToggled: v => Config.set("launcher", { actionButtons: v })
            }
        }

        Heading { text: "Keyboard shortcuts" }
        Setting {
            title: "Open or close the launcher"
            note: root.globalKeys.length ? "Set in System Settings" : "No key yet: give it one in System Settings"
            Row {
                spacing: 12
                Chords { anchors.verticalCenter: parent.verticalCenter; chords: root.globalKeys }
                IconButton {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "edit"
                    onClicked: root.openSettings(["systemsettings", "kcm_keys"])
                }
            }
        }
        Setting { title: "Run the selected result"; Chords { chords: [["Return"]] } }
        Setting {
            title: "Run its first extra action"
            note: "Such as Open containing folder or Copy"
            Chords { chords: [["Shift", "Return"]] }
        }
        Setting { title: "Run its first to ninth extra action"; Chords { chords: [["Ctrl", "1 … 9"]] } }
        Setting {
            title: "Move down"
            note: "Hold a move key to keep moving: after " + root.repeatDelay + " ms, " + root.repeatRate + " rows a second, as Plasma's keyboard repeat is set"
            Chords { chords: [["↓"], ["Tab"], ["Ctrl", "N"]] }
        }
        Setting { title: "Move up"; Chords { chords: [["↑"], ["Shift", "Tab"], ["Ctrl", "P"]] } }
        Setting { title: "Move six rows"; Chords { chords: [["Page Up"], ["Page Down"]] } }
        Setting { title: "Clear the search, then close"; Chords { chords: [["Esc"]] } }
        Setting {
            visible: root.historyBehavior === "CompletionSuggestion"
            title: "Take the suggested past search"
            Chords { chords: [["→"], ["End"]] }
        }

        Heading { text: "Reset" }
        Setting {
            id: reset
            property bool armed: false
            title: "Reset all settings"
            note: reset.armed ? "Press again to reset everything on this page"
                              : "Back to the defaults. The shortcut and KRunner's settings stay as they are."
            PillButton {
                text: reset.armed ? "Reset now" : "Reset"
                icon: "settings_backup_restore"
                onClicked: {
                    if (reset.armed) { Config.reset(); reset.armed = false; }
                    else { reset.armed = true; disarm.restart(); }
                }
            }
            Timer { id: disarm; interval: 4000; onTriggered: reset.armed = false }
        }
    }
}
