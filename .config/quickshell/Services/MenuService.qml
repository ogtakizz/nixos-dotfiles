pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property bool menuOpen: false
    property string menuMode: "bar"

    function toggleMenu() {
        if (menuOpen && menuMode === "bar")
            setMenuOpen(false);
        else
            openBarMenu();
    }

    function openBarMenu() {
        menuMode = "bar";
        PopupCoordinator.close("menu");
        PopupCoordinator.close("clipboard");
        setMenuOpen(true);
    }

    function toggleCenteredMenu() {
        if (menuOpen && menuMode === "centered")
            setMenuOpen(false);
        else
            openCenteredMenu();
    }

    function openCenteredMenu() {
        menuMode = "centered";
        PopupCoordinator.open("menu");
        setMenuOpen(true);
    }

    function setMenuOpen(open) {
        if (open) {
            WallpaperService.pickerOpen = false;
            NotificationService.hubOpen = false;
            SystemControlService.setTrayOpen(false);
            BatteryService.closePopup();
        }
        menuOpen = open;
        if (!open && menuMode === "centered")
            PopupCoordinator.close("menu");
    }

    function launchEntry(entry) {
        if (!entry)
            return;

        if (entry.id)
            AppUsage.recordLaunch(String(entry.id));
        setMenuOpen(false);

        if (entry.runInTerminal && entry.command && entry.command.length > 0) {
            const shellCmd = 'term="${TERMINAL:-}"; for t in "$term" kitty foot alacritty wezterm ghostty konsole gnome-terminal xterm; do [ -n "$t" ] && command -v "$t" >/dev/null 2>&1 && exec "$t" -e "$@"; done; exit 1';
            Quickshell.execDetached({
                command: ["sh", "-c", shellCmd, "sh"].concat(entry.command),
                workingDirectory: entry.workingDirectory || ""
            });
            return;
        }

        if (typeof entry.execute === "function") {
            entry.execute();
        } else if (entry.command && entry.command.length > 0) {
            Quickshell.execDetached({
                command: entry.command,
                workingDirectory: entry.workingDirectory || ""
            });
        }
    }

    IpcHandler {
        target: "menu"

        function toggle(): void {
            root.toggleCenteredMenu();
        }

        function open(): void {
            root.openCenteredMenu();
        }

        function close(): void {
            root.setMenuOpen(false);
        }
    }

    Connections {
        target: PopupCoordinator

        function onCenteredPopupChanged() {
            if (root.menuOpen && root.menuMode === "centered"
                    && PopupCoordinator.centeredPopup !== "menu")
                root.setMenuOpen(false);
        }
    }

    onMenuOpenChanged: {
        if (!menuOpen && menuMode === "centered")
            PopupCoordinator.close("menu");
    }
}
