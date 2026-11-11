pragma Singleton
import QtQuick
import Quickshell

// Material 3 Expressive motion tokens, as used by Dux Shell and Caelestia.
// Spatial curves overshoot (for position, size, shape); effects curves do not
// (for colour and opacity).
Singleton {
    readonly property list<real> spatialFast: [0.42, 1.67, 0.21, 0.9, 1, 1]
    readonly property list<real> spatialDefault: [0.38, 1.21, 0.22, 1, 1, 1]
    readonly property list<real> spatialSlow: [0.39, 1.29, 0.35, 0.98, 1, 1]
    readonly property list<real> effectsFast: [0.31, 0.94, 0.34, 1, 1, 1]
    readonly property list<real> effectsDefault: [0.34, 0.8, 0.34, 1, 1, 1]
    readonly property list<real> effectsSlow: [0.34, 0.88, 0.34, 1, 1, 1]

    readonly property int spatialFastMs: 350
    readonly property int spatialDefaultMs: 500
    readonly property int spatialSlowMs: 650
    readonly property int effectsFastMs: 150
    readonly property int effectsDefaultMs: 200
    readonly property int effectsSlowMs: 300
}
