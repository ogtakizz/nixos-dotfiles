import QtQuick
import "../Services"

BarPill {
    id: root

    property var hubScreen: null

    contentWidth: 18
    selected: SystemControlService.trayOpen

    Text {
        anchors.centerIn: parent
        text: "\uf313"
        color: SystemControlService.trayOpen ? Theme.accent : Theme.fg
        font.family: Theme.fontFamily
        font.pixelSize: 15
    }

    onClicked: {
        if (SystemControlService.trayOpen) {
            SystemControlService.setTrayOpen(false);
            return;
        }
        SystemControlService.openTray(root.hubScreen);
    }
}
