// Agents: give NEXUS a goal; watch its plan and every action, pause or stop it; scheduled goals.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami

PlasmaComponents.ScrollView {
    id: view
    required property var nexus
    property string openId: ""
    readonly property var current: {
        if (openId !== "")
            for (let i = 0; i < nexus.agents.length; i++)
                if (nexus.agents[i].id === openId) return nexus.agents[i]
        return nexus.activeAgent || (nexus.agents.length ? nexus.agents[0] : null)
    }
    contentWidth: availableWidth

    function stateColor(s) {
        if (s === "done") return Kirigami.Theme.positiveTextColor
        if (s === "failed") return Kirigami.Theme.negativeTextColor
        if (s === "paused") return Kirigami.Theme.neutralTextColor
        if (s === "stopped" || s === "skipped") return Kirigami.Theme.disabledTextColor
        return Kirigami.Theme.highlightColor
    }
    function stepIcon(s) {
        return s === "done" ? "dialog-ok-apply" : s === "failed" ? "dialog-error" : s === "running" ? "media-playback-start"
             : s === "skipped" ? "go-next-skip" : "content-loading-symbolic"
    }

    ColumnLayout {
        width: view.availableWidth
        spacing: Kirigami.Units.largeSpacing

        RowLayout {
            Layout.fillWidth: true
            Layout.margins: Kirigami.Units.smallSpacing
            PlasmaComponents.TextField {
                id: goal
                Layout.fillWidth: true
                placeholderText: i18n("Give the agent a goal…")
                onAccepted: start()
                function start() {
                    if (text.trim().length < 5) return
                    view.nexus.agentCommand("start", "", text.trim())
                    text = ""
                    view.openId = ""
                }
            }
            PlasmaComponents.Button {
                icon.name: "media-playback-start"
                text: i18n("Start")
                onClicked: goal.start()
            }
        }

        PlasmaComponents.Label {
            visible: view.current === null
            Layout.fillWidth: true
            Layout.margins: Kirigami.Units.smallSpacing
            wrapMode: Text.Wrap
            opacity: 0.7
            text: i18n("Agent mode works through multi-step goals in the background: it plans, uses apps, files, the browser and the terminal, and recovers when a step fails. Risky actions still ask you first.")
        }

        // the run
        ColumnLayout {
            visible: view.current !== null
            Layout.fillWidth: true
            Layout.margins: Kirigami.Units.smallSpacing
            spacing: Kirigami.Units.smallSpacing

            PlasmaExtras.Heading {
                Layout.fillWidth: true
                level: 4
                wrapMode: Text.Wrap
                text: view.current ? view.current.goal : ""
            }
            PlasmaComponents.Label {
                text: view.current ? view.current.state.charAt(0).toUpperCase() + view.current.state.slice(1) + (view.current.model ? "  ·  " + view.current.model : "") : ""
                color: view.current ? view.stateColor(view.current.state) : Kirigami.Theme.textColor
                font.bold: true
                font.pointSize: Kirigami.Theme.smallFont.pointSize
            }
            Repeater {
                model: view.current ? view.current.steps : []
                RowLayout {
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    Kirigami.Icon {
                        Layout.alignment: Qt.AlignTop
                        implicitWidth: Kirigami.Units.iconSizes.small
                        implicitHeight: Kirigami.Units.iconSizes.small
                        source: view.stepIcon(modelData.state)
                        color: view.stateColor(modelData.state)
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        PlasmaComponents.Label {
                            Layout.fillWidth: true
                            wrapMode: Text.Wrap
                            text: (index + 1) + ". " + modelData.text
                            opacity: modelData.state === "running" ? 1 : 0.8
                        }
                        PlasmaComponents.Label {
                            visible: modelData.result !== ""
                            Layout.fillWidth: true
                            wrapMode: Text.Wrap
                            maximumLineCount: 3
                            elide: Text.ElideRight
                            text: modelData.result
                            opacity: 0.6
                            font: Kirigami.Theme.smallFont
                        }
                    }
                }
            }
            PlasmaComponents.Label {
                visible: view.current && view.current.report !== ""
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: view.current ? view.current.report : ""
            }
            RowLayout {
                visible: view.current && ["planning", "running", "paused"].indexOf(view.current.state) >= 0
                PlasmaComponents.Button {
                    icon.name: view.current && view.current.state === "paused" ? "media-playback-start" : "media-playback-pause"
                    text: view.current && view.current.state === "paused" ? i18n("Resume") : i18n("Pause")
                    onClicked: view.nexus.agentCommand(view.current.state === "paused" ? "resume" : "pause", view.current.id)
                }
                PlasmaComponents.Button {
                    icon.name: "media-playback-stop"
                    text: i18n("Stop")
                    onClicked: view.nexus.agentCommand("stop", view.current.id)
                }
            }
            PlasmaExtras.Heading { level: 5; text: i18n("Action log"); opacity: 0.7 }
            Repeater {
                model: view.current ? view.current.log.slice().reverse().slice(0, 40) : []
                PlasmaComponents.Label {
                    required property var modelData
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    font.family: "monospace"
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                    text: Qt.formatTime(new Date(modelData.t * 1000), "hh:mm:ss") + "  " + modelData.text
                    color: modelData.ok === false || modelData.kind === "error" ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.textColor
                    opacity: modelData.kind === "action" ? 1 : 0.7
                }
            }
        }

        // scheduled goals
        PlasmaExtras.Heading {
            visible: view.nexus.agentSchedules.length > 0
            Layout.leftMargin: Kirigami.Units.smallSpacing
            level: 5
            text: i18n("Scheduled")
            opacity: 0.7
        }
        Repeater {
            model: view.nexus.agentSchedules
            RowLayout {
                required property var modelData
                Layout.fillWidth: true
                Layout.leftMargin: Kirigami.Units.smallSpacing
                Layout.rightMargin: Kirigami.Units.smallSpacing
                Kirigami.Icon { source: "chronometer"; implicitWidth: Kirigami.Units.iconSizes.small; implicitHeight: implicitWidth }
                PlasmaComponents.Label { Layout.fillWidth: true; wrapMode: Text.Wrap; text: modelData.text }
                PlasmaComponents.ToolButton {
                    icon.name: "edit-delete-remove"
                    onClicked: view.nexus.agentCommand("unschedule", modelData.id)
                    PlasmaComponents.ToolTip { text: i18n("Remove this schedule") }
                }
            }
        }

        // earlier runs
        PlasmaExtras.Heading {
            visible: view.nexus.agents.length > 1
            Layout.leftMargin: Kirigami.Units.smallSpacing
            level: 5
            text: i18n("Earlier runs")
            opacity: 0.7
        }
        Repeater {
            model: view.nexus.agents.filter(r => !view.current || r.id !== view.current.id)
            PlasmaComponents.ItemDelegate {
                required property var modelData
                Layout.fillWidth: true
                text: modelData.goal
                icon.name: view.stepIcon(modelData.state === "done" ? "done" : modelData.state === "failed" ? "failed" : "pending")
                onClicked: view.openId = modelData.id
            }
        }
    }
}
