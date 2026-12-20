// NEXUS for KDE Plasma: an orb in the panel that opens the chat. Keyboard shortcuts
// (Meta+A, Meta+Space, …) go through `nexus --toggle` etc.; the daemon broadcasts them here.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    readonly property Bridge nexus: Bridge {}

    toolTipMainText: "NEXUS"
    toolTipSubText: nexus.approval ? i18n("Waiting for your approval") : nexus.stateText
    Plasmoid.status: nexus.approval ? PlasmaCore.Types.NeedsAttentionStatus
                   : nexus.busy ? PlasmaCore.Types.ActiveStatus
                   : PlasmaCore.Types.PassiveStatus
    hideOnWindowDeactivate: nexus.approval === null   // an open question stays on screen
    switchWidth: Kirigami.Units.gridUnit * 16
    switchHeight: Kirigami.Units.gridUnit * 18

    compactRepresentation: MouseArea {
        Layout.minimumWidth: Kirigami.Units.iconSizes.small
        Layout.minimumHeight: Kirigami.Units.iconSizes.small
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: mouse => {
            if (mouse.button === Qt.MiddleButton) root.nexus.send({ cmd: "activate" })   // middle-click: talk
            else root.expanded = !root.expanded
        }
        Orb {
            anchors.fill: parent
            anchors.margins: Math.round(parent.height * 0.08)
            state: root.nexus.state
            connected: root.nexus.connected
            attention: root.nexus.approval !== null
        }
    }

    fullRepresentation: FullView {
        id: fullView
        nexus: root.nexus
    }

    onExpandedChanged: if (expanded && fullRepresentationItem) Qt.callLater(fullRepresentationItem.focusInput)

    Connections {
        target: root.nexus
        function onControl(command) {
            if (command === "toggle") root.expanded = !root.expanded
            else if (command === "hide") root.expanded = false
            else if (["show", "expand", "listen"].indexOf(command) >= 0) root.expanded = true
        }
    }

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("New conversation")
            icon.name: "list-add"
            enabled: root.nexus.connected
            onTriggered: root.nexus.send({ cmd: "new" })
        },
        PlasmaCore.Action {
            text: root.nexus.mode === "cute" ? i18n("Switch to normal mode") : i18n("Switch to cute mode")
            icon.name: "face-smile"
            enabled: root.nexus.connected
            onTriggered: root.nexus.send({ cmd: "mode", name: "toggle" })
        },
        PlasmaCore.Action {
            text: i18n("Open NEXUS settings file")
            icon.name: "document-edit"
            enabled: root.nexus.connected
            onTriggered: root.nexus.send({ cmd: "config" })
        },
        PlasmaCore.Action {
            text: i18n("Start NEXUS")
            icon.name: "media-playback-start"
            visible: !root.nexus.connected
            onTriggered: root.nexus.startNexus()
        }
    ]
}
