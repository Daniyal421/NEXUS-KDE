// The see-through HUD: the wake word (or NEXUS coming online) floats the core over the middle of
// the screen. It never takes the keyboard or clicks (Plasma's on-screen-display window type), and
// fades a few seconds after the reply. Meta+A opens the full HUD instead.
import QtQuick
import org.kde.plasma.core as PlasmaCore

PlasmaCore.Dialog {
    id: osd
    required property HudStyle hs
    required property var nx
    required property rect area             // the screen to centre on
    property bool booting: false
    property real bootP: 1

    type: PlasmaCore.Dialog.OnScreenDisplay
    location: PlasmaCore.Types.Floating
    backgroundHints: PlasmaCore.Dialog.NoBackground
    outputOnly: true
    flags: Qt.WindowTransparentForInput | Qt.WindowDoesNotAcceptFocus | Qt.WindowStaysOnTopHint
    x: area.x + (area.width - width) / 2
    y: area.y + (area.height - height) / 2

    mainItem: HudCore {
        hs: osd.hs
        nx: osd.nx
        interactive: false
        boot: osd.booting ? osd.bootP : 1
        booting: osd.booting
        width: Math.round(Math.min(osd.area.width * 0.5, 720))
        height: Math.round(Math.min(osd.area.height * 0.78, width * 1.25))
        coreSize: Math.min(width * 0.86, height * 0.66)
    }
}
