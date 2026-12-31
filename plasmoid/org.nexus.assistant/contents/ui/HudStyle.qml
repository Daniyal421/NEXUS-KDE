// Colours and type for the fullscreen HUD, built from KDE's accent colour (Plasma can take that
// from the wallpaper: System Settings → Colours → Accent colour from wallpaper) and the desktop's
// own font, so it sits with the rest of Plasma.
import QtQuick

QtObject {
    property color accent: "#3daee9"
    property real motion: 1                 // 0 = reduced motion
    property string font: "Noto Sans"
    property string wallpaper: ""           // the Plasma wallpaper, frosted behind the HUD
    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }

    readonly property color hudBg: "#eb08090b"
    readonly property color textPrimary: "#f5f5f7"
    readonly property color textSecondary: "#b3ffffff"
    readonly property color textTertiary: "#80ffffff"
    readonly property color glassEdge: Qt.rgba(1, 1, 1, 0.16)
    readonly property color glassShine: Qt.rgba(1, 1, 1, 0.55)
    readonly property color amber: "#ffb340"
    readonly property color red: "#ff453a"
    readonly property color green: "#30d158"
    readonly property int rL: 14
    readonly property int rS: 7
}
