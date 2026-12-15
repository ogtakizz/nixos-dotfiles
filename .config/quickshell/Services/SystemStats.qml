pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property bool monitoringEnabled: false
    property real cpuUsage: 0
    property real memoryUsage: 0
    property real usedMemoryGb: 0
    property string cpuTemperature: "--"
    property var processes: []
    property string errorMessage: ""

    property real _previousCpuTotal: -1
    property real _previousCpuIdle: -1
    property var _previousProcessTicks: ({})

    onMonitoringEnabledChanged: {
        if (!monitoringEnabled) {
            _previousCpuTotal = -1;
            _previousCpuIdle = -1;
            _previousProcessTicks = ({});
        }
    }

    readonly property string _collectorScript: [
        "import glob, json, os",
        "",
        "def read_text(path):",
        "    try:",
        "        with open(path, 'r', encoding='utf-8', errors='replace') as stream:",
        "            return stream.read().strip()",
        "    except (OSError, UnicodeError):",
        "        return ''",
        "",
        "cpu_line = next((line for line in read_text('/proc/stat').splitlines() if line.startswith('cpu ')), '')",
        "cpu_values = []",
        "if cpu_line:",
        "    try:",
        "        cpu_values = [int(value) for value in cpu_line.split()[1:]]",
        "    except ValueError:",
        "        cpu_values = []",
        "cpu_total = sum(cpu_values[:8]) if len(cpu_values) >= 4 else 0",
        "cpu_idle = sum(cpu_values[3:5]) if len(cpu_values) >= 5 else 0",
        "",
        "memory = {}",
        "for line in read_text('/proc/meminfo').splitlines():",
        "    if ':' not in line:",
        "        continue",
        "    key, value = line.split(':', 1)",
        "    fields = value.split()",
        "    if fields:",
        "        try:",
        "            memory[key] = int(fields[0])",
        "        except ValueError:",
        "            pass",
        "",
        "page_size = os.sysconf('SC_PAGE_SIZE')",
        "processes = []",
        "for path in glob.glob('/proc/[0-9]*/stat'):",
        "    try:",
        "        line = read_text(path)",
        "        close_paren = line.rfind(')')",
        "        open_paren = line.find('(')",
        "        if open_paren < 0 or close_paren <= open_paren:",
        "            continue",
        "        # comm is parenthesized and may contain spaces; parse numeric fields after its final ')'.",
        "        fields = line[close_paren + 2:].split()",
        "        if len(fields) < 22:",
        "            continue",
        "        pid = int(path.split('/')[2])",
        "        ticks = int(fields[11]) + int(fields[12])",
        "        rss_pages = max(0, int(fields[21]))",
        "        name = line[open_paren + 1:close_paren].replace('\\n', ' ').strip()",
        "        processes.append({'pid': pid, 'name': name or 'unknown', 'ticks': ticks, 'rss_kb': rss_pages * page_size // 1024})",
        "    except (OSError, ValueError, IndexError):",
        "        continue",
        "",
        "def sensor_temperature():",
        "    matches = []",
        "    sensor_names = ('coretemp', 'k10temp', 'x86_pkg_temp', 'zenpower', 'cpu', 'thermal')",
        "    for directory in sorted(glob.glob('/sys/class/hwmon/hwmon*')):",
        "        name = read_text(os.path.join(directory, 'name')).lower()",
        "        if not any(sensor in name for sensor in sensor_names):",
        "            continue",
        "        for input_path in sorted(glob.glob(os.path.join(directory, 'temp*_input'))):",
        "            raw = read_text(input_path)",
        "            if not raw:",
        "                continue",
        "            try:",
        "                value = float(raw)",
        "            except ValueError:",
        "                continue",
        "            label_path = input_path[:-6] + '_label'",
        "            label = read_text(label_path).lower()",
        "            priority = 0 if any(key in label for key in ('package', 'tctl', 'tdie', 'cpu')) else 1",
        "            matches.append((priority, value / 1000.0 if abs(value) > 1000 else value))",
        "    if matches:",
        "        matches.sort(key=lambda item: (item[0], -item[1]))",
        "        return round(matches[0][1])",
        "    for directory in sorted(glob.glob('/sys/class/thermal/thermal_zone*')):",
        "        zone_type = read_text(os.path.join(directory, 'type')).lower()",
        "        if not any(key in zone_type for key in ('cpu', 'x86', 'soc', 'pkg')):",
        "            continue",
        "        raw = read_text(os.path.join(directory, 'temp'))",
        "        try:",
        "            value = float(raw)",
        "        except ValueError:",
        "            continue",
        "        return round(value / 1000.0 if abs(value) > 1000 else value)",
        "    return None",
        "",
        "print(json.dumps({",
        "    'cpu_total': cpu_total,",
        "    'cpu_idle': cpu_idle,",
        "    'memory_total_kb': memory.get('MemTotal', 0),",
        "    'memory_available_kb': memory.get('MemAvailable'),",
        "    'temperature_c': sensor_temperature(),",
        "    'processes': processes",
        "}))"
    ].join("\n")

    function _consumeSample(sample) {
        const total = Number(sample.cpu_total);
        const idle = Number(sample.cpu_idle);
        const totalDelta = total - _previousCpuTotal;
        const idleDelta = idle - _previousCpuIdle;

        if (_previousCpuTotal >= 0 && totalDelta > 0) {
            cpuUsage = Math.max(0, Math.min(100, 100 * (1 - idleDelta / totalDelta)));
        }
        _previousCpuTotal = total;
        _previousCpuIdle = idle;

        const memoryTotal = Number(sample.memory_total_kb);
        const memoryAvailable = Number(sample.memory_available_kb);
        if (memoryTotal > 0 && sample.memory_available_kb !== null
                && sample.memory_available_kb !== undefined) {
            const used = Math.max(0, memoryTotal - memoryAvailable);
            memoryUsage = Math.max(0, Math.min(100, used * 100 / memoryTotal));
            usedMemoryGb = used / 1024 / 1024;
        }

        cpuTemperature = sample.temperature_c === null || sample.temperature_c === undefined
            ? "--" : Math.round(Number(sample.temperature_c)) + "°C";

        const previous = _previousProcessTicks;
        const nextTicks = ({});
        const grouped = ({});
        const rows = Array.isArray(sample.processes) ? sample.processes : [];
        for (let i = 0; i < rows.length; i++) {
            const process = rows[i];
            const pid = String(process.pid);
            const ticks = Number(process.ticks);
            const oldTicks = previous[pid];
            nextTicks[pid] = ticks;

            // Divide each process's sampled CPU ticks by aggregate CPU ticks across all cores.
            const cpuPercent = oldTicks !== undefined && totalDelta > 0 && ticks >= oldTicks
                ? 100 * (ticks - oldTicks) / totalDelta : 0;
            const name = String(process.name || "unknown");
            if (!grouped[name])
                grouped[name] = { name: name, cpuPercent: 0, rssKb: 0, processCount: 0 };
            grouped[name].cpuPercent += cpuPercent;
            grouped[name].rssKb += Math.max(0, Number(process.rss_kb) || 0);
            grouped[name].processCount += 1;
        }
        _previousProcessTicks = nextTicks;
        processes = Object.keys(grouped).map(name => grouped[name]);
        errorMessage = "";
    }

    Timer {
        interval: 2000
        repeat: true
        running: root.monitoringEnabled
        triggeredOnStart: true
        onTriggered: {
            if (!sampleProcess.running)
                sampleProcess.running = true;
        }
    }

    Process {
        id: sampleProcess
        command: ["python3", "-c", root._collectorScript]
        running: false
        stdout: StdioCollector { id: sampleOutput }
        stderr: StdioCollector { id: sampleError }

        onExited: (exitCode) => {
            if (exitCode !== 0) {
                root.errorMessage = sampleError.text.trim() || "System data is unavailable";
                console.warn("SystemStats: sample failed:", root.errorMessage);
                return;
            }

            let sample;
            try {
                sample = JSON.parse(sampleOutput.text);
            } catch (error) {
                root.errorMessage = "Could not parse system data";
                console.warn("SystemStats: invalid sample output:", String(error));
                return;
            }
            root._consumeSample(sample);
        }
    }
}
