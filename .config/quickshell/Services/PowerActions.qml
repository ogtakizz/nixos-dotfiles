pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property bool commandCheckComplete: false
    property bool popupOpen: false
    property var availableCommands: ({})
    property string statusMessage: ""

    readonly property var actions: [
        {
            id: "poweroff",
            label: "Shut Down",
            icon: "󰐥",
            shortcut: "P",
            command: ["systemctl", "poweroff"],
            requirement: "systemctl"
        },
        {
            id: "reboot",
            label: "Reboot",
            icon: "󰜉",
            shortcut: "R",
            command: ["systemctl", "reboot"],
            requirement: "systemctl"
        },
        {
            id: "logout",
            label: "Log Out",
            icon: "󰍃",
            shortcut: "X",
            command: ["sh", "-c", "uwsm stop || hyprctl dispatch exit"],
            requirement: "logout"
        },
        {
            id: "hibernate",
            label: "Hibernate",
            icon: "󰤄",
            shortcut: "S",
            command: ["systemctl", "hibernate"],
            requirement: "systemctl"
        },
        {
            id: "lock",
            label: "Lock Screen",
            icon: "󰌾",
            shortcut: "L",
            command: [
                "sh", "-c",
                "for f in /proc/[0-9]*/comm; do IFS= read -r name < \"$f\" || continue; [ \"$name\" = hyprlock ] && exit 0; done; exec hyprlock"
            ],
            requirement: "hyprlock"
        }
    ]

    function _action(actionId) {
        return actions.find(action => action.id === actionId) || null;
    }

    function isAvailable(actionId) {
        const action = _action(actionId);
        if (!action || !commandCheckComplete)
            return false;
        if (action.requirement === "logout")
            return availableCommands.uwsm === true || availableCommands.hyprctl === true;
        if (action.requirement === "hyprlock")
            return availableCommands.hyprlock === true;
        return availableCommands[action.requirement] === true;
    }

    function availabilityMessage(actionId) {
        const action = _action(actionId);
        if (!action)
            return "Unknown action";
        if (!commandCheckComplete)
            return "Checking command availability";
        if (isAvailable(actionId))
            return "";
        if (action.requirement === "logout")
            return "uwsm and hyprctl not found";
        return action.requirement + " not found";
    }

    function openPopup() {
        SystemControlService.setTrayOpen(false);
        NotificationService.setHubOpen(false);
        MenuService.setMenuOpen(false);
        ClipboardStore.close();
        WallpaperService.pickerOpen = false;
        statusMessage = "";
        PopupCoordinator.open("powermenu");
        popupOpen = true;
    }

    function closePopup() {
        popupOpen = false;
        PopupCoordinator.close("powermenu");
    }

    function togglePopup() {
        if (popupOpen)
            closePopup();
        else
            openPopup();
    }

    function runAction(actionId) {
        const action = _action(actionId);
        if (!action) {
            statusMessage = "Unknown power action";
            return;
        }
        if (!isAvailable(actionId)) {
            statusMessage = availabilityMessage(actionId);
            return;
        }

        statusMessage = "";
        closePopup();
        SystemControlService.shutdownMenuOpen = false;
        SystemControlService.setTrayOpen(false);

        // Detached actions remain alive after their popup surface is dismissed.
        Quickshell.execDetached({ command: action.command });
    }

    Process {
        id: commandCheck
        command: [
            "sh", "-c",
            "for cmd in systemctl uwsm hyprctl hyprlock; do command -v \"$cmd\" >/dev/null 2>&1 && printf '%s\\n' \"$cmd\"; done"
        ]
        stdout: StdioCollector { id: commandOutput }
        stderr: StdioCollector { id: commandError }

        onExited: (exitCode) => {
            const found = ({});
            const lines = commandOutput.text.trim().split(/\s+/);
            for (let i = 0; i < lines.length; i++) {
                if (lines[i])
                    found[lines[i]] = true;
            }
            root.availableCommands = found;
            root.commandCheckComplete = true;
            if (exitCode !== 0 && commandError.text.trim())
                console.warn("PowerActions: command availability check failed:", commandError.text.trim());
        }
    }

    Connections {
        target: PopupCoordinator

        function onCenteredPopupChanged() {
            if (root.popupOpen && PopupCoordinator.centeredPopup !== "powermenu")
                root.popupOpen = false;
        }
    }

    Connections {
        target: SystemControlService

        function onTrayOpenChanged() {
            if (SystemControlService.trayOpen && root.popupOpen)
                root.closePopup();
        }
    }

    IpcHandler {
        target: "powermenu"

        function toggle(): void {
            root.togglePopup();
        }

        function open(): void {
            root.openPopup();
        }

        function close(): void {
            root.closePopup();
        }
    }

    Component.onCompleted: commandCheck.running = true
}
