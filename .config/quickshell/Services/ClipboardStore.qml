pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import QtQml.Models

Singleton {
    id: root

    readonly property int maxEntries: 100
    readonly property string homeDir: Quickshell.env("HOME") || "/home"
    readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || (homeDir + "/.local/state")
    readonly property string stateDir: stateHome + "/quickshell/clipboard"
    readonly property string dataDir: stateDir + "/data"
    readonly property string metadataPath: stateDir + "/history.json"
    readonly property string workerPath: Quickshell.shellPath("Services/clipboard_worker.py")

    property bool clipboardOpen: false
    property bool loaded: false
    property bool directoryReady: false
    property bool watcherAvailable: false
    property string statusMessage: "Starting clipboard watcher..."
    property var entries: []
    property var _pendingEvents: []
    property var _pendingDeletes: []
    property bool _savePending: false
    property int _restartDelay: 1000
    property alias entriesModel: historyModel

    function toggle() {
        setOpen(!clipboardOpen);
    }

    function open() {
        PopupCoordinator.open("clipboard");
        MenuService.setMenuOpen(false);
        NotificationService.setHubOpen(false);
        SystemControlService.setTrayOpen(false);
        WallpaperService.pickerOpen = false;
        clipboardOpen = true;
    }

    function close() {
        clipboardOpen = false;
        PopupCoordinator.close("clipboard");
    }

    function setOpen(open) {
        if (open)
            root.open();
        else
            root.close();
    }

    function _validEntry(entry) {
        if (!entry || typeof entry !== "object"
                || typeof entry.id !== "string"
                || !/^[0-9a-f]{64}$/.test(entry.id)
                || entry.hash !== entry.id
                || (entry.kind !== "text" && entry.kind !== "image")
                || typeof entry.mime !== "string"
                || typeof entry.payloadPath !== "string"
                || typeof entry.timestamp !== "number")
            return false;
        return entry.payloadPath.startsWith(dataDir + "/")
            && entry.payloadPath.indexOf("..") === -1;
    }

    function _sortEntries() {
        entries = entries.slice().sort((a, b) => {
            if (a.pinned !== b.pinned)
                return a.pinned ? -1 : 1;
            return b.timestamp - a.timestamp;
        });
        _sortModel();
    }

    function _row(entry) {
        return {
            entryId: entry.id,
            hash: entry.hash,
            kind: entry.kind,
            mime: entry.mime,
            timestamp: entry.timestamp,
            pinned: entry.pinned,
            payloadPath: entry.payloadPath,
            preview: entry.preview || "",
            imageWidth: Number(entry.width || 0),
            imageHeight: Number(entry.height || 0),
            size: Number(entry.size || 0)
        };
    }

    function _modelIndex(entryId) {
        for (let i = 0; i < historyModel.count; i++) {
            if (historyModel.get(i).entryId === entryId)
                return i;
        }
        return -1;
    }

    function _syncModelEntry(entry) {
        const index = _modelIndex(entry.id);
        const row = _row(entry);
        if (index < 0)
            historyModel.append(row);
        else
            historyModel.set(index, row);
    }

    function _sortModel() {
        for (let target = 0; target < entries.length; target++) {
            const current = _modelIndex(entries[target].id);
            if (current >= 0 && current !== target)
                historyModel.move(current, target, 1);
        }
    }

    function _serializeEntries() {
        return entries.map(entry => ({
            id: entry.id,
            hash: entry.hash,
            kind: entry.kind,
            mime: entry.mime,
            timestamp: entry.timestamp,
            pinned: entry.pinned,
            payloadPath: entry.payloadPath,
            preview: entry.preview || "",
            width: Number(entry.width || 0),
            height: Number(entry.height || 0),
            size: Number(entry.size || 0)
        }));
    }

    function _save() {
        if (!loaded)
            return;
        if (!directoryReady) {
            _savePending = true;
            return;
        }
        _savePending = false;
        metadataFile.setText(JSON.stringify(_serializeEntries(), null, 2) + "\n");
    }

    function _loadMetadata(data) {
        if (!Array.isArray(data))
            throw new Error("Expected an array of history entries");
        const valid = [];
        for (let i = 0; i < data.length; i++) {
            const entry = data[i];
            if (!_validEntry(entry))
                continue;
            valid.push({
                id: entry.id,
                hash: entry.hash,
                kind: entry.kind,
                mime: entry.mime,
                timestamp: Number(entry.timestamp),
                pinned: entry.pinned === true,
                payloadPath: entry.payloadPath,
                preview: String(entry.preview || ""),
                width: Number(entry.width || 0),
                height: Number(entry.height || 0),
                size: Number(entry.size || 0)
            });
        }
        entries = valid;
        historyModel.clear();
        for (let j = 0; j < entries.length; j++)
            historyModel.append(_row(entries[j]));
        _sortEntries();
    }

    function _receiveEntry(event) {
        if (!loaded) {
            _pendingEvents.push(event);
            return;
        }
        if (!event || !/^[0-9a-f]{64}$/.test(String(event.id || ""))
                || (event.kind !== "text" && event.kind !== "image")
                || typeof event.payloadPath !== "string"
                || !event.payloadPath.startsWith(dataDir + "/"))
            return;

        const existingIndex = entries.findIndex(entry => entry.id === event.id);
        let next;
        if (existingIndex >= 0) {
            const existing = entries[existingIndex];
            next = {
                id: existing.id,
                hash: existing.hash,
                kind: event.kind,
                mime: event.mime,
                timestamp: Number(event.timestamp) || Date.now(),
                pinned: existing.pinned,
                payloadPath: existing.payloadPath,
                preview: String(event.preview || existing.preview || ""),
                width: Number(event.width || existing.width || 0),
                height: Number(event.height || existing.height || 0),
                size: Number(event.size || existing.size || 0)
            };
            entries[existingIndex] = next;
        } else {
            if (entries.length >= maxEntries) {
                let oldestIndex = -1;
                let oldestTime = Number.POSITIVE_INFINITY;
                for (let i = 0; i < entries.length; i++) {
                    if (!entries[i].pinned && entries[i].timestamp < oldestTime) {
                        oldestIndex = i;
                        oldestTime = entries[i].timestamp;
                    }
                }
                // Pinned entries are exempt; when none can be evicted, allow temporary overflow.
                if (oldestIndex >= 0)
                    _removeAt(oldestIndex);
            }
            next = {
                id: String(event.id),
                hash: String(event.hash || event.id),
                kind: event.kind,
                mime: String(event.mime || (event.kind === "image" ? "image/png" : "text/plain;charset=utf-8")),
                timestamp: Number(event.timestamp) || Date.now(),
                pinned: false,
                payloadPath: event.payloadPath,
                preview: String(event.preview || ""),
                width: Number(event.width || 0),
                height: Number(event.height || 0),
                size: Number(event.size || 0)
            };
            entries.push(next);
        }

        _syncModelEntry(next);
        _sortEntries();
        _save();
    }

    function _removeAt(index) {
        if (index < 0 || index >= entries.length)
            return;
        const removed = entries[index];
        entries.splice(index, 1);
        const modelIndex = _modelIndex(removed.id);
        if (modelIndex >= 0)
            historyModel.remove(modelIndex);
        _queueDelete(removed.payloadPath);
    }

    function _queueDelete(path) {
        if (!path || !path.startsWith(dataDir + "/"))
            return;
        _pendingDeletes.push(path);
        _runNextDelete();
    }

    function _runNextDelete() {
        if (deleteProcess.running || _pendingDeletes.length === 0)
            return;
        deleteProcess.command = ["python3", workerPath, "delete", _pendingDeletes.shift()];
        deleteProcess.running = true;
    }

    function togglePinned(entryId) {
        const index = entries.findIndex(entry => entry.id === entryId);
        if (index < 0)
            return;
        const updated = Object.assign({}, entries[index], { pinned: !entries[index].pinned });
        entries[index] = updated;
        _syncModelEntry(updated);
        _sortEntries();
        _save();
    }

    function deleteEntry(entryId) {
        const index = entries.findIndex(entry => entry.id === entryId);
        if (index < 0)
            return;
        _removeAt(index);
        _sortEntries();
        _save();
    }

    function clearUnpinned() {
        for (let i = entries.length - 1; i >= 0; i--) {
            if (!entries[i].pinned)
                _removeAt(i);
        }
        _sortEntries();
        _save();
    }

    function copyEntry(entryId) {
        const entry = entries.find(item => item.id === entryId);
        if (!entry)
            return;
        if (copyProcess.running) {
            statusMessage = "A clipboard copy is already in progress";
            return;
        }
        copyProcess.command = [
            "python3", workerPath, "copy", stateDir,
            entry.hash, entry.mime, entry.payloadPath
        ];
        copyProcess.running = true;
        close();
    }

    function _handleWorkerMessage(raw) {
        try {
            const message = JSON.parse(String(raw));
            if (message.type === "status") {
                watcherAvailable = message.available === true;
                statusMessage = String(message.message || "");
                if (watcherAvailable)
                    _restartDelay = 1000;
            } else if (message.type === "entry") {
                _receiveEntry(message);
            } else if (message.type === "copy-error") {
                statusMessage = String(message.message || "Unable to copy clipboard entry");
            } else if (message.type === "copy-ok") {
                statusMessage = "Copied to clipboard";
            } else if (message.type === "delete-error") {
                console.warn("ClipboardStore: unable to remove clipboard payload:", message.message);
            }
        } catch (error) {
            console.warn("ClipboardStore: invalid worker event:", error);
        }
    }

    function _startPendingEvents() {
        const pending = _pendingEvents;
        _pendingEvents = [];
        for (let i = 0; i < pending.length; i++)
            _receiveEntry(pending[i]);
    }

    ListModel {
        id: historyModel
    }

    Process {
        id: prepareProcess
        command: ["python3", root.workerPath, "prepare", root.stateDir]

        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0) {
                root.directoryReady = true;
                if (root._savePending)
                    root._save();
            } else {
                root.statusMessage = "Unable to prepare clipboard history storage";
                console.warn("ClipboardStore: storage initialization failed:", exitCode);
            }
        }
    }

    Process {
        id: watcherProcess
        command: ["python3", root.workerPath, "watch", root.stateDir]

        stdout: SplitParser {
            onRead: data => root._handleWorkerMessage(data)
        }

        onExited: (exitCode, exitStatus) => {
            root.watcherAvailable = false;
            root.statusMessage = "Clipboard watcher exited; restarting";
            restartTimer.interval = root._restartDelay;
            root._restartDelay = Math.min(root._restartDelay * 2, 30000);
            restartTimer.start();
        }
    }

    Process {
        id: copyProcess
        stdout: SplitParser {
            onRead: data => root._handleWorkerMessage(data)
        }

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0 && root.statusMessage === "Copied to clipboard")
                root.statusMessage = "Unable to copy clipboard entry";
        }
    }

    Process {
        id: deleteProcess
        stdout: SplitParser {
            onRead: data => root._handleWorkerMessage(data)
        }
        onExited: root._runNextDelete()
    }

    Timer {
        id: restartTimer
        repeat: false
        onTriggered: watcherProcess.running = true
    }

    FileView {
        id: metadataFile
        path: root.metadataPath

        onLoaded: {
            try {
                root._loadMetadata(JSON.parse(text()));
                root.loaded = true;
                root._startPendingEvents();
            } catch (error) {
                console.warn("ClipboardStore: starting with empty history after invalid metadata:", error);
                root.entries = [];
                historyModel.clear();
                root.loaded = true;
                root._startPendingEvents();
            }
        }

        onLoadFailed: (error) => {
            if (error === FileViewError.FileNotFound) {
                root.loaded = true;
                root._startPendingEvents();
            } else {
                console.warn("ClipboardStore: unable to load history metadata:", error);
                root.loaded = true;
                root._startPendingEvents();
            }
        }

        onSaveFailed: (error) => {
            root._savePending = true;
            root.statusMessage = "Unable to save clipboard history";
            console.warn("ClipboardStore: unable to save history metadata:", error);
        }
    }

    Connections {
        target: PopupCoordinator

        function onCenteredPopupChanged() {
            if (root.clipboardOpen && PopupCoordinator.centeredPopup !== "clipboard")
                root.clipboardOpen = false;
        }
    }

    IpcHandler {
        target: "clipboard"

        function toggle(): void {
            root.toggle();
        }

        function open(): void {
            root.open();
        }

        function close(): void {
            root.close();
        }
    }

    Component.onCompleted: {
        prepareProcess.running = true;
        watcherProcess.running = true;
    }

    onClipboardOpenChanged: {
        if (!clipboardOpen)
            PopupCoordinator.close("clipboard");
    }
}
