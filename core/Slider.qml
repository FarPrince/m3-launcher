import QtQuick

// M3 Expressive slider: a thick track split by a narrow upright handle, with
// a gap either side of it. `value` stays bound to the setting; dragging or
// clicking emits `moved` with the new, stepped value.
Item {
    id: root

    property real from: 0
    property real to: 1
    property real stepSize: 0.05
    property real value: 0
    // false: show the value while dragging and emit `moved` only on release
    // (for settings that move or resize the card under the pointer).
    property bool live: true
    property real dragged: value
    readonly property real shown: area.pressed && !live ? dragged : value
    signal moved(real value)

    implicitWidth: 200
    implicitHeight: 44
    opacity: enabled ? 1 : 0.38

    readonly property real fraction: Math.max(0, Math.min(1, (shown - from) / (to - from)))
    readonly property real handleX: Math.round(fraction * (width - handle.width))
    readonly property int gap: 6

    function pick(x) {
        const raw = from + Math.max(0, Math.min(1, x / width)) * (to - from);
        const v = Math.round((from + Math.round((raw - from) / stepSize) * stepSize) * 1000) / 1000;
        if (!live) dragged = v;
        else if (v !== value) moved(v);
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(0, root.handleX - root.gap)
        height: 16
        topLeftRadius: 8; bottomLeftRadius: 8
        topRightRadius: 2; bottomRightRadius: 2
        color: Theme.primary
        visible: width > 0
    }
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: root.handleX + handle.width + root.gap
        width: Math.max(0, root.width - x)
        height: 16
        topLeftRadius: 2; bottomLeftRadius: 2
        topRightRadius: 8; bottomRightRadius: 8
        color: Theme.secondaryContainer
        visible: width > 0
    }
    Rectangle {
        id: handle
        x: root.handleX + (4 - width) / 2
        anchors.verticalCenter: parent.verticalCenter
        width: area.pressed ? 2 : 4
        height: 44
        radius: 2
        color: Theme.primary
        Behavior on width { Spatial { duration: Motion.spatialFastMs; easing.bezierCurve: Motion.spatialFast } }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => { root.dragged = root.value; root.pick(mouse.x); }
        onReleased: if (!root.live && root.dragged !== root.value) root.moved(root.dragged)
        onPositionChanged: mouse => { if (pressed) root.pick(mouse.x); }
    }
}
