import QtQuick
import "../Services"

Item {
    id: root

    property string label: ""
    property string detail: ""
    property real value: 0
    property real minValue: 0
    property real maxValue: 100
    // When empty, color follows the default CPU/RAM thresholds.
    property color arcColor: "transparent"
    property color trackColor: Theme.surfaceContainerHigh
    property real gaugeSize: 82
    property real arcWidth: 5
    property real arcInset: 5
    property bool showValue: true
    property string valueText: Math.round(root.value) + "%"
    property string centerIcon: ""

    implicitWidth: 100
    implicitHeight: gaugeSize + 34

    readonly property real normalizedValue: {
        const span = maxValue - minValue;
        if (span <= 0)
            return 0;
        return Math.max(0, Math.min(1, (value - minValue) / span));
    }
    readonly property color effectiveArcColor: arcColor.a > 0 ? arcColor : thresholdColor
    property color thresholdColor: "#FFFFFF"

    function updateThresholdColor() {
        if (value > 90)
            thresholdColor = "#F44336";
        else if (value > 60)
            thresholdColor = "#FF9800";
        else
            thresholdColor = "#FFFFFF";
    }

    Behavior on value {
        NumberAnimation {
            duration: 420
            easing.type: Easing.OutCubic
        }
    }

    Behavior on arcColor {
        ColorAnimation { duration: 300 }
    }

    Behavior on thresholdColor {
        ColorAnimation { duration: 300 }
    }

    Canvas {
        id: gaugeCanvas
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.gaugeSize
        height: root.gaugeSize
        antialiasing: true

        onPaint: {
            const context = getContext("2d");
            const centerX = width / 2;
            const centerY = height / 2;
            const radius = Math.min(width, height) / 2 - root.arcInset;
            const start = -Math.PI / 2;
            const progress = root.normalizedValue;

            context.clearRect(0, 0, width, height);
            context.lineWidth = root.arcWidth;
            context.lineCap = "butt";
            context.strokeStyle = root.trackColor.toString();
            context.beginPath();
            context.arc(centerX, centerY, radius, 0, Math.PI * 2, false);
            context.stroke();

            if (progress <= 0)
                return;
            context.strokeStyle = root.effectiveArcColor.toString();
            context.beginPath();
            context.arc(centerX, centerY, radius, start, start + Math.PI * 2 * progress, false);
            context.stroke();
        }
    }

    onValueChanged: {
        updateThresholdColor();
        gaugeCanvas.requestPaint();
    }
    onMinValueChanged: gaugeCanvas.requestPaint()
    onMaxValueChanged: gaugeCanvas.requestPaint()
    onArcColorChanged: gaugeCanvas.requestPaint()
    onThresholdColorChanged: gaugeCanvas.requestPaint()
    onTrackColorChanged: gaugeCanvas.requestPaint()
    Component.onCompleted: updateThresholdColor()

    Column {
        anchors.centerIn: gaugeCanvas
        spacing: 1

        Text {
            visible: root.centerIcon !== ""
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.centerIcon
            color: root.effectiveArcColor
            font.family: Theme.fontFamily
            font.pixelSize: Math.round(root.gaugeSize * 0.22)
        }

        Text {
            visible: root.showValue
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.valueText
            color: Theme.fg
            font.family: Theme.fontFamily
            font.pixelSize: 14
            font.bold: true
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.detail !== ""
            text: root.detail
            color: Theme.fgMuted
            font.family: Theme.fontFamily
            font.pixelSize: 8
        }
    }

    Text {
        anchors.top: gaugeCanvas.bottom
        anchors.topMargin: 3
        anchors.horizontalCenter: parent.horizontalCenter
        visible: root.label !== ""
        text: root.label
        color: Theme.fg
        font.family: Theme.fontFamily
        font.pixelSize: 9
        font.bold: true
    }
}
