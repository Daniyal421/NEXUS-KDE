// Widget settings (right-click the orb → Configure NEXUS…). NEXUS's own settings live in
// ~/.config/nexus/config.toml.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_showCaptions: showCaptions.checked
    property alias cfg_captionWidth: captionWidth.value
    property alias cfg_useHud: useHud.checked

    Kirigami.FormLayout {
        QQC2.CheckBox {
            id: useHud
            Kirigami.FormData.label: i18n("HUD:")
            text: i18n("Meta+A opens the fullscreen HUD (clicking the orb still opens the popup)")
        }
        QQC2.CheckBox {
            id: showCaptions
            Kirigami.FormData.label: i18n("Captions:")
            text: i18n("Show what you say and NEXUS's replies next to the orb")
        }
        QQC2.SpinBox {
            id: captionWidth
            Kirigami.FormData.label: i18n("Caption width:")
            enabled: showCaptions.checked
            from: 10
            to: 60
            textFromValue: (value, locale) => i18np("%1 unit", "%1 units", value)
            valueFromText: (text, locale) => parseInt(text)
        }
        QQC2.Label {
            Kirigami.FormData.label: ""
            text: i18n("Captions appear in horizontal panels while the chat is closed.")
            opacity: 0.7
            wrapMode: Text.Wrap
            Layout.maximumWidth: Kirigami.Units.gridUnit * 20
        }
    }
}
