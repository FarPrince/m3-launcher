import QtQuick

// M3 Expressive icon button: the shape squares off while pressed and the
// button swells slightly.
Rectangle {
    id: root

    property string icon
    property int size: 40
    property bool filled: false
    property bool tonal: false
    property bool toggled: false
    readonly property color content: filled ? Theme.fgPrimary : tonal ? Theme.fgSecondaryContainer : Theme.fgSurfaceVariant
    signal clicked()

    implicitWidth: size
    implicitHeight: size
    radius: area.pressed || toggled ? size * 0.28 : size / 2
    color: filled ? Theme.primary : tonal ? Theme.secondaryContainer : area.containsMouse ? Theme.surfaceContainerHighest : "transparent"
    opacity: enabled ? 1 : 0.38
    scale: area.pressed ? 0.92 : 1

    Behavior on radius { Spatial { duration: Motion.spatialFastMs; easing.bezierCurve: Motion.spatialFast } }
    Behavior on scale { Spatial { duration: Motion.spatialFastMs; easing.bezierCurve: Motion.spatialFast } }
    Behavior on color { Fade {} }

    Icon {
        anchors.centerIn: parent
        text: root.icon
        size: Math.round(root.size * 0.6)
        color: root.content
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
