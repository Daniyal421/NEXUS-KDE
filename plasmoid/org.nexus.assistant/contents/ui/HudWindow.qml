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
    function uptime(s) {
        if (!s) return ""
        const h = Math.floor(s / 3600), mi = Math.floor((s % 3600) / 60)
        return "up " + (h > 0 ? h + " h " + mi + " min" : mi + " min")
    }

    Item {
        id: root
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: win.closeRequested()
        readonly property real m: Math.max(24, width * 0.02)
        readonly property real colW: Math.min(480, (width - m * 2) * 0.26)

        // ── backdrop: the Plasma wallpaper, frosted ──────────────────────────
        HudBackdrop { id: frosted; anchors.fill: parent; hs: win.hs }
        Shape {                                  // the core's light on the glass behind it
            anchors.fill: parent
            ShapePath {
                strokeColor: "transparent"
                fillGradient: RadialGradient {
                    centerX: root.width / 2; centerY: core.y + core.coreSize / 2; centerRadius: root.height * 0.45
                    focalX: centerX; focalY: centerY
                    GradientStop { position: 0; color: win.hs.alpha(core.reactor.tint, 0.16) }
                    GradientStop { position: 1; color: "transparent" }
                }
                startX: 0; startY: 0
                PathLine { x: root.width; y: 0 }
                PathLine { x: root.width; y: root.height }
                PathLine { x: 0; y: root.height }
                PathLine { x: 0; y: 0 }
            }
        }

        // ── top bar ───────────────────────────────────────────────────────
        Item {
            id: topbar
            x: root.m; y: root.m * 0.75
            width: root.width - root.m * 2
            height: 64
            Column {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                Row {
                    spacing: 8
                    Rectangle { width: 7; height: 7; radius: 3.5; anchors.verticalCenter: parent.verticalCenter; color: win.nx.connected ? win.hs.green : win.hs.textTertiary }
                    Text {
                        text: win.nx.name
                        color: win.hs.textPrimary
                        font.family: win.hs.font; font.pixelSize: 14; font.weight: Font.DemiBold; font.letterSpacing: 2.2
                    }
                }
                Text {
                    text: [win.nx.model || "", win.nx.voice !== "off" ? "voice on" : "voice off",
                           win.nx.mode && win.nx.mode !== "normal" ? win.nx.mode + " mode" : ""].filter(x => x).join("  ·  ")
                    color: win.hs.textTertiary
                    font.family: win.hs.font; font.pixelSize: 12; font.weight: Font.Medium
                }
            }
            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 20
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Text {
                        anchors.right: parent.right
                        text: win.pad2(win.now.getHours()) + ":" + win.pad2(win.now.getMinutes())
                        color: win.hs.textPrimary
                        font.family: win.hs.font; font.pixelSize: 40; font.weight: Font.Light; font.letterSpacing: -1.4
                        font.features: { "tnum": 1 }
                    }
                    Text {
                        anchors.right: parent.right
                        text: Qt.formatDate(win.now, "dddd, d MMMM")
                        color: win.hs.textTertiary
                        font.family: win.hs.font; font.pixelSize: 13; font.weight: Font.Medium
                    }
                }
                HudButton {
                    hs: win.hs
                    anchors.verticalCenter: parent.verticalCenter
                    iconName: "window-close-symbolic"
                    tip: "Close (Esc)"
                    onClicked: win.closeRequested()
                }
            }
        }

        // ── left: system + agents ─────────────────────────────────────────
        ColumnLayout {
            id: leftCol
            x: root.m
            y: topbar.y + topbar.height + root.m * 0.6
            width: root.colW
            height: root.height - y - root.m
            spacing: 16
            HudFrame {
                hs: win.hs
                backdrop: frosted.glass
                title: "System"
                tag: win.uptime(win.nx.sys.uptime_s)
                Layout.fillWidth: true
                Layout.preferredHeight: headerH + 8 + sysView.preferredHeight + 18
                HudSystems { id: sysView; anchors.fill: parent; hs: win.hs; sys: win.nx.sys || ({}) }
            }
            HudFrame {
                hs: win.hs
                backdrop: frosted.glass
                title: "Agents"
                tag: { const n = (win.nx.agents || []).filter(a => a.state === "running").length; return n ? n + " running" : "" }
                Layout.fillWidth: true
                Layout.fillHeight: true
                AgentsView { anchors.fill: parent; nexus: win.nx }
            }
        }

        // ── right: the conversation, memory and phone (the popup's content) ──
        HudFrame {
            id: rightCol
            hs: win.hs
            backdrop: frosted.glass
            x: root.width - root.m - width
            y: leftCol.y
            width: root.colW
            height: leftCol.height
            pad: 12
            line: win.nx.approval !== null ? win.hs.alpha(win.hs.amber, 0.55) : win.hs.glassEdge
            FullView { id: panel; anchors.fill: parent; nexus: win.nx }
        }

        // ── centre: the core ──────────────────────────────────────────────
        HudCore {
            id: core
            hs: win.hs
            nx: win.nx
            x: leftCol.x + root.colW + root.m
            width: rightCol.x - x - root.m
            y: leftCol.y + Math.max(0, leftCol.height * 0.38 - coreSize / 2)
            height: leftCol.height
            coreSize: Math.min(width * 0.7, height * 0.5, 460)
        }
    }
}
