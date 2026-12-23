pragma Singleton

import Quickshell
import QtQuick

Singleton {
    id: root

    property bool popupOpen: false
    property var popupScreen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
    property real popupAnchorX: -1

    function openPopup(screen, anchorX) {
        MenuService.setMenuOpen(false);
        ClipboardStore.close();
        NotificationService.setHubOpen(false);
        SystemControlService.setTrayOpen(false);
        WallpaperService.pickerOpen = false;

        if (screen)
            popupScreen = screen;
        else if (Quickshell.screens.length > 0)
            popupScreen = Quickshell.screens[0];

        if (anchorX !== undefined && anchorX !== null && Number.isFinite(Number(anchorX)))
            popupAnchorX = Number(anchorX);
        else
            popupAnchorX = -1;

        popupOpen = true;
    }

    function closePopup() {
        popupOpen = false;
    }

    function togglePopup(screen, anchorX) {
        if (popupOpen && popupScreen === screen) {
            closePopup();
            return;
        }
        openPopup(screen, anchorX);
    }
}
