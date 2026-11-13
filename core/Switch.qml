import QtQuick

// M3 switch. The handle grows when on (with a check) and swells while
// pressed; it slides with the spatial curve.
Rectangle {
    id: root

    property bool checked: false
    signal toggled(bool checked)

    implicitWidth: 52
    implicitHeight: 32
    radius: height / 2
    color: checked ? Theme.primary : Theme.surfaceContainerHighest
    border.width: checked ? 0 : 2
    border.color: Theme.fgSurfaceVariant
    Behavior on color { Fade {} }

    Rectangle {
        id: handle
        property real size: area.pressed ? 28 : root.checked ? 24 : 16
        width: size; height: size
        radius: size / 2
        anchors.verticalCenter: parent.verticalCenter
        x: root.checked ? root.width - 4 - size : (area.pressed ? 2 : 8)
        color: root.checked ? Theme.fgPrimary : Theme.fgSurfaceVariant
        Behavior on x { Spatial { duration: Motion.spatialFastMs; easing.bezierCurve: Motion.spatialFast } }
        Behavior on size { Spatial { duration: Motion.spatialFastMs; easing.bezierCurve: Motion.spatialFast } }
        Behavior on color { Fade {} }
        Icon {
            anchors.centerIn: parent
            visible: root.checked
            text: "check"
            size: 16
            color: Theme.primary
        }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled(!root.checked)
    }
}
