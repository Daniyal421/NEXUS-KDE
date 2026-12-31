// NEXUS for KDE Plasma: an orb in the panel that opens the chat. Keyboard shortcuts
// (Meta+A, Meta+Space, …) go through `nexus --toggle` etc.; the daemon broadcasts them here.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents

PlasmoidItem {
    id: root

    readonly property Bridge nexus: Bridge {}

    toolTipMainText: nexus.name
    toolTipSubText: nexus.approval ? i18n("Waiting for your approval") : nexus.stateText
    Plasmoid.status: nexus.approval ? PlasmaCore.Types.NeedsAttentionStatus
                   : nexus.busy ? PlasmaCore.Types.ActiveStatus
                   : PlasmaCore.Types.PassiveStatus
    hideOnWindowDeactivate: nexus.approval === null   // an open question stays on screen
    switchWidth: Kirigami.Units.gridUnit * 16
    switchHeight: Kirigami.Units.gridUnit * 18

    compactRepresentation: MouseArea {
        id: compact
        readonly property bool horizontal: Plasmoid.formFactor !== PlasmaCore.Types.Vertical
        readonly property bool captionOn: Plasmoid.configuration.showCaptions && horizontal
                                          && !root.expanded && root.nexus.caption.length > 0
        // keep the last text while the caption shrinks away
        property string shownText: ""
        property string shownRole: ""

        Layout.minimumWidth: horizontal ? height + captionArea.width : Kirigami.Units.iconSizes.small
        Layout.preferredWidth: Layout.minimumWidth
        Layout.maximumWidth: horizontal ? Layout.minimumWidth : -1
        Layout.minimumHeight: Kirigami.Units.iconSizes.small
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: mouse => {
            if (mouse.button === Qt.MiddleButton) root.nexus.send({ cmd: "activate" })   // middle-click: talk
            else root.expanded = !root.expanded
        }

        Connections {
            target: root.nexus
            function onCaptionChanged() {
                if (!root.nexus.caption) return
                compact.shownRole = root.nexus.captionRole
                // one line in the panel: no Markdown symbols, no line breaks
                compact.shownText = root.nexus.caption.replace(/[*_`#>]+/g, "").replace(/\s+/g, " ").trim()
            }
        }

        Orb {
            id: orb
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: compact.horizontal ? height : parent.width
            anchors.margins: Math.round(Math.min(parent.height, parent.width) * 0.08)
            state: root.nexus.state
            connected: root.nexus.connected
            attention: root.nexus.approval !== null
        }

        Item {
            id: captionArea
            anchors.left: orb.right
            anchors.leftMargin: width > 0 ? Kirigami.Units.smallSpacing : 0
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            clip: true
            // the width it settles at (the real width animates towards it)
            readonly property real target: Math.min(caption.implicitWidth + Kirigami.Units.smallSpacing,
                                                    Kirigami.Units.gridUnit * Plasmoid.configuration.captionWidth)
            width: compact.captionOn ? target : 0
            Behavior on width { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic } }

            // too long to fit: while it's still being written (or it's you talking) show the newest
            // words; a finished reply scrolls through at reading speed
            readonly property real overflow: Math.max(0, caption.implicitWidth - target + Kirigami.Units.smallSpacing)
            readonly property bool tail: compact.shownRole === "user" || root.nexus.streaming.length > 0
            property real scroll: 0

            PlasmaComponents.Label {
                id: caption
                anchors.verticalCenter: parent.verticalCenter
                x: captionArea.tail ? -captionArea.overflow : captionArea.scroll
                text: compact.shownRole === "user" ? "\u201C" + compact.shownText + "\u201D" : compact.shownText
                textFormat: Text.PlainText
                wrapMode: Text.NoWrap
                font.italic: compact.shownRole === "user"
                opacity: compact.shownRole === "user" ? 0.75 : 1
            }

            SequentialAnimation {
                id: marquee
                PauseAnimation { duration: 1500 }
                NumberAnimation {
                    target: captionArea; property: "scroll"; to: -captionArea.overflow
                    duration: captionArea.overflow / (Kirigami.Units.gridUnit * 5) * 1000   // about speaking pace
                }
                PauseAnimation { duration: 1500 }   // let the last words sit for a moment
            }
            Binding { target: root.nexus; property: "captionPinned"; value: marquee.running && compact.captionOn }
            function restartMarquee() {
                marquee.stop()
                scroll = 0
                if (!tail && overflow > 0) marquee.start()
            }
            onTailChanged: restartMarquee()
            Connections { target: caption; function onTextChanged() { if (!captionArea.tail) Qt.callLater(captionArea.restartMarquee) } }
        }
    }

    fullRepresentation: FullView {
        id: fullView
        nexus: root.nexus
    }

    onExpandedChanged: if (root.expanded && fullRepresentationItem) Qt.callLater(fullRepresentationItem.focusInput)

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
            visible: root.nexus.cuteEnabled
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
