pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Shared system stats: cpu %, memory, disk, cpu temperature, network rate,
// uptime and a short cpu history for graphs. Polls every 2 s.
Singleton {
    id: root

    property real cpu: 0                 // %
    property var cpuHistory: []          // last 60 samples
    property real memUsed: 0             // GiB
    property real memTotal: 0
    readonly property real mem: memTotal > 0 ? 100 * memUsed / memTotal : 0
    property real diskUsed: 0            // GiB
    property real diskTotal: 0
    readonly property real disk: diskTotal > 0 ? 100 * diskUsed / diskTotal : 0
    property real temp: 0                // °C
    property real rx: 0                  // bytes/s
    property real tx: 0
    property string uptime: ""
    property string load: ""

    property real _idle: 0
    property real _total: 0
    property real _rx: -1
    property real _tx: -1
    property string tempPath: ""

    function fmtRate(b) {
        if (b > 1048576) return (b / 1048576).toFixed(1) + " MB/s"
        if (b > 1024)    return (b / 1024).toFixed(0) + " KB/s"
        return Math.round(b) + " B/s"
    }

    FileView {
        id: stat; path: "/proc/stat"
        onLoaded: {
            const p = text().split("\n")[0].split(/\s+/).slice(1).map(Number)
            const idle = p[3] + (p[4] || 0), total = p.reduce((a, b) => a + b, 0)
            if (root._total > 0 && total > root._total) {
                root.cpu = Math.max(0, Math.min(100, 100 * (1 - (idle - root._idle) / (total - root._total))))
                const h = root.cpuHistory.slice(-59); h.push(root.cpu); root.cpuHistory = h
            }
            root._idle = idle; root._total = total
        }
    }
    FileView {
        id: meminfo; path: "/proc/meminfo"
        onLoaded: {
            const t = text()
            const tot = parseFloat(t.match(/MemTotal:\s+(\d+)/)[1])
            const av = parseFloat(t.match(/MemAvailable:\s+(\d+)/)[1])
            root.memTotal = tot / 1048576; root.memUsed = (tot - av) / 1048576
        }
    }
    FileView {
        id: netdev; path: "/proc/net/dev"
        onLoaded: {
            let r = 0, s = 0
            for (const line of text().split("\n").slice(2)) {
                const m = line.trim().split(/[:\s]+/)
                if (m.length < 10 || m[0] === "lo" || m[0].startsWith("docker") || m[0].startsWith("veth")) continue
                r += Number(m[1]); s += Number(m[9])
            }
            if (root._rx >= 0) { root.rx = (r - root._rx) / 2; root.tx = (s - root._tx) / 2 }
            root._rx = r; root._tx = s
        }
    }
    FileView {
        id: upf; path: "/proc/uptime"
        onLoaded: {
            const sec = parseFloat(text().split(" ")[0])
            const d = Math.floor(sec / 86400), h = Math.floor(sec % 86400 / 3600), m = Math.floor(sec % 3600 / 60)
            root.uptime = (d ? d + (d === 1 ? " day, " : " days, ") : "") + (h ? h + (h === 1 ? " hour" : " hours") : m + " min")
        }
    }
    FileView {
        id: loadf; path: "/proc/loadavg"
        onLoaded: root.load = text().split(" ").slice(0, 3).join("  ")
    }
    FileView {
        id: tempf; path: root.tempPath
        onLoaded: root.temp = parseInt(text()) / 1000
    }

    // find the CPU sensor once (AMD k10temp / Intel coretemp, else first thermal zone)
    Process {
        running: true
        command: ["sh", "-c", "for h in /sys/class/hwmon/hwmon*; do n=$(cat $h/name); case $n in k10temp|coretemp|zenpower) echo $h/temp1_input; exit;; esac; done; echo /sys/class/thermal/thermal_zone0/temp"]
        stdout: StdioCollector { onStreamFinished: root.tempPath = text.trim() }
    }

    Process {
        id: dfProc
        running: true
        command: ["df", "-P", "-B1", "/"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().split("\n")[1].split(/\s+/)
                root.diskTotal = Number(p[1]) / 1073741824; root.diskUsed = Number(p[2]) / 1073741824
            }
        }
    }

    Timer {
        interval: 2000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: { stat.reload(); meminfo.reload(); netdev.reload(); upf.reload(); loadf.reload(); if (root.tempPath) tempf.reload() }
    }
    Timer { interval: 60000; running: true; repeat: true; onTriggered: dfProc.running = true }
}
