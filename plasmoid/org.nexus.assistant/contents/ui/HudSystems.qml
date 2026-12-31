// CPU, GPU, RAM and battery gauges plus network and temperature, from the daemon's "sys" messages
// (it reads them only while the HUD is open).
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: sysv
    required property HudStyle hs
    required property var sys
    spacing: 6
    function rate(kbs) { return kbs >= 1024 ? (kbs / 1024).toFixed(1) + "M" : Math.round(kbs) + "K" }

    RowLayout {
        Layout.fillWidth: true
        spacing: 0
        Gauge {
            hs: sysv.hs
            Layout.fillWidth: true; Layout.preferredHeight: 92
            label: "CPU"; value: (sysv.sys.cpu || 0) / 100
            text: sysv.sys.cpu !== undefined && sysv.sys.cpu !== null ? Math.round(sysv.sys.cpu) + "%" : "--"
            sub: sysv.sys.temp ? Math.round(sysv.sys.temp) + "°C" : ""
        }
        Gauge {
            readonly property var gpu: sysv.sys.gpu || null
            hs: sysv.hs
            Layout.fillWidth: true; Layout.preferredHeight: 92
            label: "GPU"; value: gpu && !gpu.asleep ? gpu.pct / 100 : 0
            text: !gpu ? "--" : gpu.asleep ? "ZZ" : Math.round(gpu.pct) + "%"
            sub: !gpu ? "" : gpu.asleep ? "asleep" : gpu.vram_gb + "/" + gpu.vram_total_gb + "G"
        }
        Gauge {
            readonly property var mem: sysv.sys.mem || null
            hs: sysv.hs
            Layout.fillWidth: true; Layout.preferredHeight: 92
            label: "RAM"; value: mem ? mem.pct / 100 : 0
            text: mem ? Math.round(mem.pct) + "%" : "--"
            sub: mem ? mem.used_gb + "/" + mem.total_gb + "G" : ""
        }
        Gauge {
            readonly property var bat: sysv.sys.bat || null
            hs: sysv.hs
            Layout.fillWidth: true; Layout.preferredHeight: 92
            label: bat && bat.charging ? "CHG" : "BAT"; value: bat ? bat.pct / 100 : 0
            tint: !bat ? sysv.hs.accent : bat.pct <= 15 ? sysv.hs.red : bat.pct <= 30 ? sysv.hs.amber : sysv.hs.green
            text: bat ? bat.pct + "%" : "AC"
            sub: bat && bat.watts ? bat.watts + "W" : ""
        }
    }
    Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: sysv.hs.hudLineSoft }
    RowLayout {
        Layout.fillWidth: true
        spacing: 12
        Repeater {
            model: [["NET ↓", sysv.sys.net ? sysv.rate(sysv.sys.net.down_kbs) + "/s" : "--"],
                    ["↑", sysv.sys.net ? sysv.rate(sysv.sys.net.up_kbs) + "/s" : "--"],
                    ["LOAD", sysv.sys.load !== undefined ? sysv.sys.load : "--"]]
            Row {
                required property var modelData
                Layout.fillWidth: true
                spacing: 6
                Text { text: modelData[0]; color: sysv.hs.hudDim; font.family: sysv.hs.font; font.pixelSize: 10; font.letterSpacing: 1.4 }
                Text { text: modelData[1]; color: sysv.hs.hudText; font.family: sysv.hs.font; font.pixelSize: 11; font.weight: Font.Bold }
            }
        }
    }
}
