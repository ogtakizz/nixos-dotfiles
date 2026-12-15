pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    readonly property string homeDir: Quickshell.env("HOME") || "/home"
    readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || (homeDir + "/.local/state")
    readonly property string stateDir: stateHome + "/quickshell"
    readonly property string stateFilePath: stateDir + "/app-usage.json"

    property var usage: ({})
    property bool loaded: false
    property bool _writePending: false
    property var _pendingLaunchIds: []

    function countFor(entryId) {
        const record = usage[String(entryId || "")];
        return record ? Number(record.count || 0) : 0;
    }

    function lastUsedFor(entryId) {
        const record = usage[String(entryId || "")];
        return record ? Number(record.lastUsed || 0) : 0;
    }

    function compareEntries(a, b) {
        const idA = a && a.id ? String(a.id) : "";
        const idB = b && b.id ? String(b.id) : "";
        const countA = countFor(idA);
        const countB = countFor(idB);
        if (countA !== countB)
            return countB - countA;

        const recentA = countA > 0 ? lastUsedFor(idA) : 0;
        const recentB = countB > 0 ? lastUsedFor(idB) : 0;
        if (recentA !== recentB)
            return recentB - recentA;

        return String(a && a.name ? a.name : idA)
            .localeCompare(String(b && b.name ? b.name : idB));
    }

    function recordLaunch(entryId) {
        const id = String(entryId || "").trim();
        if (id === "")
            return;
        if (!loaded) {
            _pendingLaunchIds.push(id);
            _writePending = true;
            return;
        }

        _applyLaunch(id);
        writeDebounce.restart();
    }

    function _applyLaunch(id) {
        const next = Object.assign({}, usage);
        const previous = next[id] || {};
        next[id] = {
            count: Number(previous.count || 0) + 1,
            lastUsed: Date.now()
        };
        usage = next;
        _writePending = true;
    }

    function _flushPendingLaunches() {
        const pending = _pendingLaunchIds;
        _pendingLaunchIds = [];
        for (let i = 0; i < pending.length; i++)
            _applyLaunch(pending[i]);
        if (_writePending)
            writeDebounce.restart();
    }

    function _writeState() {
        if (!loaded || !_writePending)
            return;
        _writePending = false;
        stateFile.setText(JSON.stringify(usage, null, 2) + "\n");
    }

    Process {
        id: directoryProcess
        command: ["mkdir", "-p", root.stateDir]

        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0)
                root._writeState();
            else
                console.warn("AppUsage: unable to create state directory:", exitCode);
        }
    }

    Timer {
        id: writeDebounce
        interval: 250
        repeat: false
        onTriggered: {
            if (!directoryProcess.running) {
                directoryProcess.running = true;
                root._writePending = true;
            }
        }
    }

    FileView {
        id: stateFile
        path: root.stateFilePath

        onLoaded: {
            try {
                const data = JSON.parse(text());
                if (!data || typeof data !== "object" || Array.isArray(data))
                    throw new Error("Expected an object");
                root.usage = data;
                root.loaded = true;
                root._flushPendingLaunches();
            } catch (error) {
                console.warn("AppUsage: ignoring invalid usage data:", error);
                root.usage = ({});
                root.loaded = true;
                root._flushPendingLaunches();
            }
        }

        onLoadFailed: (error) => {
            if (error === FileViewError.FileNotFound) {
                root.loaded = true;
                root._flushPendingLaunches();
            } else {
                console.warn("AppUsage: unable to load usage data:", error);
                root.usage = ({});
                root.loaded = true;
                root._flushPendingLaunches();
            }
        }

        onSaveFailed: (error) => {
            root._writePending = true;
            console.warn("AppUsage: unable to save usage data:", error);
            writeDebounce.restart();
        }
    }
}
