import QtQuick
import M3Blur

// Sends the card's rounded rectangle to KWin as the region to blur. Loaded through
// a Loader so the launcher still starts when the native module is not built.
BlurBehind {}
