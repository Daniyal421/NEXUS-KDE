import QtQuick

// One line of the System panel: label, a thin bar, the value, and a quiet detail underneath.
Item {
    id: m
    required property HudStyle hs
    property string label: ""
    property real value: 0                  // 0..1; < 0 hides the bar
    property string text: "–"
    property string detail: ""
    property color tint: value > 0.9 ? hs.red : value > 0.75 ? hs.amber : hs.accent
    implicitHeight: 52

    Text {
        id: lab
        text: m.label
        color: m.hs.textSecondary
        font.family: m.hs.font; font.pixelSize: 12
    }
    Text {
        anchors.right: parent.right
        anchors.baseline: lab.baseline
        text: m.text
        color: m.hs.textPrimary
        font.family: m.hs.font; font.pixelSize: 13; font.weight: Font.Medium
        font.features: { "tnum": 1 }
    }
    Rectangle {
        y: 24
        width: parent.width; height: 3; radius: 1.5
        color: m.hs.alpha(m.hs.textPrimary, 0.07)
        visible: m.value >= 0
        Rectangle {
            width: Math.max(height, parent.width * Math.min(1, Math.max(0, m.value)))
            height: parent.height; radius: parent.radius
            color: m.tint
        }
    }
    Text {
        y: 33
        text: m.detail
        color: m.hs.textTertiary
        font.family: m.hs.font; font.pixelSize: 11
        font.features: { "tnum": 1 }
    }
}
