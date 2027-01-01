// NEXUS for KDE Plasma: an orb in the panel that opens the chat. Keyboard shortcuts
// (Meta+A, Meta+Space, …) go through `nexus --toggle` etc.; the daemon broadcasts them here.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.plasma5support as P5Support
import QtQuick.Window

PlasmoidItem {
    id: root

    readonly property Bridge nexus: Bridge {}

    // ── the HUD ───────────────────────────────────────────────────────────
    // Meta+A opens it fullscreen (when "Open the HUD with Meta+A" is on); the wake word and NEXUS
    // coming online float the core over the screen, see-through. Both are created only while
    // showing, so they cost nothing otherwise.
    readonly property HudStyle hudStyle: HudStyle {
        accent: Kirigami.Theme.highlightColor
        fallbackFont: Kirigami.Theme.defaultFont.family
        motion: Kirigami.Units.longDuration > 0 ? 1 : 0
    }
    property bool hudOpen: false
    property bool overlayOn: false
    property bool overlayBoot: false
    property real overlayBootP: 1
    property bool _booted: false
    readonly property rect hudArea: Plasmoid.containment ? Plasmoid.containment.screenGeometry : Qt.rect(0, 0, 1920, 1080)

    function openHud() {
        overlayOn = false
        if (!hudOpen) sfx("open")
        findWallpaper()
        hudOpen = true
    }
    function closeHud() { hudOpen = false }
    function floatHud(boot) {
        if (hudOpen || !nexus.connected && !boot) return
        overlayBoot = boot
        overlayBootP = boot ? 0 : 1
        if (!overlayOn && !boot) sfx("listen")
        overlayOn = true
        if (boot) { sfx("boot"); bootAnim.restart() } else overlayHide.restart()
    }
    onHudOpenChanged: nexus.send({ cmd: "hud", open: hudOpen })

    Loader {
        active: root.hudOpen
        sourceComponent: HudWindow {
            hs: root.hudStyle
            nx: root.nexus
            x: root.hudArea.x; y: root.hudArea.y
            width: root.hudArea.width; height: root.hudArea.height
            visibility: Window.FullScreen
            onCloseRequested: root.closeHud()
            Component.onCompleted: { requestActivate(); Qt.callLater(focusChat) }
        }
    }
    Loader {
        active: root.overlayOn
        sourceComponent: HudOverlay {
            hs: root.hudStyle
            nx: root.nexus
            area: root.hudArea
            booting: root.overlayBoot
            bootP: root.overlayBootP
            visible: true
        }
    }
    NumberAnimation on overlayBootP { id: bootAnim; running: false; from: 0; to: 1; duration: 2600; easing.type: Easing.InOutCubic
        onFinished: overlayHide.restart() }
    // fade once things go quiet; an approval waiting keeps it up (and opens the popup to answer)
    readonly property bool hudBusy: nexus.busy || nexus.approval !== null || nexus.streaming !== ""
    onHudBusyChanged: if (overlayOn && !hudBusy) overlayHide.restart()
    Timer {
        id: overlayHide
        interval: root.overlayBoot ? 1400 : 6000
        onTriggered: if (!root.hudBusy || root.overlayBoot) { root.overlayOn = false; root.overlayBoot = false }
    }
    Connections {
        target: root.nexus
        function onWake() { if (root.nexus.hudOnWake) root.floatHud(false) }
        function onConnectedChanged() {
            if (root.nexus.connected && !root._booted) { root._booted = true; bootLater.restart() }
        }
        function onStateChanged() {
            if (!root.hudOpen && !root.overlayOn) return
            if (root.nexus.state === "error") root.sfx("error")
        }
        function onReplyDone() { if (root.hudOpen || root.overlayOn) root.sfx("done") }
    }
    // hello carries the HUD switches, so decide on the start-up sequence just after it
    Timer { id: bootLater; interval: 900; onTriggered: if (root.nexus.hudBoot) root.floatHud(true) }

    // short tones, with an off switch (Settings → HUD in NEXUS, or [ui] hud_sounds)
    property double _lastSfx: 0
    function sfx(name) {
        if (!nexus.hudSounds || Date.now() - _lastSfx < 120) return
        _lastSfx = Date.now()
        const f = Qt.resolvedUrl("../sounds/" + name + ".wav").toString().replace("file://", "")
        sfxExec.connectSource("pw-play '" + f + "' 2>/dev/null || paplay '" + f + "' 2>/dev/null")
    }
    // the wallpaper the HUD frosts: the first desktop's image from Plasma's config (a wallpaper
    // package resolves to its largest image)
    function findWallpaper() {
        wallExec.connectSource("f=\"${XDG_CONFIG_HOME:-$HOME/.config}/plasma-org.kde.plasma.desktop-appletsrc\"; "
            + "p=$(awk '/^\\[Containments\\]\\[[0-9]+\\]\\[Wallpaper\\]\\[org.kde.image\\]\\[General\\]/{s=1;next} /^\\[/{s=0} s&&/^Image=/{print substr($0,7);exit}' \"$f\" 2>/dev/null); "
            + "p=${p#file://}; [ -d \"$p\" ] && p=$(ls -S \"$p\"/contents/images/* 2>/dev/null | head -n1); [ -f \"$p\" ] && echo \"$p\"")
    }
    P5Support.DataSource {
        id: wallExec
        engine: "executable"
        onNewData: (source, data) => {
            const p = (data["stdout"] || "").trim()
            root.hudStyle.wallpaper = p ? "file://" + p : ""
            disconnectSource(source)
        }
    }
    P5Support.DataSource {
        id: sfxExec
        engine: "executable"
        onNewData: source => disconnectSource(source)
    }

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
            const hud = Plasmoid.configuration.useHud
            if (command === "toggle") {
                if (hud) { if (root.hudOpen) root.closeHud(); else root.openHud() }
                else root.expanded = !root.expanded
            } else if (command === "hide") { root.expanded = false; root.closeHud() }
            else if (command === "expand" && hud) root.openHud()
            else if (command === "show" && root.hudOpen) return      // already on screen (e.g. an approval)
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
