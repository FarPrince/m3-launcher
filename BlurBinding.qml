import QtQuick
import M3Blur
// The RPM rewrites the line above to the module's installed file:// path, so
// the installed launcher needs no QML_IMPORT_PATH; scripts/run.sh sets one for
// the build in native/.

// Sends the card's rounded rectangle to KWin as the region to blur. Loaded through
// a Loader so the launcher still starts when the native module is not built.
BlurBehind {}
