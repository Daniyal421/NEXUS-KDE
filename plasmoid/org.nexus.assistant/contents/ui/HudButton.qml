import QtQuick

Rectangle {
    id: btn
    required property HudStyle hs
    property string label: ""
    property bool lit: false
    property bool danger: false
    signal clicked()
    readonly property color c: danger ? hs.red : hs.accent
    width: txt.implicitWidth + 24
    height: 32
    color: mouse.pressed ? hs.alpha(c, 0.3) : mouse.containsMouse || lit ? hs.alpha(c, 0.14) : hs.alpha(c, 0.04)
    border.width: 1
    border.color: mouse.containsMouse || lit ? c : hs.alpha(c, 0.4)
    Text {
        id: txt
        anchors.centerIn: parent
        text: btn.label
        color: btn.hs.hudText
        font.family: btn.hs.font; font.pixelSize: 10; font.weight: Font.Bold; font.letterSpacing: 1.6
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
    }
}
