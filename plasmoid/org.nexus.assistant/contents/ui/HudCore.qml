// The middle of the HUD: the core, what NEXUS is doing, the start-up readout and (when the HUD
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
        anchors.topMargin: 14
        width: Math.min(hc.width, 760)
        spacing: 10
        opacity: hc.boot

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: hc.booting ? "SYSTEMS ONLINE"
                : ({ idle: "STANDING BY", listening: "LISTENING", thinking: "PROCESSING", speaking: "SPEAKING",
                     approval: "AWAITING AUTHORISATION", error: "FAULT", offline: "OFFLINE" })[reactor.st]
            color: reactor.tint
            font.family: hc.hs.font; font.pixelSize: 20; font.weight: Font.Bold; font.letterSpacing: hc.hs.wide * 2.2
        }
        Text {                                   // what was heard, the live step, or the reply as it streams
            visible: !hc.booting
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            maximumLineCount: 3
            elide: Text.ElideRight
            readonly property string caption: hc.nx.listening && hc.nx.heard !== "" ? "\u201C" + hc.nx.heard + "\u201D"
                : hc.nx.streaming !== "" ? hc.nx.streaming
                : hc.nx.working ? (hc.nx.detail || "Working\u2026")
                : hc.nx.caption !== "" ? hc.nx.caption
                : hc.nx.connected ? "Say \u201C" + hc.nx.name.toLowerCase() + "\u201D or type"
                : "NEXUS isn\u2019t running"
            text: caption.length > 220 ? "\u2026" + caption.slice(caption.length - 220) : caption
            textFormat: Text.PlainText
            color: hc.hs.hudText
            opacity: 0.86
            font.family: hc.hs.font; font.pixelSize: 14
            lineHeight: 1.25
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 10
            visible: hc.interactive && !hc.booting
            HudButton {
                hs: hc.hs
                label: hc.nx.voice !== "off" ? "MIC ON" : "MIC OFF"
                lit: hc.nx.voice !== "off"
                onClicked: hc.nx.send({ cmd: "voice", enabled: hc.nx.voice === "off" })
            }
            HudButton { hs: hc.hs; label: "TALK"; onClicked: hc.nx.send({ cmd: "activate" }) }
            HudButton {
                hs: hc.hs
                visible: hc.nx.busy
                label: "STOP"; danger: true
                onClicked: hc.nx.send({ cmd: "cancel" })
            }
            HudButton {
                hs: hc.hs
                visible: hc.nx.cuteEnabled
                label: (hc.nx.mode || "normal").toUpperCase()
                onClicked: hc.nx.send({ cmd: "mode", name: "toggle" })
            }
            HudButton { hs: hc.hs; label: "NEW"; onClicked: hc.nx.send({ cmd: "new" }) }
        }

        Column {                                 // the start-up readout
            visible: hc.booting
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 5
            Repeater {
                model: [["CORE", "ONLINE"], ["VOICE", hc.nx.voice !== "off" ? "LISTENING" : "STANDBY"],
                        ["MODEL", (hc.nx.model || "--").toUpperCase()], ["MEMORY", (hc.nx.library || []).length + " ITEMS"],
                        ["AGENTS", (hc.nx.agents || []).filter(a => a.state === "running").length + " ACTIVE"],
                        ["LINK", hc.nx.remote && hc.nx.remote.running ? "TAILNET" : "LOCAL"]]
                Text {
                    required property var modelData
                    required property int index
                    opacity: hc.boot > index / 7 ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 120 } }
                    text: (modelData[0] + " ").padEnd(14, ".") + " " + modelData[1]
                    color: index === 0 ? hc.hs.accent : hc.hs.hudText
                    font.family: hc.hs.font; font.pixelSize: 12; font.letterSpacing: 1.5
                }
            }
        }
    }
}
