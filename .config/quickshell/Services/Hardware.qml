pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick

Singleton {
    id: root

    // Set true temporarily to debug detection; logs to qs stdout.
    property bool debugBattery: false

    // Portable chassis types from DMI (SMBIOS spec).
    property var portableChassisTypes: ({
        "8": true,  // Portable
        "9": true,  // Laptop
        "10": true, // Notebook
        "11": true, // Handheld
        "14": true, // Sub Notebook
        "30": true, // Tablet
        "31": true, // Convertible
        "32": true  // Detachable
    })

    property string chassisTypeRaw: ""
    property bool chassisPortable: false
    property bool dmiRead: false
    // UPower properties may arrive async; avoid hiding pill during warmup.
    property bool upowerSettled: false

    readonly property var displayDevice: UPower.displayDevice

    function _isBatteryDevice(device) {
        return !!device
            && device.isPresent
            && device.type === UPowerDeviceType.Battery;
    }

    readonly property bool hasLaptopBattery: {
        if (displayDevice && displayDevice.isLaptopBattery)
            return true;
        if (_isBatteryDevice(displayDevice))
            return true;

        const devs = UPower.devices ? (UPower.devices.values || UPower.devices) : [];
        for (let i = 0; i < devs.length; i++) {
            const d = devs[i];
            if (_isBatteryDevice(d) && d.isLaptopBattery)
                return true;
        }
        // Fallback for systems where isLaptopBattery is not set but a battery exists.
        for (let i = 0; i < devs.length; i++) {
            if (_isBatteryDevice(devs[i]))
                return true;
        }
        return false;
    }

    // VM/mini-PC chassis can report 1/2; battery presence decides there.
    readonly property bool isLaptop: chassisPortable || hasLaptopBattery

    function logState(reason) {
        if (!debugBattery)
            return;
        const d = displayDevice;
        console.log("BatteryDebug[" + reason + "]"
            + " chassisType=" + chassisTypeRaw
            + " chassisPortable=" + chassisPortable
            + " dmiRead=" + dmiRead
            + " isLaptop=" + isLaptop
            + " hasLaptopBattery=" + hasLaptopBattery
            + " display.isLaptopBattery=" + (d ? d.isLaptopBattery : "null")
            + " display.isPresent=" + (d ? d.isPresent : "null")
            + " display.ready=" + (d ? d.ready : "null")
            + " display.percentage=" + (d ? d.percentage : "null"));
    }

    onIsLaptopChanged: logState("isLaptop")
    onHasLaptopBatteryChanged: logState("hasLaptopBattery")

    FileView {
        id: chassisFile
        path: "/sys/class/dmi/id/chassis_type"
        blockLoading: true

        onLoaded: {
            root.chassisTypeRaw = String(text() || "").trim();
            root.chassisPortable = root.portableChassisTypes[root.chassisTypeRaw] === true;
            root.dmiRead = true;
            root.logState("dmiLoaded");
        }

        onLoadFailed: (error) => {
            root.chassisTypeRaw = "";
            root.chassisPortable = false;
            root.dmiRead = true;
            root.logState("dmiFailed");
            if (error !== FileViewError.FileNotFound)
                console.warn("Hardware: failed to read chassis type:", error);
        }
    }
}
