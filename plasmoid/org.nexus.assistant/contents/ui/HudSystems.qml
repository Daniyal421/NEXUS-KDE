// Processor, memory, graphics and battery as ring gauges, plus network, from the daemon's "sys"
// messages (it reads them only while the HUD is open).
import QtQuick

Column {
    id: sysv
    required property HudStyle hs
    required property var sys
    spacing: 14
    function rate(kbs) { return kbs >= 1024 ? (kbs / 1024).toFixed(1) + " MB/s" : Math.round(kbs) + " KB/s" }
    readonly property int preferredHeight: 116 + 14 + 30

    Row {
        id: rings
        width: parent.width
        readonly property real cell: width / 4
        readonly property real ringSize: Math.min(76, cell - 12)
        Ring {
            hs: sysv.hs; width: rings.cell; size: rings.ringSize
            label: "Processor"
            value: (sysv.sys.cpu || 0) / 100
            text: sysv.sys.cpu !== undefined && sysv.sys.cpu !== null ? Math.round(sysv.sys.cpu) + "%" : "–"
            detail: sysv.sys.temp ? Math.round(sysv.sys.temp) + " °C" : ""
        }
        Ring {
            readonly property var mem: sysv.sys.mem || null
            hs: sysv.hs; width: rings.cell; size: rings.ringSize
            label: "Memory"
            value: mem ? mem.pct / 100 : 0
            text: mem ? Math.round(mem.pct) + "%" : "–"
            detail: mem ? mem.used_gb + " / " + mem.total_gb + " GB" : ""
        }
        Ring {
            readonly property var gpu: sysv.sys.gpu || null
            hs: sysv.hs; width: rings.cell; size: rings.ringSize
            label: "Graphics"
            value: gpu && !gpu.asleep ? gpu.pct / 100 : -1
            text: !gpu ? "–" : gpu.asleep ? "Off" : Math.round(gpu.pct) + "%"
            detail: !gpu ? "" : gpu.detail !== undefined ? gpu.detail : gpu.asleep ? "asleep" : gpu.vram_gb + " / " + gpu.vram_total_gb + " GB"
        }
        Ring {
            readonly property var bat: sysv.sys.bat || null
            hs: sysv.hs; width: rings.cell; size: rings.ringSize
            label: "Battery"
            value: bat ? bat.pct / 100 : -1
            tint: !bat ? sysv.hs.accent : bat.pct <= 15 ? sysv.hs.red : bat.pct <= 30 ? sysv.hs.amber : sysv.hs.green
            text: bat ? bat.pct + "%" : "AC"
            detail: bat ? (bat.charging ? "charging" : bat.watts ? bat.watts + " W" : "on battery") : "plugged in"
        }
    }
    Rectangle {                                  // network, in a small glass pill
        width: parent.width; height: 30
        radius: 15
        color: Qt.rgba(1, 1, 1, 0.05)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.08)
        Text {
            anchors.left: parent.left; anchors.leftMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            text: "Network"
            color: sysv.hs.textSecondary
            font.family: sysv.hs.font; font.pixelSize: 12
        }
        Text {
            anchors.right: parent.right; anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            text: sysv.sys.net ? "↓ " + sysv.rate(sysv.sys.net.down_kbs) + "    ↑ " + sysv.rate(sysv.sys.net.up_kbs) : "–"
            color: sysv.hs.textPrimary
            font.family: sysv.hs.font; font.pixelSize: 12
            font.features: { "tnum": 1 }
        }
    }
}
