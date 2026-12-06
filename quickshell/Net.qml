pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Shared NetworkManager state (via nmcli). Event-driven: `nmcli monitor` pokes a
// debounced refresh whenever anything changes, so bar + panels stay in sync.
Singleton {
    id: root

    property bool radioOn: true
    property string netState: "loading"   // "wifi" | "ethernet" | "disconnected" | "loading"
    property string ssid: ""
    property int signal: 0

    property var networks: []              // [{ ssid, signal, secured, security, active, known }]
    property bool scanning: false
    property string connecting: ""         // ssid currently being brought up
    property string failed: ""             // ssid whose last attempt failed

    // ── terse-mode splitter: nmcli escapes ':' as '\:' inside values ──
    function splitTerse(line) {
        const out = []; let cur = ""
        for (let i = 0; i < line.length; i++) {
            const c = line[i]
            if (c === "\\" && i + 1 < line.length) { cur += line[++i]; continue }
            if (c === ":") { out.push(cur); cur = ""; continue }
            cur += c
        }
        out.push(cur)
        return out
    }

    function refresh()      { if (!statusProc.running) statusProc.running = true }
    function listNetworks() { if (!listProc.running) listProc.running = true }
    function rescan() {
        scanning = true
        run(["nmcli", "dev", "wifi", "rescan"], () => { rescanDone.restart() })
    }
    function setRadio(on) { run(["nmcli", "radio", "wifi", on ? "on" : "off"]) }

    function connect(net, password) {
        connecting = net.ssid
        failed = ""
        const cmd = net.known
            ? ["nmcli", "connection", "up", "id", net.ssid]
            : password
                ? ["nmcli", "dev", "wifi", "connect", net.ssid, "password", password]
                : ["nmcli", "dev", "wifi", "connect", net.ssid]
        run(cmd, (code) => {
            if (code !== 0) {
                root.failed = net.ssid
                // a fresh profile with a wrong password is useless — drop it
                if (!net.known && password)
                    Quickshell.execDetached(["nmcli", "connection", "delete", "id", net.ssid])
            }
            root.connecting = ""
        })
    }
    function disconnect(ssidName) { run(["nmcli", "connection", "down", "id", ssidName]) }
    function forget(ssidName)     { run(["nmcli", "connection", "delete", "id", ssidName]) }

    // ── action runner (one at a time is plenty here) ──
    property var _cb: null
    function run(cmd, cb) {
        _cb = cb || null
        actionProc.command = cmd
        actionProc.running = true
    }
    Process {
        id: actionProc
        onExited: (code) => {
            const cb = root._cb; root._cb = null
            if (cb) cb(code)
            root.refresh(); root.listNetworks()
        }
    }
    Timer { id: rescanDone; interval: 2500; onTriggered: { root.scanning = false; root.listNetworks() } }

    // ── status: radio, active connection, signal ──
    Process {
        id: statusProc
        running: true
        command: ["bash", "-c",
            "echo \"RADIO:$(nmcli radio wifi)\"; " +
            "nmcli -t -f TYPE,STATE,CONNECTION device status 2>/dev/null | grep -E '^(wifi|ethernet):connected:' | head -1 | sed 's/^/DEV:/'; " +
            "nmcli -t -f IN-USE,SIGNAL dev wifi list --rescan no 2>/dev/null | grep '^\\*' | head -1 | sed 's/^/SIG:/'"]
        stdout: StdioCollector {
            onStreamFinished: {
                let st = "disconnected", name = "", sig = 0
                for (const raw of text.split("\n")) {
                    if (raw.startsWith("RADIO:")) root.radioOn = raw.substring(6).trim() === "enabled"
                    else if (raw.startsWith("DEV:")) {
                        const p = root.splitTerse(raw.substring(4))
                        st = p[0]; name = p.slice(2).join(":")
                    } else if (raw.startsWith("SIG:")) {
                        sig = parseInt(root.splitTerse(raw.substring(4))[1]) || 0
                    }
                }
                root.netState = st; root.ssid = name; root.signal = sig
            }
        }
    }

    // ── visible + saved networks ──
    Process {
        id: listProc
        command: ["bash", "-c",
            "echo SAVED; nmcli -t -f NAME,TYPE connection show 2>/dev/null | grep ':802-11-wireless$'; " +
            "echo NETS; nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY dev wifi list --rescan no 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const saved = {}, nets = []
                let section = ""
                for (const raw of text.split("\n")) {
                    if (raw === "SAVED" || raw === "NETS") { section = raw; continue }
                    if (!raw) continue
                    const p = root.splitTerse(raw)
                    if (section === "SAVED") { saved[p[0]] = true; continue }
                    if (p.length < 4 || !p[1]) continue
                    const ssid = p[1]
                    const active = p[0] === "*"
                    const existing = nets.find(n => n.ssid === ssid)
                    if (existing) { if (active) existing.active = true; continue }
                    const sec = p[3]
                    nets.push({ ssid: ssid, signal: parseInt(p[2]) || 0, security: sec,
                                secured: sec !== "" && sec !== "--", active: active, known: false })
                }
                for (const n of nets) n.known = !!saved[n.ssid]
                nets.sort((a, b) => (b.active - a.active) || (b.known - a.known) || (b.signal - a.signal))
                root.networks = nets
            }
        }
    }

    // ── live updates ──
    Process {
        id: monitorProc
        running: true
        command: ["nmcli", "monitor"]
        stdout: SplitParser { onRead: debounce.restart() }
        onExited: monitorRestart.start()
    }
    Timer { id: monitorRestart; interval: 3000; onTriggered: monitorProc.running = true }
    Timer { id: debounce; interval: 400; onTriggered: { root.refresh(); root.listNetworks() } }
    // signal strength drifts without events — light poll
    Timer { interval: 15000; running: true; repeat: true; onTriggered: root.refresh() }

    function signalIcon(s) {
        if (s > 75) return "󰤨"
        if (s > 50) return "󰤥"
        if (s > 25) return "󰤢"
        return "󰤟"
    }
}
