import QtQuick

// Expressive spring-like animation for size, position and shape.
NumberAnimation {
    duration: Motion.spatialDefaultMs
    easing.type: Easing.BezierSpline
    easing.bezierCurve: Motion.spatialDefault
}
