import QtQuick
import Quickshell.Services.UPower
import "../Services"

BarPill {
    id: root

    property var hubScreen: null
    property var device: UPower.displayDevice

    property color normalColor: "#FFFFFF"
    property color warningColor: "#FF9800"
    property color criticalColor: "#F44336"
    property int warningThreshold: 50
    property int criticalThreshold: 15

    readonly property bool hasDevice: !!(device && (device.isPresent || device.isLaptopBattery || device.type === UPowerDeviceType.Battery))
    readonly property bool deviceKnownAbsent: !!(device && device.ready && !device.isPresent && !device.isLaptopBattery)
    readonly property real percentage: {
        if (!hasDevice || !device.ready)
            return 0;
        const raw = Number(device.percentage);
        const normalized = raw <= 1 ? raw * 100 : raw;
        return Math.max(0, Math.min(100, normalized));
    }
    readonly property bool charging: hasDevice && (
        device.state === UPowerDeviceState.Charging
        || device.state === UPowerDeviceState.PendingCharge
        || device.state === UPowerDeviceState.FullyCharged
    )
    readonly property color levelColor: {
        if (percentage > warningThreshold)
            return normalColor;
        if (percentage >= criticalThreshold)
            return warningColor;
        return criticalColor;
    }
    readonly property string batteryIcon: {
        if (charging)
            return "\uf0e7";
        if (!hasDevice || !device.ready)
            return "\uf240";
        if (percentage > 90)
            return "\uf240";
        if (percentage > 65)
            return "\uf241";
        if (percentage > 40)
            return "\uf242";
        if (percentage > 10)
            return "\uf243";
        return "\uf244";
    }
    readonly property string percentageText: hasDevice && device.ready ? Math.round(percentage) + "%" : "--"

    // Show on laptops. Keep visible during UPower warmup.
    visible: Hardware.isLaptop
    contentWidth: contentRow.implicitWidth
    selected: BatteryService.popupOpen && BatteryService.popupScreen === root.hubScreen

    Component.onCompleted: console.log("BP init vis="+visible+" isLaptop="+Hardware.isLaptop+" hasDev="+hasDevice+" ready="+(device?device.ready:null)+" present="+(device?device.isPresent:null)+" pct="+(device?device.percentage:null))
    onVisibleChanged: console.log("BP vis="+visible+" isLaptop="+Hardware.isLaptop)

    Row {
        id: contentRow
        anchors.centerIn: parent
        spacing: 6

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.batteryIcon
            color: root.charging ? Theme.accent : root.levelColor
            font.family: Theme.fontFamily
            font.pixelSize: 13

            Behavior on color {
                ColorAnimation { duration: 200 }
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.percentageText
            color: Theme.fg
            font.family: Theme.fontFamily
            font.pixelSize: 12
        }
    }

    onClicked: {
        const anchor = root.mapToItem(null, root.width / 2, root.height);
        BatteryService.togglePopup(root.hubScreen, anchor.x);
    }

    Component.onDestruction: {
        if (BatteryService.popupOpen && BatteryService.popupScreen === root.hubScreen)
            BatteryService.closePopup();
    }
}
