pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    readonly property string homeDir: Quickshell.env("HOME") || "/home"
    readonly property string stateDir: homeDir + "/.local/state/quickshell"
    readonly property string stateFilePath: stateDir + "/wallpaper.json"

    property string wallpaperDir: homeDir + "/Pictures/Wallpapers"
    readonly property url folderUrl: "file://" + wallpaperDir
    property string currentWallpaper: ""
    readonly property url currentWallpaperUrl: currentWallpaper ? ("file://" + currentWallpaper.replace(/#/g, "%23").replace(/\?/g, "%3F")) : ""

    property string colorMode: "dark"
    property bool pickerOpen: false
    property bool isGenerating: false
    property string statusMessage: ""
    property string lastError: ""

    property var _lastPalette: null
    property string _pendingWallpaper: ""
    property string _activeJobPath: ""
    property string _activeJobMode: "dark"
    property bool _preferSupported: true

    function normalizePath(rawPath) {
        if (!rawPath)
            return "";
        let p = String(rawPath).trim();
        if (p.startsWith("file://")) {
            p = p.slice(7);
            try {
                p = decodeURIComponent(p);
            } catch (e) {
            }
        }
        if (p === "~")
            p = homeDir;
        else if (p.startsWith("~/"))
            p = homeDir + p.slice(1);

        while (p.length > 1 && p.endsWith("/"))
            p = p.slice(0, -1);

        return p;
    }

    function parentDir(path) {
        const clean = normalizePath(path);
        if (!clean || clean === "/")
            return "/";
        const idx = clean.lastIndexOf("/");
        if (idx <= 0)
            return "/";
        return clean.slice(0, idx);
    }

    function togglePicker() {
        if (NotificationService.hubOpen && NotificationService.hubTab === "wallpapers")
            NotificationService.setHubOpen(false);
        else
            NotificationService.openHubTab("wallpapers");
    }

    function openPicker() {
        NotificationService.openHubTab("wallpapers");
    }

    function closePicker() {
        pickerOpen = false;
        if (NotificationService.hubTab === "wallpapers")
            NotificationService.setHubOpen(false);
    }

    function setDirectory(rawPath) {
        const normalized = normalizePath(rawPath);
        if (!normalized)
            return;
        wallpaperDir = normalized;
        lastError = "";
        _saveState();
    }

    function goUpDirectory() {
        setDirectory(parentDir(wallpaperDir));
    }

    function setColorMode(mode) {
        if (mode !== "dark" && mode !== "light")
            return;
        if (colorMode === mode)
            return;
        colorMode = mode;
        if (currentWallpaper) {
            applyWallpaper(currentWallpaper);
        } else {
            _saveState();
        }
    }

    function applyWallpaper(rawPath) {
        const path = normalizePath(rawPath);
        if (!path)
            return;

        currentWallpaper = path;
        lastError = "";
        _saveState();

        if (matugenProcess.running) {
            _pendingWallpaper = path;
            return;
        }
        _runMatugen(path);
    }

    function _runMatugen(path) {
        _activeJobPath = path;
        _activeJobMode = colorMode;
        isGenerating = true;
        statusMessage = "Generating Matugen colors...";
        lastError = "";

        const args = [
            "matugen", "image", path,
            "--mode", colorMode,
            "--type", "scheme-fidelity",
            "--source-color-index", "0",
            "--config", homeDir + "/.config/quickshell/matugen/config.toml",
            "--json", "hex"
        ];
        if (_preferSupported)
            args.push("--prefer", "saturation");

        matugenProcess.command = args;
        matugenProcess.running = true;
    }

    function _resolveColorValue(entry, mode) {
        if (!entry)
            return "";
        if (typeof entry === "string")
            return entry;
        if (typeof entry === "object") {
            const variant = entry[mode] || entry.default || entry.dark || entry.light || entry;
            if (typeof variant === "string")
                return variant;
            if (variant && typeof variant === "object")
                return variant.hex || variant.color || "";
        }
        return "";
    }

    function _extractPalette(parsed, mode) {
        if (!parsed || !parsed.colors || typeof parsed.colors !== "object")
            return null;

        const colors = parsed.colors;

        // Mode-first layout: { colors: { dark: { primary: "#...", surface: "#..." }, light: { ... } } }
        const modeBlock = colors[mode] || colors.dark || colors.light;
        if (modeBlock && typeof modeBlock === "object" && (typeof modeBlock.surface === "string" || typeof modeBlock.primary === "string")) {
            return modeBlock;
        }

        // Token-first layout (Matugen v2.4+ / v3 / v4): { colors: { primary: { dark: { hex: "#..." } }, ... } }
        const flat = {};
        let count = 0;
        const keys = Object.keys(colors);
        for (let i = 0; i < keys.length; i++) {
            const key = keys[i];
            const val = _resolveColorValue(colors[key], mode);
            if (val) {
                flat[key] = val;
                count++;
            }
        }

        return count > 0 ? flat : null;
    }

    function _saveState() {
        if (mkdirProcess.running)
            return;
        mkdirProcess.command = ["mkdir", "-p", stateDir];
        mkdirProcess.running = true;
    }

    function _writeStateFile() {
        const payload = {
            wallpaperDir: wallpaperDir,
            currentWallpaper: currentWallpaper,
            colorMode: colorMode,
            palette: _lastPalette
        };
        stateFile.setText(JSON.stringify(payload, null, 2) + "\n");
    }

    FileView {
        id: stateFile
        path: root.stateFilePath

        onLoaded: {
            try {
                const data = JSON.parse(text());
                if (data.wallpaperDir)
                    root.wallpaperDir = root.normalizePath(data.wallpaperDir);
                if (data.colorMode === "dark" || data.colorMode === "light")
                    root.colorMode = data.colorMode;
                if (data.currentWallpaper)
                    root.currentWallpaper = root.normalizePath(data.currentWallpaper);
                if (data.palette) {
                    root._lastPalette = data.palette;
                    Theme.applyPalette(data.palette);
                }
            } catch (e) {
                console.warn("WallpaperService: failed to parse saved state:", e);
            }
        }

        onLoadFailed: (error) => {
            if (error !== FileViewError.FileNotFound)
                console.warn("WallpaperService: failed to load state:", error);
        }
    }

    Process {
        id: mkdirProcess
        running: false
        onExited: (exitCode) => {
            if (exitCode === 0)
                root._writeStateFile();
            else
                console.warn("WallpaperService: mkdir failed with code", exitCode);
        }
    }

    Process {
        id: matugenProcess
        running: false

        stdout: StdioCollector {
            id: matugenStdout
        }

        stderr: StdioCollector {
            id: matugenStderr
        }

        onExited: (exitCode) => {
            root.isGenerating = false;

            if (exitCode === 0) {
                try {
                    const parsed = JSON.parse(matugenStdout.text);
                    const palette = root._extractPalette(parsed, root._activeJobMode);
                    if (palette) {
                        root._lastPalette = palette;
                        Theme.applyPalette(palette);
                        root._saveState();
                        root.statusMessage = "Matugen theme applied";
                    } else {
                        root.lastError = "Matugen JSON did not contain color tokens";
                        root.statusMessage = "";
                        console.error("WallpaperService: ", root.lastError);
                    }
                } catch (e) {
                    root.lastError = "Failed to parse matugen JSON: " + e;
                    root.statusMessage = "";
                    console.error("wallpaperService: ", roo.lastError, "\nstdout:", matugenStdout.text);
                }
            } else {
                const err = matugenStderr.text.replace(/\x1b\[[0-9;]*m/g, "").trim();
                if (root._preferSupported && err.indexOf("--prefer") !== -1) {
                    // Fallback for Matugen v4.0 which doesn't have --prefer yet
                    root._preferSupported = false;
                    root._runMatugen(root._activeJobPath);
                    return;
                }
                root.lastError = err || ("matugen exited with code " + exitCode);
                root.statusMessage = "";
                console.error("WallpaperService: ", root.lastError);
            }

            if (root._pendingWallpaper) {
                const nextPath = root._pendingWallpaper;
                root._pendingWallpaper = "";
                root._runMatugen(nextPath);
            }
        }
    }

    IpcHandler {
        target: "wallpaper"

        function toggle(): void {
            root.togglePicker();
        }

        function open(): void {
            root.openPicker();
        }

        function close(): void {
            root.closePicker();
        }

        function set(path: string): void {
            root.applyWallpaper(path);
        }

        function setDir(dir: string): void {
            root.setDirectory(dir);
        }
    }
}
