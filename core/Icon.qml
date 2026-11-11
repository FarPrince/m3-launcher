import QtQuick

// Material icon by ligature name, e.g. "play_arrow".
Text {
    property int size: 24
    color: Theme.fgSurface
    font.family: Theme.iconFont
    font.pixelSize: size
    width: size
    height: size
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
}
