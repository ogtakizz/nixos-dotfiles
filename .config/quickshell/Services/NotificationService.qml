pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import QtQuick

Singleton {
    id: root

    readonly property string homeDir: Quickshell.env("HOME") || "/home"
    readonly property string stateDir: homeDir + "/.local/state/quickshell"
    readonly property string historyFilePath: stateDir + "/notification-history.json"

    property bool hubOpen: false
    property string hubTab: "main"
    property var hubScreen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
    property real hubAnchorX: -1
    property bool doNotDisturb: false
    property bool showingHistory: false
    property bool historyLoaded: false
    property string historyError: ""

    property alias notifications: notifServer.trackedNotifications
    readonly property int count: notifServer.trackedNotifications.values.length
    property var historyNotifications: []

    // Transient popup entries: [{ notif: Notification, expiresAt: number }]
    property var activeToasts: []
    property var _pendingHistory: []

    readonly property int historyRetentionMs: 7 * 24 * 60 * 60 * 1000

    function toggleHub() {
        setHubOpen(!hubOpen);
    }

    function toggleHubTab(tab, anchorX, screen) {
        if (hubOpen && hubTab === tab) {
            setHubOpen(false);
            return;
        }
        openHubTab(tab, anchorX, screen);
    }

    function openHubTab(tab, anchorX, screen) {
        if (tab !== "main" && tab !== "wallpapers" && tab !== "weather") {
            console.warn("NotificationService: unknown hub tab:", tab);
            return;
        }
        if (screen)
            hubScreen = screen;
        else if (!hubOpen && Quickshell.screens.length > 0)
            hubScreen = Quickshell.screens[0];

        if (anchorX !== undefined && anchorX !== null && Number.isFinite(Number(anchorX)))
            hubAnchorX = Number(anchorX);
        else if (!hubOpen)
            hubAnchorX = -1;

        hubTab = tab;
        setHubOpen(true);
    }

    function toggleHistoryView() {
        if (!showingHistory)
            _pruneHistory();
        showingHistory = !showingHistory;
    }

    function setHubOpen(open) {
        if (open) {
            MenuService.menuOpen = false;
            WallpaperService.pickerOpen = false;
            SystemControlService.setTrayOpen(false);
            BatteryService.closePopup();
        }
        hubOpen = open;
    }

    function toggleDnd() {
        doNotDisturb = !doNotDisturb;
        if (doNotDisturb)
            activeToasts = [];
    }

    function dismiss(notif) {
        if (!notif)
            return;
        dismissToast(notif);
        notif.dismiss();
    }

    function dismissToast(notif) {
        activeToasts = activeToasts.filter(item => item.notif !== notif);
    }

    function clearAll() {
        showingHistory = false;
        activeToasts = [];
        const list = [...notifServer.trackedNotifications.values];
        for (let i = 0; i < list.length; i++)
            list[i].dismiss();
    }

    function _validHistoryEntry(entry) {
        return entry
            && typeof entry === "object"
            && typeof entry.timestamp === "number"
            && typeof entry.appName === "string"
            && typeof entry.appIcon === "string"
            && typeof entry.summary === "string"
            && typeof entry.body === "string";
    }

    function _pruneHistory() {
        const now = Date.now();
        const cutoff = now - historyRetentionMs;
        const retained = historyNotifications.filter(entry =>
            root._validHistoryEntry(entry) && entry.timestamp >= cutoff && entry.timestamp <= now
        );
        if (retained.length !== historyNotifications.length) {
            historyNotifications = retained;
            _saveHistory();
        }
    }

    function _recordHistory(notification) {
        const entry = {
            appName: notification.appName ? String(notification.appName) : "",
            appIcon: notification.appIcon ? String(notification.appIcon) : "",
            summary: notification.summary ? String(notification.summary) : "",
            body: notification.body ? String(notification.body) : "",
            timestamp: Date.now()
        };

        if (!historyLoaded) {
            _pendingHistory = [..._pendingHistory, entry];
            return;
        }

        historyNotifications = [entry, ...historyNotifications];
        historyError = "";
        _pruneHistory();
        _saveHistory();
    }

    function _flushPendingHistory() {
        if (_pendingHistory.length === 0)
            return;

        const now = Date.now();
        const cutoff = now - historyRetentionMs;
        const pending = _pendingHistory.filter(entry =>
            root._validHistoryEntry(entry) && entry.timestamp >= cutoff && entry.timestamp <= now
        );
        _pendingHistory = [];
        historyNotifications = [...pending.reverse(), ...historyNotifications];
        _saveHistory();
    }

    function _saveHistory() {
        if (!historyLoaded || historyMkdirProcess.running)
            return;
        historyMkdirProcess.command = ["mkdir", "-p", stateDir];
        historyMkdirProcess.running = true;
    }

    function _writeHistoryFile() {
        historyFile.setText(JSON.stringify(historyNotifications, null, 2) + "\n");
    }

    FileView {
        id: historyFile
        path: root.historyFilePath

        onLoaded: {
            try {
                const data = JSON.parse(text());
                if (!Array.isArray(data))
                    throw new Error("Expected an array of notifications");

                const now = Date.now();
                const cutoff = now - root.historyRetentionMs;
                const retained = data.filter(entry =>
                    root._validHistoryEntry(entry) && entry.timestamp >= cutoff && entry.timestamp <= now
                ).sort((a, b) => b.timestamp - a.timestamp);
                const needsSave = retained.length !== data.length;

                root.historyNotifications = retained;
                root.historyLoaded = true;
                root.historyError = "";
                root._flushPendingHistory();
                if (needsSave)
                    root._saveHistory();
            } catch (error) {
                root.historyError = "Unable to read notification history";
                console.warn("NotificationService: failed to parse notification history:", error);
            }
        }

        onLoadFailed: (error) => {
            if (error === FileViewError.FileNotFound) {
                root.historyLoaded = true;
                root.historyError = "";
                root._flushPendingHistory();
            } else {
                root.historyError = "Unable to read notification history";
                console.warn("NotificationService: failed to load notification history:", error);
            }
        }

        onSaveFailed: (error) => {
            root.historyError = "Unable to save notification history";
            console.warn("NotificationService: failed to save notification history:", error);
        }
    }

    Process {
        id: historyMkdirProcess
        running: false

        onExited: (exitCode) => {
            if (exitCode === 0) {
                root._writeHistoryFile();
            } else {
                root.historyError = "Unable to create notification history directory";
                console.warn("NotificationService: mkdir failed with code", exitCode);
            }
        }
    }

    Timer {
        interval: 60 * 1000
        repeat: true
        running: root.showingHistory
        onTriggered: root._pruneHistory()
    }

    NotificationServer {
        id: notifServer
        keepOnReload: true
        actionsSupported: true
        bodyMarkupSupported: false
        imageSupported: true

        onNotification: (notification) => {
            notification.tracked = true;

            if (notification.lastGeneration)
                return;

            root._recordHistory(notification);

            if (root.doNotDisturb)
                return;

            const timeoutMs = notification.expireTimeout > 0
                ? Math.min(notification.expireTimeout, 10000)
                : 5000;

            const entry = {
                notif: notification,
                expiresAt: Date.now() + timeoutMs
            };

            const next = root.activeToasts.filter(item => item.notif !== notification);
            next.unshift(entry);
            root.activeToasts = next.slice(0, 4);
        }
    }

    // Prune expired toast popups
    Timer {
        interval: 500
        repeat: true
        running: root.activeToasts.length > 0
        onTriggered: {
            const now = Date.now();
            const remaining = root.activeToasts.filter(item =>
                item.expiresAt > now && item.notif && item.notif.tracked
            );
            if (remaining.length !== root.activeToasts.length)
                root.activeToasts = remaining;
        }
    }

    IpcHandler {
        target: "hub"

        function toggle(): void {
            root.toggleHub();
        }

        function open(): void {
            root.openHubTab("main");
        }

        function close(): void {
            root.setHubOpen(false);
        }

        function toggleDnd(): void {
            root.toggleDnd();
        }
    }
}
