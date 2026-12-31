// "NEXUS wants to…": the daemon is waiting for your yes or no. Nothing risky runs without it,
// and saying nothing counts as no once it times out.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

Rectangle {
    id: card
    property var request: null
    property string assistant: "NEXUS"
    signal answered(bool approved)

    // level: 0 read-only, 1 reversible, 2 sensitive, 3 destructive / privileged / sends data out
    readonly property bool dangerous: request !== null && Number(request.level) >= 3
    readonly property color tone: dangerous ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.neutralTextColor

    visible: request !== null
    implicitHeight: col.implicitHeight + Kirigami.Units.largeSpacing * 2
    radius: Kirigami.Units.cornerRadius * 2
    color: Qt.rgba(tone.r, tone.g, tone.b, 0.12)
    border.width: 1
    border.color: Qt.rgba(tone.r, tone.g, tone.b, 0.55)

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: Kirigami.Units.largeSpacing
        spacing: Kirigami.Units.smallSpacing

        RowLayout {
            spacing: Kirigami.Units.smallSpacing
            Kirigami.Icon {
                source: card.dangerous ? "dialog-warning" : "dialog-question"
                Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
                Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
            }
            PlasmaComponents.Label {
                Layout.fillWidth: true
                text: i18n("%1 wants to:", card.assistant)
                font.bold: true
            }
        }
        PlasmaComponents.Label {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: card.request ? (card.request.summary || card.request.tool) : ""
        }
        PlasmaComponents.Label {
            Layout.fillWidth: true
            visible: text.length > 0
            wrapMode: Text.Wrap
            opacity: 0.75
            font: Kirigami.Theme.smallFont
            text: card.request ? (card.request.reason || "") : ""
        }
        RowLayout {
            Layout.alignment: Qt.AlignRight
            spacing: Kirigami.Units.smallSpacing
            PlasmaComponents.Button {
                text: i18n("Deny")
                icon.name: "dialog-cancel"
                onClicked: card.answered(false)
            }
            PlasmaComponents.Button {
                text: i18n("Allow")
                icon.name: "dialog-ok-apply"
                onClicked: card.answered(true)
            }
        }
    }
}
