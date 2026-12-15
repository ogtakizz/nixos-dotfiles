import QtQuick
import "../Services"

Rectangle {
    id: root

    property int contentWidth: 0
    property bool selected: false
    property bool interactionEnabled: true
    property bool wheelEnabled: false
    property int acceptedButtons: Qt.LeftButton
    property int cursorShape: Qt.PointingHandCursor
    property int animationDuration: -1
    readonly property int horizontalPadding: 8
    default property alias contentData: contentArea.data

    signal clicked(var mouse)
    signal wheelScrolled(var wheel)

    implicitWidth: contentWidth + horizontalPadding * 2
    implicitHeight: Theme.barHeight - 8
    width: implicitWidth
    height: implicitHeight
    radius: 0
    color: Theme.pillBg
    border.color: selected || hoverHandler.hovered ? Theme.accent : Theme.outline
    border.width: 1

    Behavior on color {
        enabled: root.animationDuration !== 0
        ColorAnimation {
            duration: root.animationDuration < 0 ? 150 : root.animationDuration
        }
    }

    Behavior on border.color {
        enabled: root.animationDuration !== 0
        ColorAnimation {
            duration: root.animationDuration < 0 ? 200 : root.animationDuration
        }
    }

    MouseArea {
        anchors.fill: parent
        z: 1
        enabled: root.interactionEnabled || root.wheelEnabled
        acceptedButtons: root.interactionEnabled ? root.acceptedButtons : Qt.NoButton
        cursorShape: root.cursorShape
        onClicked: (mouse) => root.clicked(mouse)
        onWheel: (wheel) => root.wheelScrolled(wheel)
    }

    Item {
        id: contentArea
        anchors.fill: parent
        anchors.leftMargin: root.horizontalPadding
        anchors.rightMargin: root.horizontalPadding
    }

    HoverHandler {
        id: hoverHandler
    }

}
