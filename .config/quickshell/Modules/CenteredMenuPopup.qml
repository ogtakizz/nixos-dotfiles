import QtQuick
import "../Services"

PopupShell {
    popupName: "menu"
    requestedOpen: MenuService.menuOpen && MenuService.menuMode === "centered"
    popupWidth: 460
    popupHeight: 540
    closeFunction: function() {
        MenuService.setMenuOpen(false);
    }

    AppMenuContent {
        anchors.fill: parent
        active: MenuService.menuOpen && MenuService.menuMode === "centered"
    }
}
