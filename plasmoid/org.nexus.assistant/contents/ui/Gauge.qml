import QtQuick
import QtQuick.Shapes

// A radial gauge for the telemetry ring: 270° track, accent arc, value in the middle.
Item {
    required property HudStyle hs
    id: g

    property real value: 0                  // 0..1
    property string label: ""
    property string text: ""
    property string sub: ""
    property color tint: value > 0.9 ? hs.red : value > 0.75 ? hs.amber : hs.accent
    property real shown: 0
    implicitWidth: 92
    implicitHeight: 92

    // Small telemetry changes snap; only big jumps ease. Animating the sweep re-tessellates the
    // arc every frame, and with an update every 1.5 s the HUD was redrawing at 144 Hz half the time.
    onValueChanged: {
        const v = Math.max(0.0001, Math.min(1, value));
        if (Math.abs(v - shown) < 0.08 || hs.motion < 0.5) { ease.stop(); shown = v; }
        else { ease.to = v; ease.restart(); }
    }
    Component.onCompleted: shown = Math.max(0.0001, Math.min(1, value))
    NumberAnimation { id: ease; target: g; property: "shown"; duration: 260; easing.type: Easing.OutCubic }

    readonly property real r: Math.min(width, height) / 2 - 5

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: hs.hudLineSoft
            strokeWidth: 4
            fillColor: "transparent"
            capStyle: ShapePath.FlatCap
            PathAngleArc { centerX: g.width / 2; centerY: g.height / 2; radiusX: g.r; radiusY: g.r; startAngle: 135; sweepAngle: 270 }
        }
        ShapePath {
            strokeColor: g.tint
            strokeWidth: 4
            fillColor: "transparent"
            capStyle: ShapePath.FlatCap
            PathAngleArc { centerX: g.width / 2; centerY: g.height / 2; radiusX: g.r; radiusY: g.r; startAngle: 135; sweepAngle: 270 * g.shown }
        }
        // fine inner scale
        ShapePath {
            strokeColor: hs.alpha(g.tint, 0.3)
            strokeWidth: 1
            fillColor: "transparent"
            strokeStyle: ShapePath.DashLine
            dashPattern: [1, 3]
            PathAngleArc { centerX: g.width / 2; centerY: g.height / 2; radiusX: g.r - 8; radiusY: g.r - 8; startAngle: 135; sweepAngle: 270 }
        }
    }

    Column {
        anchors.centerIn: parent
        spacing: 0
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: g.text
            color: hs.hudText
            font.family: hs.font
            font.pixelSize: 17
            font.weight: Font.Bold
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: g.label
            color: g.tint
            font.family: hs.font
            font.pixelSize: 9
            font.weight: Font.Bold
            font.letterSpacing: hs.wide
        }
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: -2
        text: g.sub
        color: hs.hudDim
        font.family: hs.font
        font.pixelSize: 9
    }
}
