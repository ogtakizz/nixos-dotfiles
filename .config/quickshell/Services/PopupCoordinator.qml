pragma Singleton

import Quickshell
import QtQuick

Singleton {
    id: root

    property string centeredPopup: ""

    function open(name) {
        if (name === "menu" || name === "clipboard")
            centeredPopup = name;
    }

    function close(name) {
        if (!name || centeredPopup === name)
            centeredPopup = "";
    }
}
