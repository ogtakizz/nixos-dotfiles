import QtQuick
import "../Services"

PopupShell {
    popupName: "menu"
    requestedOpen: MenuService.menuOpen && MenuService.menuMode === "centered"
    popupWidth: 460
    popupHeight: 540
    focusTarget: menuContent.focusTarget
    closeFunction: function() {
        MenuService.setMenuOpen(false);
    }

    AppMenuContent {
        id: menuContent
        anchors.fill: parent
        active: MenuService.menuOpen && MenuService.menuMode === "centered"
    }
}
