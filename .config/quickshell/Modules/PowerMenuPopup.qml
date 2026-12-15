import QtQuick
import "../Services"

PopupShell {
    id: popup

    popupName: "powermenu"
    requestedOpen: PowerActions.popupOpen
    popupWidth: 230
    popupHeight: powerContent.implicitHeight
    focusTarget: powerContent
    closeFunction: function() {
        PowerActions.closePopup();
    }

    PowerMenuContent {
        id: powerContent
        anchors.fill: parent
        active: PowerActions.popupOpen
        closeFunction: function() {
            PowerActions.closePopup();
        }
    }
}
