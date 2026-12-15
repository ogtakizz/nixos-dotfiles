import QtQuick
import "../Services"

PopupShell {
    popupName: "clipboard"
    requestedOpen: ClipboardStore.clipboardOpen
    popupWidth: 620
    popupHeight: 700
    closeFunction: function() {
        ClipboardStore.close();
    }

    ClipboardContent {
        anchors.fill: parent
        active: ClipboardStore.clipboardOpen
    }
}
