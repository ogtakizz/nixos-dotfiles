import Quickshell.Hyprland
import QtQuick
import "../Services"

Item {
    id: root

    property int workspaceId: 1
    property bool focused: false

    implicitWidth: 20
    implicitHeight: 20
    width: implicitWidth
    height: implicitHeight

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: root.focused
            ? Theme.accent
            : (workspaceMouse.containsMouse ? Theme.surfaceContainerHigh : "transparent")

        Text {
            anchors.centerIn: parent
            text: root.workspaceId
            color: root.focused ? Theme.accentFg : Theme.fgMuted
            font.family: Theme.fontFamily
            font.pixelSize: 11
            font.bold: root.focused
        }

        MouseArea {
            id: workspaceMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Hyprland.dispatch("workspace " + root.workspaceId)
        }
    }
}
