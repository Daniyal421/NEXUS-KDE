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
    property bool cuteEnabled: true   // false: cute mode is switched off in NEXUS settings
    property string model: ""
    property string name: "NEXUS"          // what the assistant is called ("call yourself …")
    property string voice: "off"
    property bool micMuted: false
    property string heard: ""
    property string streaming: ""          // the reply being written right now
    property var approval: null             // the pending approval request, if any
    property string caption: ""             // panel captions: what you said / what NEXUS is saying
    property string captionRole: ""         // "user" | "assistant"
    property var models: []
    property bool starting: false
    readonly property ListModel messages: ListModel {}
    // Agents and Memory (same data as the Hyprland panel's Agent and Memory pages)
    property var agents: []                 // newest first: {id, goal, state, steps, log, report, model}
    property var agentSchedules: []         // {id, text}
    property var library: []                // {id, title, kind, size, tags, enabled, status, error, chunks}
    property var librarySearch: null        // {query, items}
    property var libraryText: null          // {id, text}
    property var memoryFacts: []            // {id, kind, content, pinned}
    property var away: ({ on: false })      // Away mode: {on, since, steps, agentsRunning, pausedAgents, minBattery}
    property var remote: ({ enabled: false, running: false, devices: [] })  // the phone app
    property var remotePair: null           // {code, qr, link, seconds} while pairing
    property var _usedFiles: []
    // the fullscreen HUD: live system numbers (only sent while it's open), voice levels, switches
    property var sys: ({})
    property real micLevel: 0
    property real ttsLevel: 0
    property bool hudOnWake: true
    property bool hudBoot: true
    property bool hudSounds: true
    readonly property bool online: connected
    readonly property bool speaking: state === "speaking"
    readonly property bool listening: state === "listening" || state === "transcribing"
    readonly property bool working: ["thinking", "acting", "working"].indexOf(state) >= 0
    readonly property bool speech: false
    signal wake()
    signal replyDone()
    readonly property var activeAgent: {
        for (let i = 0; i < agents.length; i++)
            if (["planning", "running", "paused"].indexOf(agents[i].state) >= 0) return agents[i]
        return null
    }
    function agentCommand(action, id, goal) { send({ cmd: "agent", action: action, id: id || "", goal: goal || "" }) }
    function libraryCommand(action, extra) { send(Object.assign({ cmd: "library", action: action }, extra || {})) }
    function memoriesCommand(action, extra) { send(Object.assign({ cmd: "memories", action: action }, extra || {})) }
    function _mergeAgent(run) {
        const list = agents.filter(r => r.id !== run.id)
        list.unshift(run)
        list.sort((a, b) => b.created - a.created)
        agents = list.slice(0, 10)
    }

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

    // Captions stay up while NEXUS speaks, then fade; without voice, long enough to read.
    function _readMs(text) { return Math.max(4000, Math.min(20000, 3500 + text.length * 60)) }
    function _caption(role, text, holdMs) {
        captionRole = role
        caption = text || ""
        _hold(holdMs)
    }
    property bool captionPinned: false     // the panel is still scrolling through it
    property double _captionUntil: 0       // when the caption goes away (0 = not yet)
    function _hold(ms) { _captionUntil = ms > 0 ? Date.now() + ms : 0 }

    function _handle(m) {
        switch (m.t) {
        case "hello":
            connected = true; starting = false
            state = m.state || "idle"; mode = m.mode || ""; model = m.model || ""; name = m.name || "NEXUS"
            cuteEnabled = m.cuteEnabled !== false
            voice = m.voice || "off"; micMuted = !!m.micMuted; approval = m.approval || null
            messages.clear(); streaming = ""
            for (const c of (m.conversation || [])) _add(c.role, c.text, "msg", c.time)
            agents = m.agents || []; agentSchedules = m.agentSchedules || []; library = m.library || []
            away = m.away || ({ on: false }); remote = m.remote || ({ enabled: false, running: false, devices: [] })
            hudOnWake = m.hudOnWake !== false; hudBoot = m.hudBoot !== false; hudSounds = m.hudSounds !== false
            break
        case "name":
            name = m.name || "NEXUS"
            break
        case "state": {
            const prev = state
            state = m.state; detail = m.detail || ""
            if (m.state !== "listening") heard = ""
            if (m.state === "speaking") _hold(0)
            else if (prev === "speaking" && caption) _hold(2500)
            else if (prev === "listening" && captionRole === "user" && caption) _hold(8000)
            break
        }
        case "mode": mode = m.mode; break
        case "voice": voice = m.mode; break
        case "mic": micMuted = !!m.muted; break
        case "heard": heard = m.text; if (m.text) _caption("user", m.text, 0); break
        case "user": streaming = ""; _add("user", m.text, "msg", m.time); _caption("user", m.text, 8000); break
        case "chunk": streaming += m.text; _caption("assistant", streaming, 0); break
        case "retract": streaming = ""; if (captionRole === "assistant") _caption("", "", 0); break
        case "reply":
            streaming = ""
            if (m.text) {
                _add("assistant", m.text, m.ok === false ? "error" : "msg", m.time)
                if (_usedFiles.length) _add("tool", i18n("Used from memory: %1", _usedFiles.join(" · ")), "tool")
                _caption("assistant", m.text, state === "speaking" ? 0 : _readMs(m.text))
            }
            _usedFiles = []
            replyDone()
            break
        case "proactive": _add("assistant", m.text, "proactive", m.time); _caption("assistant", m.text, _readMs(m.text)); break
        case "tool":
            if (m.phase === "started") _add("tool", m.summary, "tool")
            else if (m.phase === "failed") _add("tool", m.summary, "toolfail")
            break
        case "approval": approval = m; control("show"); break
        case "approval_done": if (approval && approval.id === m.id) approval = null; break
        case "cleared": messages.clear(); streaming = ""; _caption("", "", 0); break
        case "models": models = m.models || []; model = m.active || model; break
        case "control": control(m.command); break
        case "toast": toast(m.kind, m.text); break
        case "agent": if (m.run) _mergeAgent(m.run); break
        case "agents": agents = m.runs || []; break
        case "agent_schedules": agentSchedules = m.items || []; break
        case "library": library = m.items || []; break
        case "library_search": librarySearch = { query: m.query, items: m.items || [] }; break
        case "library_text": libraryText = { id: m.id, text: m.text || "" }; break
        case "library_used": _usedFiles = m.items || []; break
        case "memories": memoryFacts = m.items || []; break
        case "away": away = m; break
        case "remote": remote = m; break
        case "remote_pair": remotePair = m; break
        case "sys": sys = m; break
        case "level": micLevel = m.mic || 0; ttsLevel = m.tts || 0; break
        case "wake": wake(); break
        case "hud_prefs": hudOnWake = m.hudOnWake; hudBoot = m.hudBoot; hudSounds = m.hudSounds; break
        }
    }

    WebSocket {
        id: socket
        active: false
        url: "ws://127.0.0.1:" + bridge._port
        onStatusChanged: status => {
            if (status === WebSocket.Open) {
                sendTextMessage(JSON.stringify({ token: bridge._token }))
                sendTextMessage(JSON.stringify({ cmd: "hello" }))
            } else if (status === WebSocket.Closed || status === WebSocket.Error) {
                bridge.connected = false
                bridge.micLevel = 0; bridge.ttsLevel = 0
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

    Timer {
        interval: 250; repeat: true; running: bridge.caption.length > 0
        onTriggered: if (!bridge.captionPinned && bridge._captionUntil > 0 && Date.now() >= bridge._captionUntil) { bridge.caption = ""; bridge._captionUntil = 0 }
    }
    Timer { id: retry; interval: 3000; onTriggered: bridge.reconnect() }
    Timer { interval: 45000; running: bridge.starting; onTriggered: bridge.starting = false }

    Component.onCompleted: reconnect()
}
