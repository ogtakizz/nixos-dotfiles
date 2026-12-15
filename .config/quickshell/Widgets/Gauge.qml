import QtQuick
import "../Services"

Item {
    id: root

    property string label: ""
    property string detail: ""
    property real value: 0
    property color arcColor: "#FFFFFF"

    implicitWidth: 100
    implicitHeight: 116

    Behavior on value {
        NumberAnimation {
            duration: 420
            easing.type: Easing.OutCubic
        }
    }

    Behavior on arcColor {
        ColorAnimation { duration: 300 }
    }

    Canvas {
        id: gaugeCanvas
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        width: 82
        height: 82
        antialiasing: true

        onPaint: {
            const context = getContext("2d");
            const centerX = width / 2;
            const centerY = height / 2;
            const radius = Math.min(width, height) / 2 - 5;
            const start = -Math.PI / 2;
            const progress = Math.max(0, Math.min(1, root.value / 100));

            context.clearRect(0, 0, width, height);
            context.lineWidth = 5;
            context.lineCap = "butt";
            context.strokeStyle = Theme.surfaceContainerHigh.toString();
            context.beginPath();
            context.arc(centerX, centerY, radius, 0, Math.PI * 2, false);
            context.stroke();

            if (progress <= 0)
                return;
            context.strokeStyle = root.arcColor.toString();
            context.beginPath();
            context.arc(centerX, centerY, radius, start, start + Math.PI * 2 * progress, false);
            context.stroke();
        }
    }

    onValueChanged: {
        if (value > 90)
            arcColor = "#F44336";
        else if (value > 60)
            arcColor = "#FF9800";
        else
            arcColor = "#FFFFFF";
        gaugeCanvas.requestPaint();
    }

    onArcColorChanged: gaugeCanvas.requestPaint()

    Column {
        anchors.centerIn: gaugeCanvas
        spacing: 1

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Math.round(root.value) + "%"
            color: Theme.fg
            font.family: Theme.fontFamily
            font.pixelSize: 14
            font.bold: true
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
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
        text: root.label
        color: Theme.fg
        font.family: Theme.fontFamily
        font.pixelSize: 9
        font.bold: true
    }
}
