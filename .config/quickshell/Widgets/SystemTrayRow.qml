import Quickshell.Services.SystemTray
import QtQuick

BarPill {
    id: root

    contentWidth: iconRow.implicitWidth
    interactionEnabled: false
    implicitWidth: iconRow.implicitWidth > 0
        ? iconRow.implicitWidth + horizontalPadding * 2 : 0
    visible: iconRow.implicitWidth > 0

    Row {
        id: iconRow
        anchors.centerIn: parent
        spacing: 7

        Repeater {
            model: SystemTray.items

            delegate: TrayIconItem {
                required property var modelData
                trayItem: modelData
                visible: modelData && modelData.status !== Status.Passive
            }
        }
    }
}
