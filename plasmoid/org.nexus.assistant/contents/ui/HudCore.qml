// The middle of the HUD: the core, what NEXUS is doing, a greeting at start-up and (when the HUD
// takes clicks) the controls. Used by the fullscreen HUD and by the see-through wake-word overlay.
import QtQuick

Item {
    id: hc
    required property HudStyle hs
    required property var nx
    property bool interactive: true
    property real boot: 1
    property bool booting: false
    property real coreSize: Math.min(width, height * 0.66)
    readonly property alias reactor: reactor

    Reactor {
        id: reactor
        hs: hc.hs
        nx: hc.nx
        boot: hc.boot
        width: hc.coreSize
        height: width
        anchors.horizontalCenter: parent.horizontalCenter
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: reactor.bottom
        anchors.topMargin: 36
        width: Math.min(hc.width * 0.86, 620)
        spacing: 14
        opacity: hc.boot

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            readonly property int hour: new Date().getHours()
            text: hc.booting ? (hour < 12 ? "Good morning" : hour < 18 ? "Good afternoon" : "Good evening")
                : ({ idle: "Ready", listening: "Listening", thinking: "Thinking", speaking: "Speaking",
                     approval: "Needs your approval", error: "Something went wrong", offline: "Not running" })[reactor.st]
            color: reactor.st === "approval" ? hc.hs.amber : reactor.st === "error" ? hc.hs.red : hc.hs.textPrimary
            font.family: hc.hs.font; font.pixelSize: 30; font.weight: Font.DemiBold; font.letterSpacing: -0.7
        }
        Text {                                   // what was heard, the live step, or the reply as it streams
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            maximumLineCount: 3
            elide: Text.ElideRight
            readonly property string caption: hc.booting ? hc.nx.name + " is ready. Say \u201C" + hc.nx.name.toLowerCase() + "\u201D or press Meta+A."
                : hc.nx.approval !== null ? "Allow or deny it in the panel, or just say yes or no."
                : hc.nx.listening && hc.nx.heard !== "" ? "\u201C" + hc.nx.heard + "\u201D"
                : hc.nx.streaming !== "" ? hc.nx.streaming
                : hc.nx.working ? (hc.nx.detail || "Working on it\u2026")
                : hc.nx.caption !== "" ? hc.nx.caption
                : hc.nx.connected ? "Say \u201C" + hc.nx.name.toLowerCase() + "\u201D or type a message."
                : "NEXUS isn\u2019t running"
            text: caption.length > 240 ? "\u2026" + caption.slice(caption.length - 240) : caption
            textFormat: Text.PlainText
            color: hc.hs.textSecondary
            font.family: hc.hs.font; font.pixelSize: 15; font.weight: Font.Normal
            lineHeight: 1.4
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 12
            topPadding: 6
            visible: hc.interactive && !hc.booting
            HudButton {
                hs: hc.hs
                iconName: hc.nx.voice !== "off" ? "audio-input-microphone-symbolic" : "microphone-sensitivity-muted-symbolic"
                tip: hc.nx.voice !== "off" ? "Microphone on" : "Microphone off"
                lit: hc.nx.voice !== "off"
                onClicked: hc.nx.send({ cmd: "voice", enabled: hc.nx.voice === "off" })
            }
            HudButton { hs: hc.hs; iconName: "dialog-messages-symbolic"; tip: "Talk now"; onClicked: hc.nx.send({ cmd: "activate" }) }
            HudButton {
                hs: hc.hs
                visible: hc.nx.busy
                iconName: "media-playback-stop-symbolic"; tip: "Stop"; danger: true
                onClicked: hc.nx.send({ cmd: "cancel" })
            }
            HudButton {
                hs: hc.hs
                visible: hc.nx.cuteEnabled
                iconName: "emblem-favorite-symbolic"
                tip: (hc.nx.mode || "normal") === "cute" ? "Cute mode" : "Normal mode"
                lit: hc.nx.mode === "cute"
                onClicked: hc.nx.send({ cmd: "mode", name: "toggle" })
            }
            HudButton { hs: hc.hs; iconName: "list-add-symbolic"; tip: "New conversation"; onClicked: hc.nx.send({ cmd: "new" }) }
        }
    }
}
