import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Services.UPower
import "../Services"

Rectangle {
    id: root

    property int segmentHeight: 44
    property int iconPixelSize: 18
    property int radiusValue: 0

    readonly property bool profilesAvailable: typeof PowerProfiles !== "undefined"
    readonly property bool hasPerformance: profilesAvailable && PowerProfiles.hasPerformanceProfile
    readonly property var currentProfile: profilesAvailable ? PowerProfiles.profile : null
    readonly property string degradationReasonText: {
        if (!profilesAvailable)
            return "";
        if (PowerProfiles.degradationReason === PerformanceDegradationReason.LapDetected)
            return "Performance limited: lap detected";
        if (PowerProfiles.degradationReason === PerformanceDegradationReason.HighTemperature)
            return "Performance limited: high temperature";
        return "";
    }

    implicitHeight: contentColumn.implicitHeight
    color: "transparent"

    Column {
        id: contentColumn
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 6

        Rectangle {
            id: segmented
            width: parent.width
            height: root.segmentHeight
            radius: root.radiusValue
            color: Theme.surfaceContainer
            border.color: Theme.outline
            border.width: 1
            opacity: root.profilesAvailable ? 1 : 0.6

            RowLayout {
                anchors.fill: parent
                anchors.margins: 2
                spacing: 2

                Repeater {
                    model: [
                        {
                            name: "Power Saver",
                            icon: "\uf06c",
                            profile: PowerProfile.PowerSaver,
                            requiresPerformance: false
                        },
                        {
                            name: "Balanced",
                            icon: "\uf24e",
                            profile: PowerProfile.Balanced,
                            requiresPerformance: false
                        },
                        {
                            name: "Performance",
                            icon: "\uf0e7",
                            profile: PowerProfile.Performance,
                            requiresPerformance: true
                        }
                    ]

                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool supported: !modelData.requiresPerformance || root.hasPerformance
                        readonly property bool selected: root.currentProfile === modelData.profile
                        readonly property bool interactive: root.profilesAvailable && supported

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: root.radiusValue
                        color: selected ? Theme.accent
                            : (segmentMouse.containsMouse && interactive ? Theme.surfaceContainerHigh : "transparent")
                        border.color: selected ? Theme.accent : "transparent"
                        border.width: 1
                        opacity: supported ? 1 : 0.4

                        Behavior on color {
                            ColorAnimation { duration: 150 }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: modelData.icon
                            color: selected ? Theme.accentFg : (interactive ? Theme.fg : Theme.fgMuted)
                            font.family: Theme.fontFamily
                            font.pixelSize: root.iconPixelSize
                        }

                        MouseArea {
                            id: segmentMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
                            enabled: interactive
                            onClicked: PowerProfiles.profile = modelData.profile
                        }

                        ToolTip.visible: segmentMouse.containsMouse
                        ToolTip.delay: 400
                        ToolTip.timeout: 5000
                        ToolTip.text: {
                            if (!root.profilesAvailable)
                                return "power-profiles-daemon is not available";
                            if (!supported)
                                return modelData.name + " is not available on this machine";
                            if (modelData.profile === PowerProfile.Performance && root.degradationReasonText !== "")
                                return modelData.name + " (" + root.degradationReasonText + ")";
                            return modelData.name;
                        }
                    }
                }
            }
        }

        Text {
            visible: !root.profilesAvailable
            width: parent.width
            text: "Power profiles unavailable (power-profiles-daemon not running)"
            color: Theme.fgMuted
            font.family: Theme.fontFamily
            font.pixelSize: 9
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
        }
    }
}
