// One line of the conversation: your message, NEXUS's reply, or a small tool step.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

Item {
    id: row
    required property string role
    required property string text
    required property string kind
    required property string time
    property real maxWidth: width * 0.84

    readonly property bool mine: role === "user"
    readonly property bool step: kind === "tool" || kind === "toolfail"

    width: ListView.view ? ListView.view.width : 300
    implicitHeight: step ? stepRow.implicitHeight + Kirigami.Units.smallSpacing
                         : bubble.height + Kirigami.Units.smallSpacing * 2

    RowLayout {  // tool step: a quiet line, red if it failed
        id: stepRow
        visible: row.step
        x: Kirigami.Units.largeSpacing
        width: parent.width - Kirigami.Units.largeSpacing * 2
        spacing: Kirigami.Units.smallSpacing
        Kirigami.Icon {
            source: row.kind === "toolfail" ? "dialog-error-symbolic" : "run-build-symbolic"
            Layout.preferredWidth: Kirigami.Units.iconSizes.small
            Layout.preferredHeight: Kirigami.Units.iconSizes.small
            color: row.kind === "toolfail" ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.disabledTextColor
            isMask: true
        }
        PlasmaComponents.Label {
            Layout.fillWidth: true
            text: row.text
            elide: Text.ElideRight
            font: Kirigami.Theme.smallFont
            color: row.kind === "toolfail" ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.disabledTextColor
        }
    }

    Rectangle {
        id: bubble
        visible: !row.step
        y: Kirigami.Units.smallSpacing
        x: row.mine ? row.width - width - Kirigami.Units.largeSpacing : Kirigami.Units.largeSpacing
        width: Math.min(row.maxWidth, body.implicitWidth + Kirigami.Units.largeSpacing * 2)
        height: body.implicitHeight + Kirigami.Units.largeSpacing * 1.4
        radius: Kirigami.Units.cornerRadius * 2.5
        color: row.mine ? Kirigami.Theme.highlightColor
             : row.kind === "error" ? Qt.rgba(Kirigami.Theme.negativeTextColor.r, Kirigami.Theme.negativeTextColor.g, Kirigami.Theme.negativeTextColor.b, 0.15)
             : row.kind === "proactive" ? Qt.rgba(Kirigami.Theme.highlightColor.r, Kirigami.Theme.highlightColor.g, Kirigami.Theme.highlightColor.b, 0.12)
             : Kirigami.Theme.alternateBackgroundColor
        border.width: row.mine ? 0 : 1
        border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.08)

        TextEdit {
            id: body
            anchors.centerIn: parent
            width: Math.min(row.maxWidth - Kirigami.Units.largeSpacing * 2, implicitWidth)
            readOnly: true
            selectByMouse: true
            wrapMode: Text.Wrap
            textFormat: row.mine ? Text.PlainText : Text.MarkdownText
            text: row.text
            color: row.mine ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
            selectedTextColor: Kirigami.Theme.highlightedTextColor
            selectionColor: Kirigami.Theme.highlightColor
            font: Kirigami.Theme.defaultFont
            onLinkActivated: link => Qt.openUrlExternally(link)
        }
    }
}
