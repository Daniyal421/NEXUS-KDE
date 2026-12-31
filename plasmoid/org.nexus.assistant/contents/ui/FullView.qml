// The popup: header with status and quick buttons, the conversation, approvals, and the input.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami

PlasmaExtras.Representation {
    id: full
    required property var nexus

    Layout.minimumWidth: Kirigami.Units.gridUnit * 18
    Layout.minimumHeight: Kirigami.Units.gridUnit * 20
    Layout.preferredWidth: Kirigami.Units.gridUnit * 24
    Layout.preferredHeight: Kirigami.Units.gridUnit * 32
    collapseMarginsHint: true

    function focusInput() { input.forceActiveFocus() }

    header: PlasmaExtras.PlasmoidHeading {
        RowLayout {
            anchors.fill: parent
            spacing: Kirigami.Units.smallSpacing
            Orb {
                Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                Layout.preferredHeight: Kirigami.Units.iconSizes.medium
                state: full.nexus.state
                connected: full.nexus.connected
                attention: full.nexus.approval !== null
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                PlasmaExtras.Heading {
                    level: 4
                    text: full.nexus.name.toUpperCase()
                }
                PlasmaComponents.Label {
                    Layout.fillWidth: true
                    text: full.nexus.heard ? "“" + full.nexus.heard + "”" : full.nexus.stateText
                    elide: Text.ElideRight
                    opacity: 0.7
                    font: Kirigami.Theme.smallFont
                }
            }
            PlasmaComponents.ToolButton {
                visible: full.nexus.connected && full.nexus.cuteEnabled
                icon.name: full.nexus.mode === "cute" ? "face-smile-big" : "face-plain"
                onClicked: full.nexus.send({ cmd: "mode", name: "toggle" })
                PlasmaComponents.ToolTip { text: full.nexus.mode === "cute" ? i18n("Cute mode (click for normal)") : i18n("Normal mode (click for cute)") }
            }
            PlasmaComponents.ToolButton {
                visible: full.nexus.connected
                icon.name: full.nexus.state === "listening" ? "media-playback-stop" : "audio-input-microphone"
                onClicked: full.nexus.send({ cmd: full.nexus.state === "listening" ? "cancel" : "activate" })
                PlasmaComponents.ToolTip { text: full.nexus.state === "listening" ? i18n("Stop listening") : i18n("Talk to %1", full.nexus.name) }
            }
            PlasmaComponents.ToolButton {
                visible: full.nexus.connected
                icon.name: "list-add"
                onClicked: full.nexus.send({ cmd: "new" })
                PlasmaComponents.ToolTip { text: i18n("New conversation") }
            }
        }
    }

    contentItem: ColumnLayout {
        spacing: Kirigami.Units.smallSpacing

        PlasmaComponents.TabBar {
            id: tabs
            Layout.fillWidth: true
            visible: full.nexus.connected
            PlasmaComponents.TabButton { text: i18n("Chat"); icon.name: "dialog-messages" }
            PlasmaComponents.TabButton {
                text: full.nexus.activeAgent ? i18n("Agents •") : i18n("Agents")
                icon.name: "system-run"
            }
            PlasmaComponents.TabButton { text: i18n("Memory"); icon.name: "folder-documents" }
            PlasmaComponents.TabButton { text: full.nexus.away.on ? i18n("Phone •") : i18n("Phone"); icon.name: "smartphone" }
        }

        PlasmaExtras.PlaceholderMessage {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: !full.nexus.connected
            iconName: full.nexus.starting ? "view-refresh" : "network-disconnect"
            text: full.nexus.starting ? i18n("Starting NEXUS…") : i18n("NEXUS isn't running")
            explanation: full.nexus.starting ? i18n("The first start loads the language model; give it a moment.")
                                             : i18n("Start it here, or run “nexus --diagnose” in a terminal to see what's missing.")
            helpfulAction: QQC2.Action {
                enabled: !full.nexus.starting
                icon.name: "media-playback-start"
                text: i18n("Start NEXUS")
                onTriggered: full.nexus.startNexus()
            }
        }

        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: full.nexus.connected
            currentIndex: tabs.currentIndex

        ColumnLayout {  // chat
        PlasmaExtras.PlaceholderMessage {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: full.nexus.connected && conversation.count === 0 && !full.nexus.streaming
            iconName: "dialog-messages"
            text: i18n("Hey. What are we doing?")
            explanation: i18n("Type below, press the mic, or say the wake word.")
        }

        PlasmaComponents.ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: full.nexus.connected && (conversation.count > 0 || full.nexus.streaming)
            contentWidth: availableWidth

            ListView {
                id: conversation
                model: full.nexus.messages
                spacing: 0
                clip: true
                delegate: MessageBubble {}
                footer: MessageBubble {  // the reply as it streams in
                    width: conversation.width
                    visible: full.nexus.streaming.length > 0
                    height: visible ? implicitHeight : 0
                    role: "assistant"; kind: "msg"; time: ""
                    text: full.nexus.streaming
                }
                onCountChanged: Qt.callLater(positionViewAtEnd)
                Connections {
                    target: full.nexus
                    function onStreamingChanged() { Qt.callLater(conversation.positionViewAtEnd) }
                }
            }
        }
        }  // chat

        AgentsView { nexus: full.nexus }
        MemoryView { nexus: full.nexus }
        PhoneView { nexus: full.nexus }
        }  // StackLayout

        ApprovalCard {
            assistant: full.nexus.name
            Layout.fillWidth: true
            Layout.leftMargin: Kirigami.Units.smallSpacing
            Layout.rightMargin: Kirigami.Units.smallSpacing
            request: full.nexus.approval
            onAnswered: approved => full.nexus.send({ cmd: "approve", id: request.id, approved: approved })
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.margins: Kirigami.Units.smallSpacing
            enabled: full.nexus.connected
            PlasmaComponents.TextField {
                id: input
                Layout.fillWidth: true
                placeholderText: i18n("Ask %1…", full.nexus.name)
                onAccepted: send()
                function send() {
                    full.nexus.submit(text)
                    text = ""
                }
                Keys.onEscapePressed: full.nexus.send({ cmd: "cancel" })
            }
            PlasmaComponents.ToolButton {
                icon.name: full.nexus.busy ? "process-stop" : "document-send"
                onClicked: full.nexus.busy ? full.nexus.send({ cmd: "cancel" }) : input.send()
                PlasmaComponents.ToolTip { text: full.nexus.busy ? i18n("Stop") : i18n("Send") }
            }
        }
    }
}
