// A round icon button with a tooltip, for the HUD's controls. Icons are from the desktop's theme.
import QtQuick
import org.kde.kirigami as Kirigami

Rectangle {
    id: btn
    required property HudStyle hs
    property string iconName: ""
    property string tip: ""
    property bool lit: false
    property bool danger: false
    signal clicked()
    readonly property color c: danger ? hs.red : hs.textPrimary
    // the HUD is always dark: use the dark-surface colour set so symbolic icons draw light
    Kirigami.Theme.colorSet: Kirigami.Theme.Complementary
    Kirigami.Theme.inherit: false
    width: 40; height: 40; radius: 20
    color: mouse.pressed ? hs.alpha(c, 0.2) : mouse.containsMouse ? hs.alpha(c, 0.12)
         : lit ? hs.alpha(hs.accent, 0.18) : hs.alpha(c, 0.06)
    Kirigami.Icon {
        anchors.centerIn: parent
        width: 18; height: 18
        source: btn.iconName
        isMask: true
        color: btn.danger ? btn.hs.red : btn.lit ? btn.hs.accent : btn.hs.textPrimary
    }
    Rectangle {                                  // tooltip
        visible: mouse.containsMouse && btn.tip !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.bottom
        anchors.topMargin: 8
        width: tipText.implicitWidth + 16; height: 24; radius: 6
        color: "#f2202124"
        z: 20
        Text { id: tipText; anchors.centerIn: parent; text: btn.tip; color: btn.hs.textPrimary; font.family: btn.hs.font; font.pixelSize: 11 }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
    }
}
