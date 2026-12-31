// Memory: files and notes NEXUS answers from (kept and indexed on this computer), and the facts it remembers.
import QtQuick
import QtQuick.Layouts
import QtQuick.Dialogs
import QtQuick.Controls as QQC2
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami

ColumnLayout {
    id: view
    required property var nexus
    property int section: 0
    property string query: ""
    readonly property var shown: query !== "" && nexus.librarySearch && nexus.librarySearch.query === query
                                 ? nexus.librarySearch.items : nexus.library
    spacing: Kirigami.Units.smallSpacing

    function search() {
        if (section === 0) { if (query !== "") nexus.libraryCommand("list", { query: query }) }
        else nexus.memoriesCommand("list", { query: query })
    }
    function kindIcon(k) {
        return k === "pdf" ? "application-pdf" : k === "image" ? "image-x-generic" : k === "note" ? "note"
             : k === "xlsx" ? "x-office-spreadsheet" : k === "docx" ? "x-office-document" : "text-x-generic"
    }
    function sizeText(b) { return b > 1048576 ? (b / 1048576).toFixed(1) + " MB" : b > 1024 ? Math.round(b / 1024) + " KB" : b + " B" }

    PlasmaComponents.TabBar {
        Layout.fillWidth: true
        PlasmaComponents.TabButton { text: i18n("Files & notes (%1)", view.nexus.library.length); onClicked: { view.section = 0; view.query = ""; searchField.text = "" } }
        PlasmaComponents.TabButton { text: i18n("Remembered facts"); onClicked: { view.section = 1; view.query = ""; searchField.text = ""; view.nexus.memoriesCommand("list") } }
    }

    PlasmaExtras.SearchField {
        id: searchField
        Layout.fillWidth: true
        Layout.leftMargin: Kirigami.Units.smallSpacing
        Layout.rightMargin: Kirigami.Units.smallSpacing
        placeholderText: view.section === 0 ? i18n("Search names, tags and contents") : i18n("Search what %1 remembers", view.nexus.name)
        onTextChanged: { view.query = text.trim(); searchTimer.restart() }
        Timer { id: searchTimer; interval: 300; onTriggered: view.search() }
    }

    // drop zone + picker
    Rectangle {
        visible: view.section === 0
        Layout.fillWidth: true
        Layout.leftMargin: Kirigami.Units.smallSpacing
        Layout.rightMargin: Kirigami.Units.smallSpacing
        implicitHeight: dropCol.implicitHeight + Kirigami.Units.largeSpacing * 2
        radius: Kirigami.Units.cornerRadius
        color: drop.containsDrag ? Qt.alpha(Kirigami.Theme.highlightColor, 0.2) : Qt.alpha(Kirigami.Theme.textColor, 0.05)
        border.color: drop.containsDrag ? Kirigami.Theme.highlightColor : Qt.alpha(Kirigami.Theme.textColor, 0.15)
        ColumnLayout {
            id: dropCol
            anchors.centerIn: parent
            width: parent.width - Kirigami.Units.largeSpacing * 2
            Kirigami.Icon { Layout.alignment: Qt.AlignHCenter; source: "document-import"; implicitWidth: Kirigami.Units.iconSizes.medium; implicitHeight: implicitWidth }
            PlasmaComponents.Label {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: drop.containsDrag ? i18n("Drop to add") : i18n("Drop files here, or click to choose")
            }
            PlasmaComponents.Label {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                opacity: 0.6
                font: Kirigami.Theme.smallFont
                text: i18n("PDF · DOCX · TXT · MD · CSV · XLSX · images — kept and indexed on this computer")
            }
        }
        DropArea {
            id: drop
            anchors.fill: parent
            onDropped: d => {
                const paths = (d.urls || []).map(u => u.toString())
                if (paths.length) view.nexus.libraryCommand("add", { paths: paths })
                d.accept()
            }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: picker.open() }
    }
    FileDialog {
        id: picker
        title: i18n("Add to NEXUS memory")
        fileMode: FileDialog.OpenFiles
        nameFilters: [i18n("Documents and images (*.pdf *.docx *.txt *.md *.csv *.xlsx *.png *.jpg *.jpeg *.webp)"), i18n("All files (*)")]
        onAccepted: view.nexus.libraryCommand("add", { paths: selectedFiles.map(u => u.toString()) })
    }

    // note
    ColumnLayout {
        visible: view.section === 0
        Layout.fillWidth: true
        Layout.leftMargin: Kirigami.Units.smallSpacing
        Layout.rightMargin: Kirigami.Units.smallSpacing
        PlasmaComponents.Button {
            icon.name: noteBox.visible ? "dialog-cancel" : "list-add"
            text: noteBox.visible ? i18n("Cancel") : i18n("Type or paste a note")
            onClicked: noteBox.visible = !noteBox.visible
        }
        ColumnLayout {
            id: noteBox
            visible: false
            Layout.fillWidth: true
            PlasmaComponents.TextArea {
                id: note
                Layout.fillWidth: true
                Layout.preferredHeight: Kirigami.Units.gridUnit * 5
                wrapMode: TextEdit.Wrap
                placeholderText: i18n("The first line becomes the title. Don't put passwords here.")
            }
            PlasmaComponents.Button {
                Layout.alignment: Qt.AlignRight
                icon.name: "document-save"
                text: i18n("Save note")
                onClicked: {
                    if (note.text.trim() === "") return
                    view.nexus.libraryCommand("note", { text: note.text })
                    note.text = ""
                    noteBox.visible = false
                }
            }
        }
    }

    PlasmaComponents.ScrollView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentWidth: availableWidth

        ListView {
            id: list
            clip: true
            spacing: Kirigami.Units.smallSpacing
            model: view.section === 0 ? view.shown : view.nexus.memoryFacts

            PlasmaExtras.PlaceholderMessage {
                anchors.centerIn: parent
                width: parent.width - Kirigami.Units.largeSpacing * 2
                visible: list.count === 0
                iconName: view.section === 0 ? "folder-documents" : "brain"
                text: view.query !== "" ? i18n("Nothing matches") : view.section === 0 ? i18n("Nothing here yet") : i18n("Nothing remembered yet")
                explanation: view.section === 0 && view.query === ""
                             ? i18n("Add notes, manuals, timetables or screenshots and ask about them in chat. %1 uses only the parts that match and says which items it used.", view.nexus.name) : ""
            }

            delegate: view.section === 0 ? itemDelegate : factDelegate
        }
    }

    Component {
        id: itemDelegate
        ColumnLayout {
            id: row
            required property var modelData
            property bool editing: false
            property bool viewing: false
            width: ListView.view.width
            opacity: modelData.enabled ? 1 : 0.55
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: Kirigami.Units.smallSpacing
                Kirigami.Icon {
                    source: view.kindIcon(row.modelData.kind)
                    implicitWidth: Kirigami.Units.iconSizes.medium
                    implicitHeight: implicitWidth
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    PlasmaComponents.Label { Layout.fillWidth: true; elide: Text.ElideRight; font.bold: true; text: row.modelData.title }
                    PlasmaComponents.Label {
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        font: Kirigami.Theme.smallFont
                        color: row.modelData.status === "error" ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.textColor
                        opacity: row.modelData.status === "error" ? 1 : 0.6
                        text: row.modelData.status === "indexing" ? i18n("indexing…")
                            : row.modelData.status === "error" ? row.modelData.error
                            : row.modelData.kind + " · " + view.sizeText(row.modelData.size) + " · " + i18np("%1 passage", "%1 passages", row.modelData.chunks)
                              + (row.modelData.tags.length ? "  #" + row.modelData.tags.join(" #") : "")
                    }
                }
                PlasmaComponents.Switch {
                    checked: row.modelData.enabled
                    onToggled: view.nexus.libraryCommand("toggle", { id: row.modelData.id, enabled: checked })
                    PlasmaComponents.ToolTip { text: i18n("Use in answers") }
                }
                PlasmaComponents.ToolButton {
                    icon.name: "document-preview"
                    onClicked: { row.viewing = !row.viewing; if (row.viewing) view.nexus.libraryCommand("view", { id: row.modelData.id }) }
                    PlasmaComponents.ToolTip { text: i18n("View contents") }
                }
                PlasmaComponents.ToolButton {
                    icon.name: "document-edit"
                    onClicked: row.editing = !row.editing
                    PlasmaComponents.ToolTip { text: i18n("Rename or tag") }
                }
                PlasmaComponents.ToolButton {
                    icon.name: "edit-delete"
                    onClicked: confirm.visible = true
                    PlasmaComponents.ToolTip { text: i18n("Delete it and its index") }
                }
            }
            ColumnLayout {
                visible: row.editing
                Layout.fillWidth: true
                Layout.leftMargin: Kirigami.Units.largeSpacing
                Layout.rightMargin: Kirigami.Units.smallSpacing
                PlasmaComponents.TextField {
                    Layout.fillWidth: true
                    text: row.modelData.title
                    placeholderText: i18n("Name")
                    onAccepted: view.nexus.libraryCommand("rename", { id: row.modelData.id, title: text })
                }
                PlasmaComponents.TextField {
                    Layout.fillWidth: true
                    text: row.modelData.tags.join(", ")
                    placeholderText: i18n("Tags, comma-separated (Enter saves)")
                    onAccepted: view.nexus.libraryCommand("tags", { id: row.modelData.id, tags: text.split(",") })
                }
            }
            PlasmaComponents.Label {
                visible: row.viewing
                Layout.fillWidth: true
                Layout.leftMargin: Kirigami.Units.largeSpacing
                wrapMode: Text.Wrap
                maximumLineCount: 30
                elide: Text.ElideRight
                font.family: "monospace"
                font.pointSize: Kirigami.Theme.smallFont.pointSize
                opacity: 0.8
                text: view.nexus.libraryText && view.nexus.libraryText.id === row.modelData.id ? (view.nexus.libraryText.text || i18n("(no text)")) : i18n("loading…")
            }
            RowLayout {
                id: confirm
                visible: false
                Layout.leftMargin: Kirigami.Units.largeSpacing
                PlasmaComponents.Label { text: i18n("Delete it and its index?") }
                PlasmaComponents.Button { text: i18n("Delete"); icon.name: "edit-delete"; onClicked: view.nexus.libraryCommand("delete", { id: row.modelData.id }) }
                PlasmaComponents.Button { text: i18n("Keep"); onClicked: confirm.visible = false }
            }
        }
    }

    Component {
        id: factDelegate
        RowLayout {
            required property var modelData
            width: ListView.view.width
            Kirigami.Icon {
                visible: modelData.pinned
                source: "pin"
                implicitWidth: Kirigami.Units.iconSizes.small
                implicitHeight: implicitWidth
            }
            PlasmaComponents.Label { Layout.fillWidth: true; Layout.leftMargin: Kirigami.Units.smallSpacing; wrapMode: Text.Wrap; text: modelData.content }
            PlasmaComponents.ToolButton {
                icon.name: modelData.pinned ? "window-unpin" : "window-pin"
                onClicked: view.nexus.memoriesCommand("pin", { id: modelData.id, pinned: !modelData.pinned, query: view.query })
                PlasmaComponents.ToolTip { text: modelData.pinned ? i18n("Unpin") : i18n("Pin") }
            }
            PlasmaComponents.ToolButton {
                icon.name: "edit-delete"
                onClicked: view.nexus.memoriesCommand("delete", { id: modelData.id, query: view.query })
                PlasmaComponents.ToolTip { text: i18n("Forget") }
            }
        }
    }
}
