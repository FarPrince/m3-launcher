import QtQuick

// M3 Expressive connected button group: one choice out of a few. The chosen
// button turns fully round and shows a check; the others keep small inner
// corners where they meet.
//     Segmented { options: [["blur", "Blur"], ["solid", "Solid"]]; value: …; onPicked: v => … }
Row {
    id: root

    property var options: []      // [[value, label], …]
    property var value
    signal picked(var value)

    spacing: 2

    Repeater {
        model: root.options
        Rectangle {
            id: seg
            required property var modelData
            required property int index
            readonly property bool chosen: modelData[0] === root.value
            readonly property real outer: height / 2
            property real inner: chosen ? height / 2 : 6
            Behavior on inner { Spatial { duration: Motion.spatialFastMs; easing.bezierCurve: Motion.spatialFast } }

            height: 36
            width: content.implicitWidth + 32
            Behavior on width { Spatial { duration: Motion.spatialFastMs; easing.bezierCurve: Motion.spatialFast } }
            topLeftRadius: index === 0 ? outer : inner
            bottomLeftRadius: topLeftRadius
            topRightRadius: index === root.options.length - 1 ? outer : inner
            bottomRightRadius: topRightRadius
            color: chosen ? Theme.secondaryContainer
                 : area.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh
            Behavior on color { Fade {} }

            Row {
                id: content
                anchors.centerIn: parent
                spacing: 4
                Icon {
                    visible: seg.chosen
                    anchors.verticalCenter: parent.verticalCenter
                    text: "check"
                    size: 18
                    color: Theme.fgSecondaryContainer
                }
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: seg.modelData[1]
                    role: "labelLarge"
                    color: seg.chosen ? Theme.fgSecondaryContainer : Theme.fgSurfaceVariant
                }
            }
            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.picked(seg.modelData[0])
            }
        }
    }
}
