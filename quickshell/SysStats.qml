pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Shared system stats: cpu %, memory, disk, cpu temperature, network rate,
// uptime and a short cpu history for graphs. Polls every 2 s.
Singleton {
    id: root

    property real cpu: 0                 // %
    property var cpuHistory: []          // last 60 samples, like the ones below
    property var memHistory: []
    property var rxHistory: []
    property var txHistory: []
    function _push(list, v) { const h = list.slice(-59); h.push(v); return h }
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
    property real _netAt: 0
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
                root.cpuHistory = root._push(root.cpuHistory, root.cpu)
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
            root.memHistory = root._push(root.memHistory, root.mem)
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
            // real time between samples (longer after suspend); a counter that went
            // backwards means an interface left, which isn't traffic
            const now = Date.now(), dt = (now - root._netAt) / 1000
            if (root._rx >= 0 && dt > 0) { root.rx = Math.max(0, r - root._rx) / dt; root.tx = Math.max(0, s - root._tx) / dt
                root.rxHistory = root._push(root.rxHistory, root.rx); root.txHistory = root._push(root.txHistory, root.tx) }
            root._rx = r; root._tx = s; root._netAt = now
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

    // the busiest apps, only while the Performance tab is open. `top` compares two
    // samples; processes with the same name are added up, % is of the whole processor;
    // kernel threads (no memory of their own) are left out
    property bool watchApps: false
    property var apps: []                // [{ name, cpu, gib }]
    onWatchAppsChanged: if (watchApps) topProc.running = true
    Timer { interval: 2500; repeat: true; running: root.watchApps; onTriggered: topProc.running = true }
    Process {
        id: topProc
        command: ["sh", "-c", "LC_ALL=C top -b -n2 -d0.8 -w 256 | awk -v n=$(nproc) '/^top -/{r++} r==2 && $1 ~ /^[0-9]+$/ && $6 != \"0\" && $12 != \"top\" { s=$12; for (i=13;i<=NF;i++) s=s\" \"$i; c[s]+=$9/n; m[s]+=$10 } END { for (s in c) printf \"%.2f\\t%.2f\\t%s\\n\", c[s], m[s], s }' | sort -rn | head -5"]
        stdout: StdioCollector {
            onStreamFinished: {
                const rows = text.trim().split("\n").map(l => l.split("\t")).filter(p => p.length === 3)
                if (rows.length) root.apps = rows.map(p => ({ name: p[2], cpu: Number(p[0]), gib: Number(p[1]) / 100 * root.memTotal }))
            }
        }
    }

    Timer {
        interval: 2000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: { stat.reload(); meminfo.reload(); netdev.reload(); upf.reload(); loadf.reload(); if (root.tempPath) tempf.reload() }
    }
    Timer { interval: 60000; running: true; repeat: true; onTriggered: dfProc.running = true }
}
