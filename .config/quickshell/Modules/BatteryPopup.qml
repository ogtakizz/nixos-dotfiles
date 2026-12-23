import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.UPower
import QtQuick
import QtQuick.Layouts
import "../Services"
import "../Widgets"

PanelWindow {
    id: root

    screen: BatteryService.popupScreen
    visible: true
    color: "transparent"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    WlrLayershell.namespace: "quickshell-battery-popup"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore

    property var device: UPower.displayDevice

    readonly property var healthDevice: {
        const d = device;
        if (d && d.ready && d.healthSupported)
            return d;
        const devs = UPower.devices ? (UPower.devices.values || UPower.devices) : [];
        for (let i = 0; i < devs.length; i++) {
            const b = devs[i];
            if (b && b.ready && b.healthSupported && b.isPresent && (b.isLaptopBattery || b.type === UPowerDeviceType.Battery))
                return b;
        }
        for (let i = 0; i < devs.length; i++) {
            const b = devs[i];
            if (b && b.ready && b.healthSupported)
                return b;
        }
        return d;
    }

    property color batteryNormalColor: "#FFFFFF"
    property color batteryWarningColor: "#FF9800"
    property color batteryCriticalColor: "#F44336"
    property color healthArcColor: "#F44336"
    property int batteryWarningThreshold: 50
    property int batteryCriticalThreshold: 15
    property int popupWidthValue: 360
    property int popupHeightValue: 340

    readonly property bool hasDevice: !!(device && (device.isPresent || device.isLaptopBattery))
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
    )
    readonly property bool fullyCharged: hasDevice && device.state === UPowerDeviceState.FullyCharged
    readonly property color batteryColor: {
        if (percentage > batteryWarningThreshold)
            return batteryNormalColor;
        if (percentage >= batteryCriticalThreshold)
            return batteryWarningColor;
        return batteryCriticalColor;
    }
    readonly property string timeLabel: {
        if (!hasDevice || !device.ready)
            return "";
        if (charging && device.timeToFull > 0)
            return formatDuration(device.timeToFull) + " until full";
        if (!charging && !fullyCharged && device.timeToEmpty > 0)
            return formatDuration(device.timeToEmpty) + " remaining";
        return "";
    }
    readonly property bool healthSupported: !!(healthDevice && healthDevice.ready && healthDevice.healthSupported)
    readonly property real healthPercentage: {
        if (!healthSupported)
            return 0;
        const raw = Number(healthDevice.healthPercentage);
        const normalized = raw <= 1 ? raw * 100 : raw;
        return Math.max(0, Math.min(100, normalized));
    }
    readonly property string healthText: healthSupported ? Math.round(healthPercentage) + "%" : "--"

    function formatDuration(seconds) {
        const totalMinutes = Math.max(0, Math.round(seconds / 60));
        const hours = Math.floor(totalMinutes / 60);
        const minutes = totalMinutes % 60;
        if (hours > 0)
            return hours + "h " + minutes + "m";
        return minutes + "m";
    }

    function closePopup() {
        BatteryService.closePopup();
    }

    Component.onCompleted: card.forceActiveFocus()

    Connections {
        target: BatteryService
        function onPopupScreenChanged() {
            // Close if the target screen no longer matches this popup instance.
            if (BatteryService.popupOpen && root.screen !== BatteryService.popupScreen)
                root.closePopup();
        }
    }

    Connections {
        target: Hyprland
        function onFocusedMonitorChanged() {
            // Avoid stale popup on monitor focus changes.
            if (BatteryService.popupOpen && BatteryService.popupScreen !== Hyprland.focusedMonitor?.screen)
                root.closePopup();
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: root.closePopup()
    }

    Rectangle {
        id: card
        width: Math.min(root.popupWidthValue, parent.width - 24)
        height: Math.min(root.popupHeightValue, parent.height - Theme.barHeight - 24)
        anchors.top: parent.top
        anchors.topMargin: Theme.barHeight
        x: {
            const anchorX = BatteryService.popupAnchorX;
            const targetX = anchorX >= 0 ? anchorX - width / 2 : (parent.width - width) / 2;
            return Math.max(12, Math.min(targetX, parent.width - width - 12));
        }
        radius: 0
        color: Theme.withOpacity(Theme.bg, 0.9)
        border.color: Theme.outline
        border.width: 1
        focus: true

        Keys.onEscapePressed: root.closePopup()

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: (mouse) => mouse.accepted = true
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    Layout.fillWidth: true
                    text: "Battery"
                    color: Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    font.bold: true
                }

                Text {
                    visible: root.hasDevice
                    text: root.charging ? "Charging" : (root.fullyCharged ? "Full" : "On battery")
                    color: Theme.fgMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 170

                Gauge {
                    id: batteryGauge
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    width: 160
                    height: 170
                    gaugeSize: 132
                    arcWidth: 7
                    arcInset: 6
                    minValue: 0
                    maxValue: 100
                    value: root.percentage
                    arcColor: root.batteryColor
                    showValue: true
                    valueText: root.hasDevice && root.device && root.device.ready ? Math.round(root.percentage) + "%" : "--"
                    centerIcon: root.charging ? "\uf0e7" : ""
                    detail: ""
                    label: ""
                }

                Item {
                    anchors.top: parent.top
                    anchors.right: parent.right
                    width: 90
                    height: 120

                    Gauge {
                        id: healthGauge
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: parent.top
                        width: 76
                        height: 92
                        gaugeSize: 64
                        arcWidth: 5
                        arcInset: 5
                        minValue: 0
                        maxValue: 100
                        value: root.healthSupported ? root.healthPercentage : 0
                        arcColor: root.healthArcColor
                        showValue: false
                        centerIcon: "\uf004"
                        detail: ""
                        label: ""
                    }

                    Text {
                        anchors.top: healthGauge.bottom
                        anchors.topMargin: 2
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "Health " + root.healthText
                        color: Theme.fgMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 9
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                visible: root.timeLabel !== ""
                text: root.timeLabel
                color: Theme.fgMuted
                font.family: Theme.fontFamily
                font.pixelSize: 10
                horizontalAlignment: Text.AlignHCenter
            }

            Item {
                Layout.fillHeight: true
                Layout.fillWidth: true
            }

            PowerProfileSelector {
                Layout.fillWidth: true
            }
        }
    }
}
