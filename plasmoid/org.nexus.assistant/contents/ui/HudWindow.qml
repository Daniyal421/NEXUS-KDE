// The fullscreen HUD (Meta+A): systems on the left, the core in the middle, the chat, agents,
// memory and phone on the right. Esc, the close button or switching away closes it.
import QtQuick
import QtQuick.Window
import QtQuick.Shapes
import QtQuick.Layouts

Window {
    id: win
    required property HudStyle hs
    required property var nx
    signal closeRequested()

    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
    color: "transparent"
    title: nx.name + " HUD"
    onActiveChanged: if (!active && visible) closeRequested()
    function focusChat() { panel.focusInput() }

    property date now: new Date()
    Timer { interval: 1000; running: win.visible; repeat: true; triggeredOnStart: true; onTriggered: win.now = new Date() }
    function pad2(n) { return n < 10 ? "0" + n : "" + n }

    Item {
        id: root
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: win.closeRequested()
        readonly property real m: Math.max(18, width * 0.0146)
        readonly property real colW: Math.min(560, (width - m * 2) * 0.27)

        // ── backdrop ──────────────────────────────────────────────────────
        Rectangle { anchors.fill: parent; color: win.hs.hudBg }
        Shape {
            anchors.fill: parent
            ShapePath {
                strokeColor: "transparent"
                fillGradient: RadialGradient {
                    centerX: root.width / 2; centerY: root.height * 0.46; centerRadius: root.width * 0.62
                    focalX: centerX; focalY: centerY
                    GradientStop { position: 0; color: win.hs.alpha(win.hs.accent, 0.10) }
                    GradientStop { position: 0.55; color: win.hs.alpha(win.hs.accent, 0.025) }
                    GradientStop { position: 1; color: "#80000000" }
                }
                startX: 0; startY: 0
                PathLine { x: root.width; y: 0 }
                PathLine { x: root.width; y: root.height }
                PathLine { x: 0; y: root.height }
                PathLine { x: 0; y: 0 }
            }
        }
        Canvas {
            anchors.fill: parent
            property color c: win.hs.accent
            onCChanged: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d")
                ctx.reset()
                ctx.fillStyle = Qt.rgba(c.r, c.g, c.b, 0.10)
                for (let x = 16; x < width; x += 32)
                    for (let y = 16; y < height; y += 32)
                        ctx.fillRect(x, y, 1.2, 1.2)
                ctx.fillStyle = "rgba(255,255,255,0.018)"
                for (let y = 0; y < height; y += 3) ctx.fillRect(0, y, width, 1)
            }
        }

        // ── top bar ───────────────────────────────────────────────────────
        Item {
            id: topbar
            x: root.m; y: root.m * 0.8
            width: root.width - root.m * 2
            height: 66
            Column {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4
                Row {
                    spacing: 10
                    Rectangle { width: 8; height: 8; radius: 4; anchors.verticalCenter: parent.verticalCenter; color: win.nx.connected ? win.hs.green : win.hs.red }
                    Text {
                        text: win.nx.name.toUpperCase() + "  //  " + (win.nx.connected ? "ONLINE" : "OFFLINE")
                        color: win.hs.hudText
                        font.family: win.hs.font; font.pixelSize: 15; font.weight: Font.Bold; font.letterSpacing: win.hs.wide
                    }
                }
                Text {
                    text: "MODEL " + (win.nx.model || "--").toUpperCase() + "   ·   VOICE " + win.nx.voice.toUpperCase()
                          + "   ·   MODE " + (win.nx.mode || "normal").toUpperCase()
                    color: win.hs.hudDim
                    font.family: win.hs.font; font.pixelSize: 10; font.letterSpacing: 1.6
                }
            }
            Column {
                anchors.centerIn: parent
                spacing: 2
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: win.pad2(win.now.getHours()) + ":" + win.pad2(win.now.getMinutes())
                    color: win.hs.hudText
                    font.family: win.hs.font; font.pixelSize: 38; font.weight: Font.Light
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatDate(win.now, "dddd d MMMM yyyy").toUpperCase()
                    color: win.hs.hudDim
                    font.family: win.hs.font; font.pixelSize: 10; font.letterSpacing: win.hs.wide
                }
            }
            HudButton {
                hs: win.hs
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                label: "✕  ESC"
                onClicked: win.closeRequested()
            }
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width; height: 1
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: win.hs.alpha(win.hs.accent, 0.04) }
                    GradientStop { position: 0.5; color: win.hs.alpha(win.hs.accent, 0.55) }
                    GradientStop { position: 1; color: win.hs.alpha(win.hs.accent, 0.04) }
                }
            }
        }

        // ── left: systems + voice ─────────────────────────────────────────
        ColumnLayout {
            id: leftCol
            x: root.m
            y: topbar.y + topbar.height + root.m * 0.8
            width: root.colW
            height: root.height - y - root.m
            spacing: root.m * 0.7
            HudFrame {
                hs: win.hs
                title: "Systems"
                tag: win.nx.sys.uptime_s ? "UP " + Math.floor(win.nx.sys.uptime_s / 3600) + "H" : ""
                Layout.fillWidth: true
                Layout.preferredHeight: 214
                HudSystems { anchors.fill: parent; hs: win.hs; sys: win.nx.sys || ({}) }
            }
            HudFrame {
                hs: win.hs
                title: "Agents"
                tag: (win.nx.agents || []).filter(a => a.state === "running").length + " ACTIVE"
                Layout.fillWidth: true
                Layout.fillHeight: true
                AgentsView { anchors.fill: parent; nexus: win.nx }
            }
        }

        // ── right: the conversation, memory and phone (the popup's content) ──
        HudFrame {
            id: rightCol
            hs: win.hs
            x: root.width - root.m - width
            y: leftCol.y
            width: root.colW
            height: leftCol.height
            title: "Comms"
            tag: win.nx.messages.count + " MSG"
            FullView { id: panel; anchors.fill: parent; nexus: win.nx }
        }

        // ── centre: the core ──────────────────────────────────────────────
        HudCore {
            hs: win.hs
            nx: win.nx
            x: leftCol.x + root.colW + root.m
            width: rightCol.x - x - root.m
            y: leftCol.y + Math.max(0, leftCol.height * 0.06)
            height: leftCol.height
            coreSize: Math.min(width * 0.92, height * 0.6)
        }
    }
}
