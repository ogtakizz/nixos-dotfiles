pragma Singleton

import Quickshell
import QtQuick

Singleton {
    id: root

    readonly property date now: clock.date
    readonly property string time: Qt.formatDateTime(clock.date, "hh:mm")

    readonly property string date: {
        const formatted = Qt.locale().toString(clock.date, "ddd, d").replace(/\.,/, ",");
        return formatted ? formatted.charAt(0).toUpperCase() + formatted.slice(1) : "";
    }

    readonly property string fullDate: {
        const formatted = Qt.locale().toString(clock.date, "dddd, d MMMM");
        return formatted ? formatted.charAt(0).toUpperCase() + formatted.slice(1) : "";
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
}
