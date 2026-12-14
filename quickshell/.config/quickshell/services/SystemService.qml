pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property real memoryPercentage: 0
    property real memoryUsedGiB: 0
    property real memoryTotalGiB: 0
    property var topMemoryPrograms: []
    property bool memoryProgramsBusy: false
    property string uptime: ""
    property string kernel: ""

    // Telemetry. CPU is sampled every 2 s all the time (one /proc read) so the graph has history the
    // moment a menu opens; temperatures, disk and processes refresh only while `detailed` is set.
    readonly property bool detailed: PopupManager.activePopup === "control" || PopupManager.activePopup === "system"
    readonly property int historyLength: 60
    property real cpuPercentage: 0
    property var cpuHistory: []
    property var corePercentages: []
    property var previousCpuTimes: []
    property string loadAverage: ""
    property real swapUsedGiB: 0
    property real swapTotalGiB: 0
    property real diskUsedGiB: 0
    property real diskTotalGiB: 0
    property real cpuTemperature: -1
    property real nvmeTemperature: -1
    property real boardTemperature: -1
    property real wifiTemperature: -1
    property real cpuFrequencyGHz: 0
    // [{ pid, name, cpu (share of all threads, %), memoryKiB }]
    property var processes: []
    property string processSort: "cpu"
    readonly property var sortedProcesses: processes.slice().sort((a, b) => processSort === "memory" ? b.memoryKiB - a.memoryKiB : b.cpu - a.cpu)

    function formatMemory(memoryKiB: real): string {
        if (memoryKiB >= 1048576)
            return (memoryKiB / 1048576).toFixed(1) + " GiB";
        return Math.max(0, Math.round(memoryKiB / 1024)) + " MiB";
    }

    function refreshTopMemoryPrograms(): void {
        if (!memoryProcess.running)
            memoryProcess.exec(["ps", "-eo", "pss=,comm="]);
    }

    function updateTopMemoryPrograms(output: string): void {
        const memoryByProgram = {};
        for (const line of output.split("\n")) {
            const match = line.match(/^\s*(\d+)\s+(.+?)\s*$/);
            if (!match)
                continue;

            const pssKiB = Number(match[1]);
            const name = match[2];
            if (Number.isFinite(pssKiB) && name.length > 0)
                memoryByProgram[name] = (memoryByProgram[name] || 0) + pssKiB;
        }

        const programs = [];
        for (const name in memoryByProgram)
            programs.push({ name: name, pssKiB: memoryByProgram[name] });
        programs.sort((first, second) => second.pssKiB - first.pssKiB);
        topMemoryPrograms = programs.slice(0, 10);
    }

    function formatKiB(kib: real): string {
        if (kib >= 1048576)
            return (kib / 1048576).toFixed(1) + "G";
        if (kib >= 1024)
            return Math.round(kib / 1024) + "M";
        return Math.round(kib) + "K";
    }

    function updateCpu(contents: string): void {
        const lines = contents.split("\n").filter(line => /^cpu\d* /.test(line));
        const times = lines.map(line => {
            const fields = line.trim().split(/\s+/).slice(1, 9).map(Number);
            const idle = fields[3] + fields[4];
            const total = fields.reduce((sum, value) => sum + value, 0);
            return { idle: idle, total: total };
        });
        if (previousCpuTimes.length === times.length) {
            const usage = times.map((time, index) => {
                const totalDelta = time.total - previousCpuTimes[index].total;
                const idleDelta = time.idle - previousCpuTimes[index].idle;
                return totalDelta > 0 ? Math.max(0, Math.min(100, (1 - idleDelta / totalDelta) * 100)) : 0;
            });
            cpuPercentage = usage[0];
            corePercentages = usage.slice(1);
            cpuHistory = cpuHistory.concat([usage[0]]).slice(-historyLength);
        }
        previousCpuTimes = times;
    }

    function updateLoad(contents: string): void {
        loadAverage = contents.split(" ").slice(0, 3).join(" ");
    }

    function updateSensors(output: string): void {
        for (const line of output.split("\n")) {
            const match = line.match(/^(\S+)\s+(\d+)$/);
            if (!match)
                continue;
            const celsius = Number(match[2]) / 1000;
            if (match[1] === "coretemp" || match[1] === "k10temp")
                cpuTemperature = celsius;
            else if (match[1] === "nvme")
                nvmeTemperature = celsius;
            else if (match[1] === "acpitz")
                boardTemperature = celsius;
            else if (match[1].startsWith("iwlwifi"))
                wifiTemperature = celsius;
            else if (match[1] === "mhz")
                cpuFrequencyGHz = Number(match[2]) / 1000000;
        }
    }

    function updateDisk(output: string): void {
        const fields = output.trim().split("\n").pop().trim().split(/\s+/).map(Number);
        if (fields.length >= 2 && fields.every(Number.isFinite)) {
            diskTotalGiB = fields[0] / 1073741824;
            diskUsedGiB = fields[1] / 1073741824;
        }
    }

    // Parses the second frame of `top -b -n 2`, which holds usage over the sampling interval.
    function updateProcesses(output: string): void {
        const frames = output.split(/^top - /m);
        const frame = frames[frames.length - 1];
        const threads = Math.max(1, corePercentages.length);
        const result = [];
        let inTable = false;
        for (const line of frame.split("\n")) {
            if (/^\s*PID\s/.test(line)) {
                inTable = true;
                continue;
            }
            if (!inTable)
                continue;
            const fields = line.trim().split(/\s+/);
            if (fields.length < 12)
                continue;
            const name = fields.slice(11).join(" ");
            if (name === "top")
                continue;
            result.push({ pid: fields[0], name: name, cpu: Number(fields[8]) / threads, memoryKiB: Number(fields[5]) || 0 });
        }
        processes = result.slice(0, 40);
    }

    function updateMemory(contents: string): void {
        const values = {};
        for (const line of contents.split("\n")) {
            const match = line.match(/^([^:]+):\s+(\d+)/);
            if (match)
                values[match[1]] = Number(match[2]);
        }

        const totalKiB = values.MemTotal || 0;
        const availableKiB = values.MemAvailable || 0;
        if (totalKiB <= 0)
            return;

        const usedKiB = totalKiB - availableKiB;
        memoryPercentage = usedKiB / totalKiB;
        memoryUsedGiB = usedKiB / 1048576;
        memoryTotalGiB = totalKiB / 1048576;
        swapTotalGiB = (values.SwapTotal || 0) / 1048576;
        swapUsedGiB = ((values.SwapTotal || 0) - (values.SwapFree || 0)) / 1048576;
    }

    function updateUptime(contents: string): void {
        const seconds = Math.floor(Number(contents.split(" ")[0]));
        if (!Number.isFinite(seconds))
            return;
        const days = Math.floor(seconds / 86400);
        const hours = Math.floor(seconds % 86400 / 3600);
        const minutes = Math.floor(seconds % 3600 / 60);
        uptime = "up " + (days > 0 ? days + "d " : "") + (days > 0 || hours > 0 ? hours + "h " : "") + minutes + "m";
    }

    FileView {
        id: uptimeFile
        path: "/proc/uptime"
        preload: true
        printErrors: false
        onLoaded: root.updateUptime(text())
    }

    FileView {
        id: memoryFile
        path: "/proc/meminfo"
        preload: true
        printErrors: false
        onLoaded: root.updateMemory(text())
    }

    FileView {
        id: statFile
        path: "/proc/stat"
        preload: true
        printErrors: false
        onLoaded: root.updateCpu(text())
    }

    FileView {
        id: loadFile
        path: "/proc/loadavg"
        preload: true
        printErrors: false
        onLoaded: root.updateLoad(text())
    }

    FileView {
        path: "/proc/sys/kernel/osrelease"
        preload: true
        printErrors: false
        onLoaded: root.kernel = text().trim().replace(/-arch.*$/, "")
    }

    Process {
        id: sensorProcess
        command: ["sh", "-c", "for d in /sys/class/hwmon/hwmon*; do [ -r \"$d/temp1_input\" ] && printf '%s %s\\n' \"$(cat \"$d/name\")\" \"$(cat \"$d/temp1_input\")\"; done; printf 'mhz %s\\n' \"$(cat /sys/devices/system/cpu/cpu*/cpufreq/scaling_cur_freq 2>/dev/null | awk '{s+=$1;n++} END {if (n) printf \"%d\", s/n}')\""]
        stdout: StdioCollector { onStreamFinished: root.updateSensors(text) }
    }

    Process {
        id: diskProcess
        command: ["df", "-B1", "--output=size,used", "/"]
        stdout: StdioCollector { onStreamFinished: root.updateDisk(text) }
    }

    Process {
        id: processProcess
        command: ["top", "-b", "-n", "2", "-d", "1", "-o", "%CPU", "-w", "512"]
        environment: ({ LC_ALL: "C" })
        stdout: StdioCollector { onStreamFinished: root.updateProcesses(text) }
    }

    Timer {
        interval: 2000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: {
            statFile.reload();
            if (root.detailed) {
                loadFile.reload();
                memoryFile.reload();
                if (!sensorProcess.running)
                    sensorProcess.running = true;
            }
        }
    }

    Timer {
        interval: 4000
        repeat: true
        running: root.detailed
        triggeredOnStart: true
        onTriggered: {
            if (!processProcess.running)
                processProcess.running = true;
            if (!diskProcess.running)
                diskProcess.running = true;
            uptimeFile.reload();
        }
    }

    Process {
        id: memoryProcess

        stdout: StdioCollector { id: memoryOutput }

        onRunningChanged: root.memoryProgramsBusy = running
        onExited: function(exitCode) {
            if (exitCode === 0)
                root.updateTopMemoryPrograms(memoryOutput.text);
        }
    }

    Timer {
        interval: 10000
        repeat: true
        running: true
        onTriggered: {
            memoryFile.reload();
            uptimeFile.reload();
        }
    }
}
