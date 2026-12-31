// Phone: Away mode, pairing the NEXUS phone app (QR code), and the phones that can reach NEXUS.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami

QQC2.ScrollView {
    id: view
    required property var nexus
    readonly property var away: nexus.away || ({ on: false })
    readonly property var remote: nexus.remote || ({ running: false, devices: [] })
    property int secsLeft: 0
    readonly property var pairing: nexus.remotePair
    onPairingChanged: if (pairing) secsLeft = pairing.seconds || 300
    QQC2.ScrollBar.horizontal.policy: QQC2.ScrollBar.AlwaysOff

    Timer {
        interval: 1000; repeat: true; running: view.pairing !== null && view.secsLeft > 0
        onTriggered: { view.secsLeft -= 1; if (view.secsLeft <= 0) view.nexus.remotePair = null }
    }
    function ago(ms) {
        if (!ms) return i18n("never")
        const m = Math.round((Date.now() - ms) / 60000)
        return m < 1 ? i18n("just now") : m < 60 ? i18n("%1 min ago", m) : m < 1440 ? i18n("%1 h ago", Math.round(m / 60)) : i18n("%1 d ago", Math.round(m / 1440))
    }

    ColumnLayout {
        width: view.availableWidth
        spacing: Kirigami.Units.largeSpacing

        // ── Away mode ──
        Kirigami.AbstractCard {
            Layout.fillWidth: true
            contentItem: ColumnLayout {
                spacing: Kirigami.Units.smallSpacing
                RowLayout {
                    Kirigami.Icon { source: "system-suspend-hibernate"; implicitWidth: Kirigami.Units.iconSizes.medium; implicitHeight: implicitWidth }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        Kirigami.Heading { level: 4; text: i18n("Away mode") }
                        PlasmaComponents.Label {
                            Layout.fillWidth: true; wrapMode: Text.Wrap; opacity: 0.75
                            text: view.away.on
                                  ? i18n("On since %1", new Date(view.away.since).toTimeString().slice(0, 5)) + (view.away.agentsRunning ? " · " + i18np("1 agent working", "%1 agents working", view.away.agentsRunning) : "")
                                  : i18n("Minimum power. %1 and agents keep running for your phone. Unlock to come back.", view.nexus.name)
                        }
                    }
                    PlasmaComponents.Switch { checked: view.away.on; onToggled: view.nexus.send({ cmd: "away", on: checked }) }
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing
                    visible: view.away.on
                    Repeater {
                        model: view.away.steps || []
                        PlasmaComponents.Label {
                            text: modelData
                            font: Kirigami.Theme.smallFont
                            padding: 4
                            background: Rectangle { radius: 8; color: Kirigami.Theme.alternateBackgroundColor }
                        }
                    }
                }
            }
        }

        // ── the phone app ──
        Kirigami.AbstractCard {
            Layout.fillWidth: true
            contentItem: ColumnLayout {
                spacing: Kirigami.Units.smallSpacing
                RowLayout {
                    Kirigami.Icon { source: "smartphone"; implicitWidth: Kirigami.Units.iconSizes.medium; implicitHeight: implicitWidth }
                    Kirigami.Heading { level: 4; text: i18n("Phone app"); Layout.fillWidth: true }
                    PlasmaComponents.Label { text: view.remote.running ? (view.remote.listen === "lan" ? "LAN" : "Tailscale") : i18n("off"); opacity: 0.7 }
                }
                PlasmaComponents.Label {
                    Layout.fillWidth: true; wrapMode: Text.Wrap; opacity: 0.8
                    visible: !view.remote.running
                    text: i18n("Chat, talk, run agents and add to memory from your iPhone, over your own private network. Run “nexus --setup-phone” in a terminal (it asks before changing anything), then restart NEXUS.")
                }
                PlasmaComponents.Label {
                    Layout.fillWidth: true; wrapMode: Text.Wrap; opacity: 0.7
                    visible: view.remote.running
                    text: (view.remote.url || "") + "\n" + i18n("On the iPhone: open it in Safari → Share → Add to Home Screen.")
                }
                PlasmaComponents.Button {
                    visible: view.remote.running && view.pairing === null
                    icon.name: "list-add"
                    text: i18n("Pair a phone")
                    onClicked: view.nexus.send({ cmd: "remote", action: "pair" })
                }
                ColumnLayout {
                    visible: view.pairing !== null
                    Layout.alignment: Qt.AlignHCenter
                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        visible: view.pairing !== null && view.pairing.qr !== ""
                        implicitWidth: 180; implicitHeight: 180; radius: 12; color: "white"
                        Image { anchors.centerIn: parent; width: 164; height: 164; smooth: false; source: view.pairing ? view.pairing.qr : ""; fillMode: Image.PreserveAspectFit }
                    }
                    Kirigami.Heading { Layout.alignment: Qt.AlignHCenter; level: 2; text: view.pairing ? view.pairing.code : ""; font.letterSpacing: 3 }
                    PlasmaComponents.Label {
                        Layout.alignment: Qt.AlignHCenter; horizontalAlignment: Text.AlignHCenter; opacity: 0.7
                        text: i18n("Scan with the iPhone camera, or type the code in the NEXUS app.\nWorks once · %1 left", Math.floor(view.secsLeft / 60) + ":" + String(view.secsLeft % 60).padStart(2, "0"))
                    }
                    PlasmaComponents.Button { Layout.alignment: Qt.AlignHCenter; text: i18n("Cancel"); onClicked: view.nexus.remotePair = null }
                }
            }
        }

        // ── paired phones ──
        Kirigami.AbstractCard {
            Layout.fillWidth: true
            visible: (view.remote.devices || []).length > 0
            contentItem: ColumnLayout {
                Kirigami.Heading { level: 5; text: i18n("Paired phones") }
                Repeater {
                    model: view.remote.devices || []
                    RowLayout {
                        Layout.fillWidth: true
                        readonly property bool online: (view.remote.connected || []).indexOf(modelData.id) >= 0
                        Kirigami.Icon { source: parent.online ? "network-connect" : "network-disconnect"; implicitWidth: Kirigami.Units.iconSizes.small; implicitHeight: implicitWidth }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            PlasmaComponents.Label { text: modelData.name }
                            PlasmaComponents.Label {
                                font: Kirigami.Theme.smallFont; opacity: 0.7
                                text: (parent.parent.online ? i18n("connected") : i18n("last seen %1", view.ago(modelData.lastSeen)))
                            }
                        }
                        PlasmaComponents.CheckBox {
                            text: i18n("Can approve")
                            checked: modelData.canApprove
                            onToggled: view.nexus.send({ cmd: "remote", action: "approvals", id: modelData.id, on: checked })
                        }
                        PlasmaComponents.ToolButton {
                            icon.name: "edit-delete"
                            PlasmaComponents.ToolTip { text: i18n("Unpair") }
                            onClicked: view.nexus.send({ cmd: "remote", action: "revoke", id: modelData.id })
                        }
                    }
                }
                PlasmaComponents.Label {
                    Layout.fillWidth: true; wrapMode: Text.Wrap; opacity: 0.6; font: Kirigami.Theme.smallFont
                    text: i18n("Approvals from a phone are logged. Unpairing disconnects the phone at once.")
                }
            }
        }
    }
}
