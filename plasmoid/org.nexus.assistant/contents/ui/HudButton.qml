// A round glass button with a tooltip, for the HUD's controls. Icons are from the desktop's theme.
import QtQuick
import org.kde.kirigami as Kirigami

Item {
    id: btn
    required property HudStyle hs
    property string iconName: ""
    property string tip: ""
    property bool lit: false
    property bool danger: false
    signal clicked()
    // the HUD is always dark: use the dark-surface colour set so symbolic icons draw light
    Kirigami.Theme.colorSet: Kirigami.Theme.Complementary
    Kirigami.Theme.inherit: false
    width: 44; height: 44
    scale: mouse.pressed ? 0.94 : 1
    Behavior on scale { NumberAnimation { duration: 90 } }

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        gradient: Gradient {
            GradientStop { position: 0; color: btn.lit ? btn.hs.alpha(btn.hs.accent, 0.42) : btn.danger ? btn.hs.alpha(btn.hs.red, 0.3) : Qt.rgba(1, 1, 1, mouse.containsMouse ? 0.2 : 0.13) }
            GradientStop { position: 1; color: btn.lit ? btn.hs.alpha(btn.hs.accent, 0.2) : btn.danger ? btn.hs.alpha(btn.hs.red, 0.14) : Qt.rgba(1, 1, 1, mouse.containsMouse ? 0.09 : 0.04) }
        }
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.22)
    }
    Rectangle {                                  // top sheen
        x: parent.width * 0.22; y: 2
        width: parent.width * 0.56; height: parent.height * 0.36
        radius: height / 2
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.3) }
            GradientStop { position: 1; color: Qt.rgba(1, 1, 1, 0) }
        }
    }
    Kirigami.Icon {
        anchors.centerIn: parent
        width: 18; height: 18
        source: btn.iconName
        isMask: true
        color: btn.hs.textPrimary
    }
    Rectangle {                                  // tooltip
        visible: mouse.containsMouse && btn.tip !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.bottom
        anchors.topMargin: 8
        width: tipText.implicitWidth + 18; height: 26; radius: 13
        color: Qt.rgba(0.12, 0.12, 0.14, 0.92)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.12)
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
