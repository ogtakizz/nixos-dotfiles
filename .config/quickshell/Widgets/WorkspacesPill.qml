import Quickshell
import Quickshell.Hyprland
import QtQuick
import "../Services"

BarPill {
    id: root

    property var screen: null
    property int maxWorkspaceId: 10
    property bool scrollEnabled: true
    property int animationDuration: 0

    readonly property var monitor: {
        const knownMonitors = Hyprland.monitors.values;
        if (!root.screen || knownMonitors.length === 0)
            return null;

        const matched = Hyprland.monitorFor(root.screen);
        if (!matched)
            return null;
        return knownMonitors.indexOf(matched) >= 0 ? matched : null;
    }

    readonly property var visibleWorkspaces: {
        const allWorkspaces = Hyprland.workspaces.values;
        const targetMonitor = root.monitor;
        if (!targetMonitor)
            return [];

        const result = [];
        for (let i = 0; i < allWorkspaces.length; i++) {
            const workspace = allWorkspaces[i];
            if (!workspace || workspace.monitor !== targetMonitor
                    || workspace.id < 1 || workspace.id > root.maxWorkspaceId)
                continue;

            const windows = workspace.toplevels;
            if (workspace.active || (windows && windows.values.length > 0))
                result.push(workspace);
        }

        // Keep the pill non-empty through transient workspace-model updates.
        const active = targetMonitor.activeWorkspace;
        if (active && active.id >= 1 && active.id <= root.maxWorkspaceId
                && result.indexOf(active) < 0)
            result.push(active);

        result.sort((a, b) => a.id - b.id);
        return result;
    }

    contentWidth: workspaceRow.implicitWidth
    interactionEnabled: false
    wheelEnabled: scrollEnabled

    Row {
        id: workspaceRow
        anchors.centerIn: parent
        spacing: 4

        Repeater {
            model: root.visibleWorkspaces

            delegate: WorkspaceItem {
                required property var modelData
                workspaceId: modelData.id
                focused: Hyprland.focusedWorkspace !== null
                    && Hyprland.focusedWorkspace.id === modelData.id
            }
        }
    }

    function scrollWorkspace(direction) {
        if (!scrollEnabled || !monitor || !monitor.activeWorkspace)
            return;

        const workspaces = visibleWorkspaces;
        const currentId = monitor.activeWorkspace.id;
        let currentIndex = -1;
        for (let i = 0; i < workspaces.length; i++) {
            if (workspaces[i].id === currentId) {
                currentIndex = i;
                break;
            }
        }

        const nextIndex = currentIndex + direction;
        if (currentIndex < 0 || nextIndex < 0 || nextIndex >= workspaces.length)
            return;
        Hyprland.dispatch("workspace " + workspaces[nextIndex].id);
    }

    onWheelScrolled: (wheel) => {
        const delta = wheel.angleDelta.y;
        if (delta !== 0) {
            scrollWorkspace(delta < 0 ? 1 : -1);
            wheel.accepted = true;
        }
    }
}
