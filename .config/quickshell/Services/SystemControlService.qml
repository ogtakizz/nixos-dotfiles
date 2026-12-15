pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property bool trayOpen: false
    property bool shutdownMenuOpen: false
    property var trayScreen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
    property string trayActionError: ""
    property string brightnessError: ""
    property string volumeError: ""
    property string networkError: ""
    property string bluetoothError: ""

    readonly property string userName: Quickshell.env("USER") || Quickshell.env("LOGNAME") || "user"
    readonly property string sessionId: Quickshell.env("XDG_SESSION_ID") || ""
    readonly property string windowManager: _windowManagerName()
    property string hostName: Quickshell.env("HOSTNAME") || "localhost"
    property string uptimeText: "Checking uptime…"
    property real brightnessPercent: 50
    property real fallbackVolumePercent: 50

    property var fallbackNetworks: []
    property var fallbackEthernetDevices: []
    property var _fallbackNetworkRows: []
    property var _fallbackKnownNetworks: []
    property bool fallbackWifiEnabled: true
    property bool fallbackBluetoothPowered: false
    property bool fallbackBluetoothScanning: false
    property var fallbackBluetoothDevices: []
    property string _pendingBluetoothPairAddress: ""
    property string _pendingNetworkPassword: ""
    property real _pendingBrightness: -1
    property real _pendingVolume: -1

    function _windowManagerName() {
        if (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE"))
            return "Hyprland";
        if (Quickshell.env("NIRI_SOCKET"))
            return "Niri";
        if (Quickshell.env("MANGOWC_SOCKET") || Quickshell.env("MANGO_SOCKET"))
            return "Mango";
        if (Quickshell.env("SWAYSOCK"))
            return "Sway";

        const desktop = Quickshell.env("XDG_CURRENT_DESKTOP")
            || Quickshell.env("XDG_SESSION_DESKTOP")
            || Quickshell.env("DESKTOP_SESSION")
            || "";
        if (!desktop)
            return "Unknown session";

        const name = desktop.split(":")[0].trim();
        return name.length > 0 ? name : "Unknown session";
    }

    function openTray(screen) {
        MenuService.setMenuOpen(false);
        NotificationService.setHubOpen(false);
        WallpaperService.pickerOpen = false;
        if (screen)
            trayScreen = screen;
        else if (Quickshell.screens.length > 0)
            trayScreen = Quickshell.screens[0];
        trayActionError = "";
        trayOpen = true;
        refreshBrightness();
        refreshUptime();
    }

    function setTrayOpen(open) {
        trayOpen = open;
        if (!open)
            trayActionError = "";
    }

    function toggleTray(screen) {
        if (trayOpen) {
            setTrayOpen(false);
            return;
        }
        openTray(screen);
    }

    function refreshUptime() {
        if (!uptimeProcess.running)
            uptimeProcess.running = true;
    }

    function _formatUptime(seconds) {
        let remaining = Math.max(0, Math.floor(seconds));
        const days = Math.floor(remaining / 86400);
        remaining %= 86400;
        const hours = Math.floor(remaining / 3600);
        remaining %= 3600;
        const minutes = Math.floor(remaining / 60);
        if (days > 0)
            return days + "d " + hours + "h";
        if (hours > 0)
            return hours + "h " + minutes + "m";
        return minutes + "m";
    }

    function runPowerAction(action) {
        PowerActions.runAction(action);
    }

    function refreshBrightness() {
        if (brightnessReadProcess.running || brightnessWriteProcess.running)
            return;
        brightnessReadProcess.running = true;
    }

    function setBrightness(value) {
        _pendingBrightness = Math.round(Math.max(0, Math.min(100, value)));
        brightnessWriteTimer.restart();
    }

    function _writePendingBrightness() {
        if (_pendingBrightness < 0)
            return;
        if (brightnessWriteProcess.running) {
            brightnessWriteTimer.restart();
            return;
        }

        const value = _pendingBrightness;
        _pendingBrightness = -1;
        brightnessError = "";
        brightnessWriteProcess.command = ["brightnessctl", "set", value + "%"];
        brightnessWriteProcess.running = true;
    }

    function refreshFallbackVolume() {
        if (!volumeReadProcess.running && !volumeWriteProcess.running)
            volumeReadProcess.running = true;
    }

    function setFallbackVolume(value) {
        _pendingVolume = Math.round(Math.max(0, Math.min(100, value)));
        volumeWriteTimer.restart();
    }

    function _writePendingVolume() {
        if (_pendingVolume < 0)
            return;
        if (volumeWriteProcess.running) {
            volumeWriteTimer.restart();
            return;
        }

        const value = _pendingVolume;
        _pendingVolume = -1;
        volumeError = "";
        volumeWriteProcess.command = [
            "wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", (value / 100).toFixed(2)
        ];
        volumeWriteProcess.running = true;
    }

    function refreshFallbackNetworks() {
        if (!networkListProcess.running)
            networkListProcess.running = true;
        if (!networkProfilesProcess.running)
            networkProfilesProcess.running = true;
        if (!networkDevicesProcess.running)
            networkDevicesProcess.running = true;
        if (!networkRadioReadProcess.running)
            networkRadioReadProcess.running = true;
    }

    function setFallbackWifiEnabled(enabled) {
        if (networkActionProcess.running) {
            networkError = "A network operation is already running";
            return;
        }
        _currentNetworkAction = "wifi";
        networkError = "";
        networkActionProcess.command = ["nmcli", "radio", "wifi", enabled ? "on" : "off"];
        networkActionProcess.running = true;
    }

    function _parseNmcliRow(line) {
        const fields = [];
        let field = "";
        let escaped = false;
        for (let i = 0; i < line.length; i++) {
            const character = line.charAt(i);
            if (escaped) {
                field += character;
                escaped = false;
            } else if (character === "\\") {
                escaped = true;
            } else if (character === ":") {
                fields.push(field);
                field = "";
            } else {
                field += character;
            }
        }
        fields.push(field);
        return fields;
    }

    function _parseFallbackNetworks(text) {
        const entries = [];
        const lines = String(text || "").split(/\r?\n/);
        for (let i = 0; i < lines.length; i++) {
            if (!lines[i].trim())
                continue;
            const fields = _parseNmcliRow(lines[i]);
            if (fields.length < 4 || !fields[1])
                continue;
            entries.push({
                active: fields[0] === "*",
                name: fields[1],
                signal: Number(fields[2]) || 0,
                security: fields[3]
            });
        }
        return entries;
    }

    function _updateFallbackNetworks() {
        fallbackNetworks = _fallbackNetworkRows.map(entry => ({
            active: entry.active,
            name: entry.name,
            signal: entry.signal,
            security: entry.security,
            known: _fallbackKnownNetworks.indexOf(entry.name) !== -1
        }));
    }

    function connectFallbackNetwork(name, known, security, password) {
        if (networkActionProcess.running) {
            networkError = "A network operation is already running";
            return;
        }
        if (!name) {
            networkError = "The network has no visible name";
            return;
        }

        let command;
        if (known) {
            command = ["nmcli", "device", "wifi", "connect", name];
        } else if (!security || security === "--") {
            command = ["nmcli", "device", "wifi", "connect", name];
        } else if (password) {
            _pendingNetworkPassword = password;
            command = ["nmcli", "--ask", "device", "wifi", "connect", name];
        } else {
            networkError = "A password is required to connect to this network";
            return;
        }

        _currentNetworkAction = "connect";
        networkError = "";
        networkActionProcess.command = command;
        networkActionProcess.running = true;
    }

    function refreshFallbackBluetooth() {
        if (!bluetoothShowProcess.running)
            bluetoothShowProcess.running = true;
        if (!bluetoothDevicesProcess.running)
            bluetoothDevicesProcess.running = true;
        if (!bluetoothPairedProcess.running)
            bluetoothPairedProcess.running = true;
    }

    function setFallbackBluetoothPowered(enabled) {
        _runBluetoothCommand(["bluetoothctl", "power", enabled ? "on" : "off"], "power");
    }

    function setFallbackBluetoothScanning(enabled) {
        _runBluetoothCommand(["bluetoothctl", "scan", enabled ? "on" : "off"], "scan");
    }

    function connectFallbackBluetooth(address, paired) {
        if (!address) {
            bluetoothError = "Bluetooth device has no address";
            return;
        }
        if (bluetoothActionProcess.running) {
            bluetoothError = "A Bluetooth operation is already running";
            return;
        }
        _pendingBluetoothPairAddress = paired ? "" : address;
        _runBluetoothCommand(
            ["bluetoothctl", paired ? "connect" : "pair", address],
            paired ? "connect" : "pair"
        );
    }

    function _runBluetoothCommand(command, action) {
        if (bluetoothActionProcess.running) {
            bluetoothError = "A Bluetooth operation is already running";
            return;
        }
        _currentBluetoothAction = action;
        bluetoothError = "";
        bluetoothActionProcess.command = command;
        bluetoothActionProcess.running = true;
    }

    function _parseBluetoothDevices(text, pairedText) {
        const pairedAddresses = {};
        const pairedLines = String(pairedText || "").split(/\r?\n/);
        for (let i = 0; i < pairedLines.length; i++) {
            const pairedMatch = pairedLines[i].match(/^Device\s+([0-9A-F:]+)/i);
            if (pairedMatch)
                pairedAddresses[pairedMatch[1].toUpperCase()] = true;
        }

        const entries = [];
        const lines = String(text || "").split(/\r?\n/);
        for (let i = 0; i < lines.length; i++) {
            const match = lines[i].match(/^Device\s+([0-9A-F:]+)\s+(.+)$/i);
            if (!match)
                continue;
            entries.push({
                address: match[1],
                name: match[2].trim(),
                paired: !!pairedAddresses[match[1].toUpperCase()]
            });
        }
        return entries;
    }

    property string _currentNetworkAction: ""
    property string _currentBluetoothAction: ""

    Component.onCompleted: {
        hostnameProcess.running = true;
        refreshUptime();
        refreshBrightness();
    }

    Timer {
        interval: 60000
        repeat: true
        running: true
        onTriggered: root.refreshUptime()
    }

    Timer {
        id: brightnessWriteTimer
        interval: 180
        repeat: false
        onTriggered: root._writePendingBrightness()
    }

    Timer {
        id: volumeWriteTimer
        interval: 180
        repeat: false
        onTriggered: root._writePendingVolume()
    }

    Process {
        id: hostnameProcess
        command: ["hostname"]
        running: false
        stdout: StdioCollector { id: hostnameOutput }
        stderr: StdioCollector { id: hostnameErrorOutput }
        onExited: (exitCode) => {
            if (exitCode === 0 && hostnameOutput.text.trim())
                root.hostName = hostnameOutput.text.trim();
            else if (exitCode !== 0)
                console.warn("SystemControlService: hostname lookup failed:", hostnameErrorOutput.text.trim());
        }
    }

    Process {
        id: uptimeProcess
        command: ["cat", "/proc/uptime"]
        running: false
        stdout: StdioCollector { id: uptimeOutput }
        stderr: StdioCollector { id: uptimeErrorOutput }
        onExited: (exitCode) => {
            if (exitCode !== 0) {
                root.uptimeText = "Uptime unavailable";
                console.warn("SystemControlService: uptime lookup failed:", uptimeErrorOutput.text.trim());
                return;
            }
            const seconds = Number(uptimeOutput.text.trim().split(/\s+/)[0]);
            if (Number.isFinite(seconds))
                root.uptimeText = root._formatUptime(seconds);
            else
                root.uptimeText = "Uptime unavailable";
        }
    }

    Process {
        id: brightnessReadProcess
        command: ["brightnessctl", "-m", "info"]
        running: false
        stdout: StdioCollector { id: brightnessReadOutput }
        stderr: StdioCollector { id: brightnessReadErrorOutput }
        onExited: (exitCode) => {
            if (exitCode !== 0) {
                root.brightnessError = brightnessReadErrorOutput.text.trim()
                    || "Brightness control is unavailable";
                return;
            }
            const match = brightnessReadOutput.text.match(/(?:^|,)(\d+(?:\.\d+)?)%/m);
            if (!match) {
                root.brightnessError = "Could not read the current brightness";
                return;
            }
            root.brightnessPercent = Number(match[1]);
            root.brightnessError = "";
        }
    }

    Process {
        id: brightnessWriteProcess
        running: false
        stdout: StdioCollector { id: brightnessWriteOutput }
        stderr: StdioCollector { id: brightnessWriteErrorOutput }
        onExited: (exitCode) => {
            if (exitCode !== 0) {
                root.brightnessError = brightnessWriteErrorOutput.text.trim()
                    || "Unable to change brightness";
                console.warn("SystemControlService: brightness change failed:", root.brightnessError);
            } else {
                root.brightnessError = "";
                root.refreshBrightness();
            }
            if (root._pendingBrightness >= 0)
                brightnessWriteTimer.start();
        }
    }

    Process {
        id: volumeReadProcess
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]
        running: false
        stdout: StdioCollector { id: volumeReadOutput }
        stderr: StdioCollector { id: volumeReadErrorOutput }
        onExited: (exitCode) => {
            if (exitCode !== 0) {
                root.volumeError = volumeReadErrorOutput.text.trim()
                    || "Output volume is unavailable";
                return;
            }
            const match = volumeReadOutput.text.match(/Volume:\s*([0-9.]+)/);
            if (!match) {
                root.volumeError = "Could not read the output volume";
                return;
            }
            root.fallbackVolumePercent = Math.max(0, Math.min(100, Number(match[1]) * 100));
            root.volumeError = "";
        }
    }

    Process {
        id: volumeWriteProcess
        running: false
        stdout: StdioCollector { id: volumeWriteOutput }
        stderr: StdioCollector { id: volumeWriteErrorOutput }
        onExited: (exitCode) => {
            if (exitCode !== 0) {
                root.volumeError = volumeWriteErrorOutput.text.trim()
                    || "Unable to change output volume";
                console.warn("SystemControlService: volume change failed:", root.volumeError);
            } else {
                root.volumeError = "";
                root.refreshFallbackVolume();
            }
            if (root._pendingVolume >= 0)
                volumeWriteTimer.start();
        }
    }

    Process {
        id: networkListProcess
        command: ["nmcli", "-t", "--escape", "yes", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "device", "wifi", "list"]
        running: false
        stdout: StdioCollector { id: networkListOutput }
        stderr: StdioCollector { id: networkListErrorOutput }
        onExited: (exitCode) => {
            if (exitCode !== 0) {
                root.networkError = networkListErrorOutput.text.trim()
                    || "NetworkManager command fallback is unavailable";
                console.warn("SystemControlService: fallback network scan failed:", root.networkError);
                return;
            }
            root._fallbackNetworkRows = root._parseFallbackNetworks(networkListOutput.text);
            root._updateFallbackNetworks();
            root.networkError = "";
        }
    }

    Process {
        id: networkProfilesProcess
        command: ["nmcli", "-g", "802-11-wireless.ssid", "connection", "show"]
        running: false
        stdout: StdioCollector { id: networkProfilesOutput }
        stderr: StdioCollector { id: networkProfilesErrorOutput }
        onExited: (exitCode) => {
            if (exitCode !== 0) {
                root.networkError = networkProfilesErrorOutput.text.trim()
                    || "Could not read saved Wi-Fi networks";
                root._updateFallbackNetworks();
                return;
            }
            root._fallbackKnownNetworks = networkProfilesOutput.text
                .split(/\r?\n/)
                .map(ssid => ssid.trim())
                .filter(ssid => ssid && ssid !== "--");
            root._updateFallbackNetworks();
        }
    }

    Process {
        id: networkRadioReadProcess
        command: ["nmcli", "-t", "-f", "WIFI", "general"]
        running: false
        stdout: StdioCollector { id: networkRadioReadOutput }
        stderr: StdioCollector { id: networkRadioReadErrorOutput }
        onExited: (exitCode) => {
            if (exitCode !== 0) {
                root.networkError = networkRadioReadErrorOutput.text.trim()
                    || "Could not read Wi-Fi radio state";
                return;
            }
            root.fallbackWifiEnabled = networkRadioReadOutput.text.trim().toLowerCase() === "enabled";
        }
    }

    Process {
        id: networkDevicesProcess
        command: ["nmcli", "-t", "--escape", "yes", "-f", "DEVICE,TYPE,STATE,CONNECTION", "device", "status"]
        running: false
        stdout: StdioCollector { id: networkDevicesOutput }
        stderr: StdioCollector { id: networkDevicesErrorOutput }
        onExited: (exitCode) => {
            if (exitCode !== 0) {
                if (!root.networkApiAvailable)
                    root.networkError = networkDevicesErrorOutput.text.trim()
                        || "Could not read Ethernet device state";
                return;
            }

            const devices = [];
            const lines = networkDevicesOutput.text.split(/\r?\n/);
            for (let i = 0; i < lines.length; i++) {
                if (!lines[i].trim())
                    continue;
                const fields = root._parseNmcliRow(lines[i]);
                if (fields.length < 4 || fields[1] !== "ethernet")
                    continue;
                devices.push({
                    name: fields[0],
                    state: fields[2],
                    connection: fields[3]
                });
            }
            root.fallbackEthernetDevices = devices;
        }
    }

    Process {
        id: networkActionProcess
        running: false
        stdinEnabled: true
        stdout: StdioCollector { id: networkActionOutput }
        stderr: StdioCollector { id: networkActionErrorOutput }
        onStarted: {
            if (root._pendingNetworkPassword) {
                write(root._pendingNetworkPassword + "\n");
                root._pendingNetworkPassword = "";
            }
        }
        onExited: (exitCode) => {
            root._pendingNetworkPassword = "";
            if (exitCode !== 0) {
                root.networkError = networkActionErrorOutput.text.trim()
                    || "Network connection failed with exit code " + exitCode;
                console.warn("SystemControlService: fallback network action failed:", root.networkError);
            } else {
                root.networkError = "";
                root.refreshFallbackNetworks();
                if (root._currentNetworkAction === "wifi")
                    networkRadioReadProcess.running = true;
            }
        }
    }

    Process {
        id: bluetoothShowProcess
        command: ["bluetoothctl", "show"]
        running: false
        stdout: StdioCollector { id: bluetoothShowOutput }
        stderr: StdioCollector { id: bluetoothShowErrorOutput }
        onExited: (exitCode) => {
            if (exitCode !== 0) {
                root.bluetoothError = bluetoothShowErrorOutput.text.trim()
                    || "BlueZ command fallback is unavailable";
                return;
            }
            root.fallbackBluetoothPowered = /Powered:\s+yes/i.test(bluetoothShowOutput.text);
            root.fallbackBluetoothScanning = /Discovering:\s+yes/i.test(bluetoothShowOutput.text);
            root.bluetoothError = "";
        }
    }

    Process {
        id: bluetoothDevicesProcess
        command: ["bluetoothctl", "devices"]
        running: false
        stdout: StdioCollector { id: bluetoothDevicesOutput }
        stderr: StdioCollector { id: bluetoothDevicesErrorOutput }
        onExited: (exitCode) => {
            if (exitCode !== 0) {
                root.bluetoothError = bluetoothDevicesErrorOutput.text.trim()
                    || "Could not list Bluetooth devices";
                return;
            }
            root.fallbackBluetoothDevices = root._parseBluetoothDevices(
                bluetoothDevicesOutput.text,
                bluetoothPairedOutput.text
            );
        }
    }

    Process {
        id: bluetoothPairedProcess
        command: ["bluetoothctl", "devices", "Paired"]
        running: false
        stdout: StdioCollector { id: bluetoothPairedOutput }
        stderr: StdioCollector { id: bluetoothPairedErrorOutput }
        onExited: (exitCode) => {
            if (exitCode !== 0) {
                root.bluetoothError = bluetoothPairedErrorOutput.text.trim()
                    || "Could not list paired Bluetooth devices";
                return;
            }
            if (!bluetoothDevicesProcess.running)
                root.fallbackBluetoothDevices = root._parseBluetoothDevices(
                    bluetoothDevicesOutput.text,
                    bluetoothPairedOutput.text
                );
        }
    }

    Process {
        id: bluetoothActionProcess
        running: false
        stdout: StdioCollector { id: bluetoothActionOutput }
        stderr: StdioCollector { id: bluetoothActionErrorOutput }
        onExited: (exitCode) => {
            if (exitCode !== 0) {
                root.bluetoothError = bluetoothActionErrorOutput.text.trim()
                    || "Bluetooth operation failed with exit code " + exitCode;
                console.warn("SystemControlService: fallback Bluetooth operation failed:", root.bluetoothError);
                root._pendingBluetoothPairAddress = "";
                return;
            }

            if (root._currentBluetoothAction === "pair" && root._pendingBluetoothPairAddress) {
                const address = root._pendingBluetoothPairAddress;
                root._pendingBluetoothPairAddress = "";
                root._runBluetoothCommand(["bluetoothctl", "connect", address], "connect");
                return;
            }
            root.bluetoothError = "";
            root.refreshFallbackBluetooth();
        }
    }

    IpcHandler {
        target: "system"

        function toggle(): void {
            root.toggleTray();
        }

        function open(): void {
            root.openTray();
        }

        function close(): void {
            root.setTrayOpen(false);
        }
    }
}
