import QtQuick
import Qt5Compat.GraphicalEffects

// Soft ends for a scrolling list, so rows fade out instead of being cut at a
// hard line (most visible on the clear background). Use on the view itself:
//     layer.enabled: Theme.effects
//     layer.effect: EdgeFade { view: myList }
// An end only fades while there is more content past it.
OpacityMask {
    id: fx
    property Flickable view
    property real size: 28
    property real fadeTop: view && view.contentY > view.originY + 1 ? size : 0
    property real fadeBottom: view && view.contentY + view.height < view.originY + view.contentHeight - 1 ? size : 0
    Behavior on fadeTop { NumberAnimation { duration: 150 } }
    Behavior on fadeBottom { NumberAnimation { duration: 150 } }

    maskSource: Item {
        width: fx.width
        height: fx.height
        Rectangle {
            width: parent.width; height: Math.max(1, fx.fadeTop)
            gradient: Gradient { GradientStop { position: 0; color: "transparent" } GradientStop { position: 1; color: "black" } }
            visible: fx.fadeTop > 0
        }
        Rectangle { y: fx.fadeTop; width: parent.width; height: parent.height - fx.fadeTop - fx.fadeBottom; color: "black" }
        Rectangle {
            y: parent.height - fx.fadeBottom
            width: parent.width; height: Math.max(1, fx.fadeBottom)
            gradient: Gradient { GradientStop { position: 0; color: "black" } GradientStop { position: 1; color: "transparent" } }
            visible: fx.fadeBottom > 0
        }
    }
}
