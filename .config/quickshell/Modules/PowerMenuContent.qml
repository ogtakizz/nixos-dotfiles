import QtQuick
import "../Services"

FocusScope {
    id: root

    property bool active: false
    property var closeFunction: function() {}
    property int selectedIndex: 0

    implicitWidth: 198
    implicitHeight: actionColumn.implicitHeight + 16
        + (PowerActions.statusMessage !== "" ? 16 : 0)
    focus: active
    visible: active

    function triggerSelected() {
        if (selectedIndex < 0 || selectedIndex >= PowerActions.actions.length)
            return;
        PowerActions.runAction(PowerActions.actions[selectedIndex].id);
    }

    function triggerShortcut(key) {
        const action = PowerActions.actions.find(item => item.shortcut === key);
        if (action)
            PowerActions.runAction(action.id);
    }

    onActiveChanged: {
        if (active) {
            selectedIndex = 0;
            PowerActions.statusMessage = "";
            Qt.callLater(() => {
                if (root.active)
                    root.forceActiveFocus();
            });
        }
    }

    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_Escape) {
            closeFunction();
            event.accepted = true;
        } else if (event.key === Qt.Key_Down) {
            selectedIndex = Math.min(PowerActions.actions.length - 1, selectedIndex + 1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Up) {
            selectedIndex = Math.max(0, selectedIndex - 1);
            event.accepted = true;
        } else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                && event.modifiers === Qt.NoModifier) {
            triggerSelected();
            event.accepted = true;
        } else if (event.modifiers === Qt.NoModifier && event.text && event.text.length === 1) {
            const shortcut = event.text.toUpperCase();
            if (["P", "R", "X", "S", "L"].indexOf(shortcut) >= 0) {
                triggerShortcut(shortcut);
                event.accepted = true;
            }
        }
    }

    Rectangle {
        id: menuBackground
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: actionColumn.implicitHeight + 14
        radius: 0
        color: Theme.withOpacity(Theme.surfaceContainerHigh, 0.9)
        border.color: Theme.outline
        border.width: 1

        Column {
            id: actionColumn
            anchors.fill: parent
            anchors.margins: 7
            spacing: 3

            Repeater {
                model: PowerActions.actions

                delegate: Rectangle {
                    id: actionRow
                    required property var modelData
                    required property int index

                    readonly property bool available: PowerActions.isAvailable(modelData.id)
                    readonly property string unavailableReason: PowerActions.availabilityMessage(modelData.id)

                    width: actionColumn.width
                    height: available ? 29 : 41
                    radius: 0
                    color: index === root.selectedIndex || actionMouse.containsMouse
                        ? Theme.surfaceContainer : "transparent"
                    opacity: available ? 1 : 0.62

                    Column {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 6
                        spacing: 1

                        Row {
                            width: parent.width
                            height: 24
                            spacing: 8

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: actionRow.modelData.icon
                                color: actionRow.available ? Theme.fg : Theme.fgMuted
                                font.family: Theme.fontFamily
                                font.pixelSize: 13
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - shortcutBadge.width - 44
                                elide: Text.ElideRight
                                text: actionRow.modelData.label
                                color: actionRow.available ? Theme.fg : Theme.fgMuted
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                            }

                            Rectangle {
                                id: shortcutBadge
                                anchors.verticalCenter: parent.verticalCenter
                                width: 18
                                height: 18
                                radius: 0
                                color: Theme.withOpacity(Theme.bg, 0.8)
                                border.color: Theme.outline
                                border.width: 1

                                Text {
                                    anchors.centerIn: parent
                                    text: actionRow.modelData.shortcut
                                    color: Theme.fgMuted
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 9
                                    font.bold: true
                                }
                            }
                        }

                        Text {
                            visible: !actionRow.available
                            width: parent.width
                            elide: Text.ElideRight
                            text: actionRow.unavailableReason
                            color: Theme.error
                            font.family: Theme.fontFamily
                            font.pixelSize: 8
                        }
                    }

                    MouseArea {
                        id: actionMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: actionRow.available ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onEntered: root.selectedIndex = actionRow.index
                        onClicked: {
                            if (actionRow.available)
                                PowerActions.runAction(actionRow.modelData.id);
                            else
                                PowerActions.statusMessage = actionRow.unavailableReason;
                        }
                    }
                }
            }
        }
    }

    Text {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 14
        visible: PowerActions.statusMessage !== ""
        text: PowerActions.statusMessage
        color: Theme.error
        font.family: Theme.fontFamily
        font.pixelSize: 9
        elide: Text.ElideRight
    }
}
