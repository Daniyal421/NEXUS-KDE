// Colours and type for the fullscreen HUD, built from KDE's accent colour (Plasma can take that
// from the wallpaper: System Settings → Colours → Accent colour from wallpaper) and the desktop's
// own font, so it sits with the rest of Plasma.
import QtQuick

QtObject {
    property color accent: "#3daee9"
    property real motion: 1                 // 0 = reduced motion
    property string font: "Noto Sans"
    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }

    readonly property color hudBg: "#eb08090b"
    readonly property color hudPanel: Qt.rgba(1, 1, 1, 0.035)
    readonly property color hudBorder: Qt.rgba(1, 1, 1, 0.08)
    readonly property color textPrimary: "#f5f5f7"
    readonly property color textSecondary: "#9da0a8"
    readonly property color textTertiary: "#63656c"
    readonly property color amber: "#ffb340"
    readonly property color red: "#ff453a"
    readonly property color green: "#30d158"
    readonly property int rL: 14
    readonly property int rS: 7
}
