// Colours and type for the fullscreen HUD, built from KDE's accent colour (Plasma can take that
// from the wallpaper: System Settings → Colours → Accent colour from wallpaper).
import QtQuick

QtObject {
    property color accent: "#5ec8ff"
    property real motion: 1                 // 0 = reduced motion
    property string font: "monospace"
    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }

    readonly property color hudBg: "#e6040609"
    readonly property color hudPanel: Qt.rgba(0.012, 0.02, 0.03, 0.78)
    readonly property color hudLine: alpha(accent, 0.55)
    readonly property color hudLineSoft: alpha(accent, 0.2)
    readonly property color hudText: Qt.tint("#eaf6ff", alpha(accent, 0.18))
    readonly property color hudDim: alpha(Qt.tint("#eaf6ff", alpha(accent, 0.3)), 0.55)
    readonly property color amber: "#ffb340"
    readonly property color red: "#ff453a"
    readonly property color green: "#30d158"
    readonly property real wide: 2.4
}
