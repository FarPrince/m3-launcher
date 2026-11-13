import QtQuick

// M3 Expressive slider: a thick track split by a narrow upright handle, with
// a gap either side of it. `value` stays bound to the setting; dragging or
// clicking emits `moved` with the new, stepped value, live.
// A setting that moves the slider itself (the card's width, which grows the
// card both ways) sets `drift`: how many px the slider moves on screen per
// unit of value. `shift` is bound to where the slider actually is, so the
// handle stays under the pointer even while the window catches up.
Item {
    id: root

    property real from: 0
    property real to: 1
    property real stepSize: 0.05
    property real value: 0
    property real drift: 0
    property real shift: 0
    readonly property bool pressed: area.pressed
    property real startValue: 0
    property real startShift: 0
    signal moved(real value)

    implicitWidth: 200
    implicitHeight: 44
    opacity: enabled ? 1 : 0.38

    readonly property real fraction: Math.max(0, Math.min(1, (value - from) / (to - from)))
    readonly property real handleX: Math.round(fraction * (width - handle.width))
    readonly property int gap: 6

    // The value whose handle sits under the pointer, x being the pointer in
    // the slider's coordinates now. Solved in the frame of the slider as it
    // was at the press: there the pointer is at x plus how far the slider has
    // moved since, and the handle at drift * (v - startValue) + its place on
    // the track.
    function pick(x) {
        const span = to - from, track = width;
        const p = x + (shift - startShift);
        const raw = (p + drift * startValue + from * track / span) / (drift + track / span);
        const clamped = Math.max(from, Math.min(to, raw));
        const v = Math.round((from + Math.round((clamped - from) / stepSize) * stepSize) * 1000) / 1000;
        if (v !== value) moved(v);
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
        onPressed: mouse => {
            root.startValue = root.value;
            root.startShift = root.shift;
            root.pick(mouse.x);
        }
        onPositionChanged: mouse => { if (pressed) root.pick(mouse.x); }
    }
}
