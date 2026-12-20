// NEXUS's orb: calm when idle, breathing while it listens, spinning while it thinks.
import QtQuick
import org.kde.kirigami as Kirigami

Item {
    id: orb
    property string state: "idle"
    property bool connected: true
    property bool attention: false

    readonly property color tint: {
        if (!connected) return Kirigami.Theme.disabledTextColor
        if (attention) return Kirigami.Theme.neutralTextColor
        switch (state) {
        case "listening": case "transcribing": return Kirigami.Theme.positiveTextColor
        case "error": return Kirigami.Theme.negativeTextColor
        case "speaking": return Qt.lighter(Kirigami.Theme.highlightColor, 1.25)
        default: return Kirigami.Theme.highlightColor
        }
    }
    readonly property bool thinking: ["thinking", "acting", "working"].indexOf(state) >= 0

    Rectangle {  // soft glow
        anchors.centerIn: parent
        width: parent.width * 0.96; height: width; radius: width / 2
        color: orb.tint; opacity: 0.18
        scale: pulse.running ? pulseScale : 1
        property real pulseScale: 1
        SequentialAnimation on pulseScale {
            id: pulse
            running: orb.connected && (orb.state === "listening" || orb.state === "speaking" || orb.attention)
            loops: Animation.Infinite
            NumberAnimation { to: 1.12; duration: 700; easing.type: Easing.InOutSine }
            NumberAnimation { to: 0.94; duration: 700; easing.type: Easing.InOutSine }
        }
    }
    Rectangle {  // the orb
        anchors.centerIn: parent
        width: parent.width * 0.7; height: width; radius: width / 2
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.lighter(orb.tint, 1.45) }
            GradientStop { position: 1.0; color: Qt.darker(orb.tint, 1.25) }
        }
        Behavior on opacity { NumberAnimation { duration: 200 } }
        opacity: orb.connected ? 1 : 0.55
    }
    Rectangle {  // thinking ring
        anchors.centerIn: parent
        visible: orb.thinking
        width: parent.width * 0.92; height: width; radius: width / 2
        color: "transparent"
        border.width: Math.max(1, width * 0.07)
        border.color: Qt.rgba(orb.tint.r, orb.tint.g, orb.tint.b, 0.35)
        Rectangle {
            width: parent.border.width * 1.6; height: width; radius: width / 2
            color: orb.tint
            x: parent.width / 2 - width / 2; y: -width / 4
        }
        RotationAnimation on rotation { running: orb.thinking; from: 0; to: 360; duration: 1100; loops: Animation.Infinite }
    }
}
