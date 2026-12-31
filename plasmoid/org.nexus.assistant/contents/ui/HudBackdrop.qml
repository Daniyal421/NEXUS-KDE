// The HUD's background: the Plasma wallpaper, frosted. `glass` is what the glass panels refract.
import QtQuick
import QtQuick.Effects

Item {
    id: bd
    required property HudStyle hs
    readonly property Item glass: frost

    Item {
        id: scene                                // drawn only through `frost`
        anchors.fill: parent
        visible: false
        Rectangle { anchors.fill: parent; color: "#0b0c10" }
        Rectangle {                              // without a wallpaper: soft colour to frost
            visible: wall.status !== Image.Ready
            x: parent.width * 0.1; y: parent.height * 0.15
            width: parent.width * 0.45; height: width; radius: width / 2
            color: bd.hs.alpha(bd.hs.accent, 0.5)
        }
        Rectangle {
            visible: wall.status !== Image.Ready
            x: parent.width * 0.55; y: parent.height * 0.4
            width: parent.width * 0.4; height: width; radius: width / 2
            color: bd.hs.alpha(Qt.darker(bd.hs.accent, 1.8), 0.6)
        }
        Image {
            id: wall
            anchors.fill: parent
            source: bd.hs.wallpaper
            sourceSize: Qt.size(bd.width / 2, bd.height / 2)   // it's blurred anyway
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
        }
    }
    MultiEffect {
        id: frost
        anchors.fill: parent
        source: scene
        autoPaddingEnabled: false
        blurEnabled: true
        blur: 1
        blurMax: 64
        blurMultiplier: 0.6
        saturation: 0.35
        brightness: -0.05
    }
    Rectangle { anchors.fill: parent; color: Qt.rgba(0.02, 0.02, 0.04, 0.42) }   // dim it so text reads
}
