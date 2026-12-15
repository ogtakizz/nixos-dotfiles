import Quickshell
import Quickshell.Wayland
import QtQuick
import "../Services"

PanelWindow {
    id: menuWindow

    visible: MenuService.menuOpen && MenuService.menuMode === "bar"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"

    WlrLayershell.namespace: "quickshell-app-menu"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: MenuService.setMenuOpen(false)
    }

    AppMenuContent {
        active: menuWindow.visible
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.topMargin: Theme.barHeight
        anchors.leftMargin: 12
        width: Math.min(460, parent.width - 24)
        height: Math.min(540, parent.height - Theme.barHeight - 24)
    }
}
