// The link to the NEXUS daemon: a WebSocket to its local bridge (127.0.0.1 + a token read
// from $XDG_RUNTIME_DIR/nexus/ws.json, which only this user can read). Same messages as the
// Hyprland sidebar; the daemon enforces every permission and approval, this is only a view.
import QtQuick
import QtWebSockets
import org.kde.plasma.plasma5support as P5Support

Item {
    id: bridge

    property bool connected: false
    property string state: "idle"
    property string detail: ""
    property string mode: ""
    property string model: ""
    property string voice: "off"
    property bool micMuted: false
    property string heard: ""
    property string streaming: ""          // the reply being written right now
    property var approval: null             // the pending approval request, if any
    property var models: []
    property bool starting: false
    readonly property ListModel messages: ListModel {}

    readonly property bool busy: ["thinking", "acting", "working", "listening", "speaking", "transcribing"].indexOf(state) >= 0
    readonly property string stateText: {
        if (!connected) return starting ? i18n("Starting…") : i18n("Not running")
        switch (state) {
        case "listening": return i18n("Listening…")
        case "transcribing": return i18n("Catching that…")
        case "thinking": return i18n("Thinking…")
        case "acting": case "working": return detail || i18n("Working on it…")
        case "speaking": return i18n("Speaking")
        case "error": return detail || i18n("Something went wrong")
        default: return mode ? i18n("Ready · %1 mode", mode) : i18n("Ready")
        }
    }

    signal control(string command)
    signal toast(string kind, string text)

    property int _port: 0
    property string _token: ""
    readonly property string _readInfo: "cat \"${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/nexus/ws.json\""
    readonly property string _start: "sh -c 'NEXUS=\"$HOME/NEXUS/.venv/bin/nexus\"; [ -x \"$NEXUS\" ] || NEXUS=nexus; setsid \"$NEXUS\" >/dev/null 2>&1 < /dev/null &'"

    function send(obj) {
        if (socket.status === WebSocket.Open) socket.sendTextMessage(JSON.stringify(obj))
    }
    function submit(text) {
        text = text.trim()
        if (text.length) send({ cmd: "submit", text: text })
    }
    function reconnect() {
        socket.active = false
        exec.connectSource(_readInfo)
    }
    function startNexus() {
        starting = true
        exec.connectSource(_start)
        retry.restart()
    }
    function _add(role, text, kind, time) {
        messages.append({ role: role, text: text || "", kind: kind || "msg", time: time || "" })
    }

    function _handle(m) {
        switch (m.t) {
        case "hello":
            connected = true; starting = false
            state = m.state || "idle"; mode = m.mode || ""; model = m.model || ""
            voice = m.voice || "off"; micMuted = !!m.micMuted; approval = m.approval || null
            messages.clear(); streaming = ""
            for (const c of (m.conversation || [])) _add(c.role, c.text, "msg", c.time)
            break
        case "state": state = m.state; detail = m.detail || ""; if (m.state !== "listening") heard = ""; break
        case "mode": mode = m.mode; break
        case "voice": voice = m.mode; break
        case "mic": micMuted = !!m.muted; break
        case "heard": heard = m.text; break
        case "user": streaming = ""; _add("user", m.text, "msg", m.time); break
        case "chunk": streaming += m.text; break
        case "retract": streaming = ""; break
        case "reply":
            streaming = ""
            if (m.text) _add("assistant", m.text, m.ok === false ? "error" : "msg", m.time)
            break
        case "proactive": _add("assistant", m.text, "proactive", m.time); break
        case "tool":
            if (m.phase === "started") _add("tool", m.summary, "tool")
            else if (m.phase === "failed") _add("tool", m.summary, "toolfail")
            break
        case "approval": approval = m; control("show"); break
        case "approval_done": if (approval && approval.id === m.id) approval = null; break
        case "cleared": messages.clear(); streaming = ""; break
        case "models": models = m.models || []; model = m.active || model; break
        case "control": control(m.command); break
        case "toast": toast(m.kind, m.text); break
        }
    }

    WebSocket {
        id: socket
        active: false
        url: "ws://127.0.0.1:" + bridge._port
        onStatusChanged: {
            if (status === WebSocket.Open) {
                sendTextMessage(JSON.stringify({ token: bridge._token }))
                sendTextMessage(JSON.stringify({ cmd: "hello" }))
            } else if (status === WebSocket.Closed || status === WebSocket.Error) {
                bridge.connected = false
                retry.restart()
            }
        }
        onTextMessageReceived: message => {
            try { bridge._handle(JSON.parse(message)) } catch (e) { console.warn("NEXUS: bad message", e) }
        }
    }

    P5Support.DataSource {
        id: exec
        engine: "executable"
        onNewData: (source, data) => {
            disconnectSource(source)
            if (source !== bridge._readInfo) return
            try {
                const info = JSON.parse(data["stdout"])
                bridge._port = info.port
                bridge._token = info.token
                socket.active = true
            } catch (e) {
                retry.restart()   // NEXUS isn't up yet
            }
        }
    }

    Timer { id: retry; interval: 3000; onTriggered: bridge.reconnect() }
    Timer { interval: 45000; running: bridge.starting; onTriggered: bridge.starting = false }

    Component.onCompleted: reconnect()
}
