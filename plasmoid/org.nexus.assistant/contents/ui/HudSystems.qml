// Processor, memory, graphics and battery plus network, from the daemon's "sys" messages
// (it reads them only while the HUD is open).
import QtQuick

Column {
    id: sysv
    required property HudStyle hs
    required property var sys
    spacing: 8
    function rate(kbs) { return kbs >= 1024 ? (kbs / 1024).toFixed(1) + " MB/s" : Math.round(kbs) + " KB/s" }
    readonly property int preferredHeight: 4 * 52 + 4 * 8 + 24

    Meter {
        hs: sysv.hs
        width: parent.width
        label: "Processor"
        value: (sysv.sys.cpu || 0) / 100
        text: sysv.sys.cpu !== undefined && sysv.sys.cpu !== null ? Math.round(sysv.sys.cpu) + "%" : "–"
        detail: [sysv.sys.temp ? Math.round(sysv.sys.temp) + " °C" : "", sysv.sys.load !== undefined ? "load " + sysv.sys.load : ""].filter(x => x).join("  ·  ")
    }
    Meter {
        readonly property var mem: sysv.sys.mem || null
        hs: sysv.hs
        width: parent.width
        label: "Memory"
        value: mem ? mem.pct / 100 : 0
        text: mem ? Math.round(mem.pct) + "%" : "–"
        detail: mem ? mem.used_gb + " of " + mem.total_gb + " GB" : ""
    }
    Meter {
        readonly property var gpu: sysv.sys.gpu || null
        hs: sysv.hs
        width: parent.width
        label: "Graphics"
        value: gpu && !gpu.asleep ? gpu.pct / 100 : 0
        text: !gpu ? "–" : gpu.asleep ? "Asleep" : Math.round(gpu.pct) + "%"
        detail: gpu && !gpu.asleep ? gpu.vram_gb + " of " + gpu.vram_total_gb + " GB" + (gpu.temp ? "  ·  " + Math.round(gpu.temp) + " °C" : "")
              : gpu ? "powered down to save battery" : ""
    }
    Meter {
        readonly property var bat: sysv.sys.bat || null
        hs: sysv.hs
        width: parent.width
        label: "Battery"
        value: bat ? bat.pct / 100 : -1
        tint: !bat ? sysv.hs.accent : bat.pct <= 15 ? sysv.hs.red : bat.pct <= 30 ? sysv.hs.amber : sysv.hs.green
        text: bat ? bat.pct + "%" : "On power"
        detail: bat ? (bat.charging ? "charging" : "on battery") + (bat.watts ? "  ·  " + bat.watts + " W" : "") : ""
    }
    Item {
        width: parent.width; height: 24
        Text {
            anchors.left: parent.left; anchors.bottom: parent.bottom
            text: "Network"
            color: sysv.hs.textSecondary
            font.family: sysv.hs.font; font.pixelSize: 12
        }
        Text {
            anchors.right: parent.right; anchors.bottom: parent.bottom
            text: sysv.sys.net ? "↓ " + sysv.rate(sysv.sys.net.down_kbs) + "    ↑ " + sysv.rate(sysv.sys.net.up_kbs) : "–"
            color: sysv.hs.textPrimary
            font.family: sysv.hs.font; font.pixelSize: 12
            font.features: { "tnum": 1 }
        }
    }
}
