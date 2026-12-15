import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick

PanelWindow {
    id: root

    default property alias content: contentHost.data

    property string popupName: ""
    property bool requestedOpen: false
    property real popupWidth: 560
    property real popupHeight: 640
    property var closeFunction: function() {}
    property var focusTarget: null

    readonly property var targetScreen: {
        const monitor = Hyprland.focusedMonitor;
        if (monitor) {
            for (let i = 0; i < Quickshell.screens.length; i++) {
                if (Quickshell.screens[i].name === monitor.name)
                    return Quickshell.screens[i];
            }
        }
        return Quickshell.screens.length > 0 ? Quickshell.screens[0] : null;
    }

    screen: targetScreen
    visible: false
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    WlrLayershell.namespace: "quickshell-" + popupName
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    onRequestedOpenChanged: {
        if (requestedOpen) {
            closeTimer.stop();
            visible = true;
            Qt.callLater(() => {
                if (!root.requestedOpen)
                    return;
                if (root.focusTarget && typeof root.focusTarget.forceActiveFocus === "function")
                    root.focusTarget.forceActiveFocus();
                else
                    dismissArea.forceActiveFocus();
            });
        } else if (visible) {
            closeTimer.restart();
            dismissArea.forceActiveFocus();
        }
    }

    Component.onCompleted: {
        if (requestedOpen)
            visible = true;
    }

    MouseArea {
        id: dismissArea
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        focus: root.requestedOpen

        onClicked: root.closeFunction()

        Keys.onEscapePressed: (event) => {
            root.closeFunction();
            event.accepted = true;
        }
    }

    Item {
        id: popupCard
        anchors.centerIn: parent
        width: Math.max(0, Math.min(root.popupWidth, parent.width - 40))
        height: Math.max(0, Math.min(root.popupHeight, parent.height - 40))
        opacity: root.requestedOpen ? 1 : 0
        scale: root.requestedOpen ? 1 : 0.97

        Behavior on opacity {
            NumberAnimation { duration: 170; easing.type: Easing.OutCubic }
        }

        Behavior on scale {
            NumberAnimation { duration: 170; easing.type: Easing.OutCubic }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: (mouse) => mouse.accepted = true
        }

        Item {
            id: contentHost
            anchors.fill: parent
        }
    }

    Timer {
        id: closeTimer
        interval: 190
        repeat: false
        onTriggered: {
            if (!root.requestedOpen)
                root.visible = false;
        }
    }
}
