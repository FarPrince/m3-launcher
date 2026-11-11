import QtQuick

// Non-overshooting animation for colour.
ColorAnimation {
    duration: Motion.effectsDefaultMs
    easing.type: Easing.BezierSpline
    easing.bezierCurve: Motion.effectsDefault
}
