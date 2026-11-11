import QtQuick

// Text in the theme's family, sized by an M3 type-scale role (Theme.type).
Text {
    property string role: "bodyMedium"
    property bool emphasized: false
    readonly property var typeRole: Theme.type[role] || Theme.type.bodyMedium

    // Weight on the 100..1000 scale. With the variable theme font it is set
    // through the font's wght axis (any value, and animatable); asking Qt for
    // a bold weight instead would add synthetic emboldening on top.
    property int weight: emphasized ? typeRole.strong : typeRole.weight
    Behavior on weight { NumberAnimation { duration: Motion.effectsDefaultMs } }

    color: Theme.fgSurface
    font.family: Theme.fontFamily
    font.pixelSize: typeRole.size
    font.weight: Theme.variableFont ? Font.Normal : weight
    font.variableAxes: Theme.variableFont ? { "wght": weight } : ({})
    font.letterSpacing: typeRole.tracking
    elide: Text.ElideRight
    renderType: Text.NativeRendering
}
