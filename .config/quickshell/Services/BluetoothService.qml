pragma Singleton

import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    readonly property bool apiAvailable: Bluetooth.defaultAdapter !== null
    readonly property var adapter: Bluetooth.defaultAdapter

    readonly property bool powered: apiAvailable ? adapter.enabled : fallbackPowered
    readonly property bool scanning: apiAvailable ? adapter.discovering : fallbackScanning
    readonly property var devices: {
        if (!apiAvailable)
            return fallbackDevices;
        const d = adapter ? adapter.devices : null;
        if (!d)
            return [];
        if (d.values !== undefined) // ObjectModel / QQmlList-like
            return d.values;
        return d;
    }
    readonly property int deviceCount: {
        if (!apiAvailable)
            return fallbackDevices.length;
        const d = adapter ? adapter.devices : null;
        if (!d)
            return 0;
        if (d.values !== undefined && d.values.length !== undefined)
            return d.values.length;
        if (d.length !== undefined)
            return d.length;
        if (d.count !== undefined)
            return d.count;
        let n = 0;
        try {
            for (const _k in d) n++; // fallback
        } catch (e) {}
        return n;
    }

    property string error: ""
    property bool fallbackPowered: false
    property bool fallbackScanning: false
    property var fallbackDevices: []

    property var _knownDevices: []
    property var _pairedAddresses: ({})
    property var _connectedAddresses: ({})
    property var _discoveredDevices: ({})
    property string _pendingPairAddress: ""
    property string _pendingAction: ""
    property string _scanBuffer: ""

    function refresh() {
        if (apiAvailable)
            return;
        if (!bluetoothShowProcess.running)
            bluetoothShowProcess.running = true;
        if (!bluetoothDevicesProcess.running)
            bluetoothDevicesProcess.running = true;
        if (!bluetoothPairedProcess.running)
            bluetoothPairedProcess.running = true;
        if (!bluetoothConnectedProcess.running)
            bluetoothConnectedProcess.running = true;
    }

    function setPowered(enabled) {
        error = "";
        if (apiAvailable) {
            adapter.enabled = enabled;
            return;
        }
        _runAction(["bluetoothctl", "power", enabled ? "on" : "off"], "power");
    }

    function toggleScan() {
        error = "";
        if (apiAvailable) {
            adapter.discovering = !adapter.discovering;
            return;
        }
        if (fallbackScanning)
            stopScan();
        else
            startScan();
    }

    function startScan() {
        if (apiAvailable) {
            adapter.discovering = true;
            return;
        }
        if (scanProcess.running)
            return;
        error = "";
        _discoveredDevices = ({});
        _scanBuffer = "";
        fallbackScanning = true;
        scanProcess.command = ["bluetoothctl", "--timeout", "12", "scan", "on"];
        scanProcess.running = true;
    }

    function stopScan() {
        if (apiAvailable) {
            adapter.discovering = false;
            return;
        }
        if (scanProcess.running)
            scanProcess.running = false;
        _runAction(["bluetoothctl", "scan", "off"], "scan-off");
        fallbackScanning = false;
        refresh();
    }

    function connectDevice(device) {
        if (!device)
            return;
        error = "";
        if (apiAvailable) {
            if (device.connected)
                device.disconnect();
            else if (device.paired)
                device.connect();
            else
                device.pair();
            return;
        }
        const address = device.address || "";
        if (!address) {
            error = "Bluetooth device has no address";
            return;
        }
        if (device.connected) {
            _runAction(["bluetoothctl", "disconnect", address], "disconnect");
            return;
        }
        if (device.paired) {
            _runAction(["bluetoothctl", "connect", address], "connect");
            return;
        }
        _pendingPairAddress = address;
        _runAction(["bluetoothctl", "pair", address], "pair");
    }

    function _runAction(command, action) {
        if (bluetoothActionProcess.running) {
            error = "A Bluetooth operation is already running";
            return;
        }
        _pendingAction = action;
        bluetoothActionProcess.command = command;
        bluetoothActionProcess.running = true;
    }

    function _parseDeviceLines(text) {
        const entries = [];
        const lines = String(text || "").split(/\r?\n/);
        for (let i = 0; i < lines.length; i++) {
            const match = lines[i].match(/^Device\s+([0-9A-F:]{17})\s*(.*)$/i);
            if (!match)
                continue;
            const address = match[1].toUpperCase();
            const name = (match[2] || "").trim();
            entries.push({
                address: address,
                name: name && name !== address ? name : ""
            });
        }
        return entries;
    }

    function _addressSet(text) {
        const set = ({});
        const entries = _parseDeviceLines(text);
        for (let i = 0; i < entries.length; i++)
            set[entries[i].address] = true;
        return set;
    }

    function _mergeDevices() {
        const byAddress = ({});
        const list = [];

        function upsert(entry, source) {
            const address = String(entry.address || "").toUpperCase();
            if (!address)
                return;
            const existing = byAddress[address];
            const paired = !!_pairedAddresses[address] || !!(existing && existing.paired);
            const connected = !!_connectedAddresses[address] || !!(existing && existing.connected);
            const discovered = !!_discoveredDevices[address] || source === "discovered" || !!(existing && existing.discovered);
            const name = entry.name || (existing ? existing.name : "") || address;
            const merged = {
                address: address,
                name: name,
                paired: paired,
                connected: connected,
                discovered: discovered
            };
            if (!existing) {
                byAddress[address] = merged;
                list.push(merged);
            } else {
                existing.name = merged.name;
                existing.paired = merged.paired;
                existing.connected = merged.connected;
                existing.discovered = merged.discovered;
            }
        }

        for (let i = 0; i < _knownDevices.length; i++)
            upsert(_knownDevices[i], "known");

        const discoveredKeys = Object.keys(_discoveredDevices);
        for (let i = 0; i < discoveredKeys.length; i++) {
            const addr = discoveredKeys[i];
            upsert(_discoveredDevices[addr], "discovered");
        }

        list.sort((a, b) => {
            if (a.connected !== b.connected) return a.connected ? -1 : 1;
            if (a.paired !== b.paired) return a.paired ? -1 : 1;
            if (a.discovered !== b.discovered) return a.discovered ? -1 : 1;
            return (a.name || a.address).localeCompare(b.name || b.address);
        });
        fallbackDevices = list;
    }

    function _ingestScanText(text) {
        _scanBuffer += String(text || "");
        const lines = _scanBuffer.split(/\r?\n/);
        _scanBuffer = lines.pop() || "";
        let changed = false;
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].replace(/\x1B\[[0-9;]*[A-Za-z]/g, "");
            let match = line.match(/^\[(?:NEW|CHG)\]\s+Device\s+([0-9A-F:]{17})\s*(.*)$/i);
            if (match) {
                const address = match[1].toUpperCase();
                let name = (match[2] || "").trim();
                if (name === "RSSI" || name === "TxPower" || name === "ManufacturerData"
                        || name === "UUIDs" || name === "Modalias" || name === "Class"
                        || name === "Icon" || name === "Connected" || name === "Paired")
                    name = "";
                const prev = _discoveredDevices[address] || { address: address, name: "" };
                if (name && name !== address)
                    prev.name = name;
                _discoveredDevices[address] = prev;
                changed = true;
                continue;
            }
            match = line.match(/^\[DEL\]\s+Device\s+([0-9A-F:]{17})/i);
            if (match) {
                const address = match[1].toUpperCase();
                if (_discoveredDevices[address]) {
                    delete _discoveredDevices[address];
                    changed = true;
                }
            }
        }
        if (changed)
            _mergeDevices();
    }

    Process {
        id: bluetoothShowProcess
        command: ["bluetoothctl", "show"]
        running: false
        stdout: StdioCollector { id: bluetoothShowOutput }
        stderr: StdioCollector { id: bluetoothShowErrorOutput }
        onExited: (exitCode) => {
            if (exitCode !== 0) {
                root.error = bluetoothShowErrorOutput.text.trim() || "BlueZ command unavailable";
                return;
            }
            root.fallbackPowered = /Powered:\s+yes/i.test(bluetoothShowOutput.text);
            const discovering = /Discovering:\s+yes/i.test(bluetoothShowOutput.text);
            if (!scanProcess.running)
                root.fallbackScanning = discovering;
            if (root.error === "BlueZ command unavailable")
                root.error = "";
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
                root.error = bluetoothDevicesErrorOutput.text.trim() || "Could not list Bluetooth devices";
                return;
            }
            root._knownDevices = root._parseDeviceLines(bluetoothDevicesOutput.text);
            root._mergeDevices();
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
                root.error = bluetoothPairedErrorOutput.text.trim() || "Could not list paired Bluetooth devices";
                return;
            }
            root._pairedAddresses = root._addressSet(bluetoothPairedOutput.text);
            root._mergeDevices();
        }
    }

    Process {
        id: bluetoothConnectedProcess
        command: ["bluetoothctl", "devices", "Connected"]
        running: false
        stdout: StdioCollector { id: bluetoothConnectedOutput }
        stderr: StdioCollector { id: bluetoothConnectedErrorOutput }
        onExited: (exitCode) => {
            if (exitCode !== 0) {
                // Older bluetoothctl may not support this; keep going.
                root._connectedAddresses = ({});
                root._mergeDevices();
                return;
            }
            root._connectedAddresses = root._addressSet(bluetoothConnectedOutput.text);
            root._mergeDevices();
        }
    }

    Process {
        id: scanProcess
        running: false
        stdout: SplitParser {
            onRead: (line) => root._ingestScanText(line + "\n")
        }
        stderr: StdioCollector { id: scanErrorOutput }
        onExited: (exitCode) => {
            root._ingestScanText(root._scanBuffer);
            root._scanBuffer = "";
            root.fallbackScanning = false;
            if (exitCode !== 0) {
                const msg = (scanErrorOutput.text || "").trim();
                if (msg)
                    root.error = msg;
            }
            root.refresh();
        }
    }

    Process {
        id: bluetoothActionProcess
        running: false
        stdout: StdioCollector { id: bluetoothActionOutput }
        stderr: StdioCollector { id: bluetoothActionErrorOutput }
        onExited: (exitCode) => {
            const action = root._pendingAction;
            root._pendingAction = "";
            if (exitCode !== 0) {
                root.error = bluetoothActionErrorOutput.text.trim()
                    || "Bluetooth operation failed with exit code " + exitCode;
                console.warn("BluetoothService: action failed:", action, root.error);
                root._pendingPairAddress = "";
                root.refresh();
                return;
            }

            if (action === "pair" && root._pendingPairAddress) {
                const address = root._pendingPairAddress;
                root._pendingPairAddress = "";
                // Trust then connect for smoother reconnects/controllers.
                trustAndConnectProcess._address = address;
                trustAndConnectProcess.command = ["bluetoothctl", "trust", address];
                trustAndConnectProcess.running = true;
                return;
            }

            if (action === "scan-off")
                root.fallbackScanning = false;
            root.error = "";
            root.refresh();
        }
    }

    Process {
        id: trustAndConnectProcess
        property string _address: ""
        running: false
        stdout: StdioCollector { id: trustOutput }
        stderr: StdioCollector { id: trustErrorOutput }
        onExited: (exitCode) => {
            if (exitCode !== 0)
                console.warn("BluetoothService: trust failed:", trustErrorOutput.text.trim());
            const address = _address;
            _address = "";
            if (!address) {
                root.refresh();
                return;
            }
            connectAfterTrustProcess.command = ["bluetoothctl", "connect", address];
            connectAfterTrustProcess.running = true;
        }
    }

    Process {
        id: connectAfterTrustProcess
        running: false
        stdout: StdioCollector { id: connectAfterTrustOutput }
        stderr: StdioCollector { id: connectAfterTrustErrorOutput }
        onExited: (exitCode) => {
            if (exitCode !== 0) {
                root.error = connectAfterTrustErrorOutput.text.trim()
                    || "Paired, but connect failed";
                console.warn("BluetoothService: connect after pair failed:", root.error);
            } else {
                root.error = "";
            }
            root.refresh();
        }
    }
}
