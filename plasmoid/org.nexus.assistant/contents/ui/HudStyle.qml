// Colours and type for the fullscreen HUD, built from KDE's accent colour (Plasma can take that
// from the wallpaper: System Settings → Colours → Accent colour from wallpaper).
// Iosevka for type when installed, else the bundled Inter, else the desktop's font.
import QtQuick

QtObject {
    property color accent: "#3daee9"
    property real motion: 1                 // 0 = reduced motion
    // Inter (bundled in fonts/, SIL Open Font License), one file per weight
    property FontLoader _inter: FontLoader { source: Qt.resolvedUrl("fonts/Inter-Regular.ttf") }
    property FontLoader _interLight: FontLoader { source: Qt.resolvedUrl("fonts/Inter-Light.ttf") }
    property FontLoader _interMedium: FontLoader { source: Qt.resolvedUrl("fonts/Inter-Medium.ttf") }
    property FontLoader _interSemiBold: FontLoader { source: Qt.resolvedUrl("fonts/Inter-SemiBold.ttf") }
    property FontLoader _interBold: FontLoader { source: Qt.resolvedUrl("fonts/Inter-Bold.ttf") }
    property string fallbackFont: "Noto Sans"
    // Iosevka when it's installed (ttc-iosevka / ttf-iosevka), otherwise the bundled Inter
    readonly property bool hasIosevka: Qt.fontFamilies().indexOf("Iosevka") >= 0
    readonly property string font: hasIosevka ? "Iosevka"
        : _inter.status === FontLoader.Ready ? _inter.name : fallbackFont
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
