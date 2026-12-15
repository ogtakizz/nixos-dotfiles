import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts
import "../Services"

ColumnLayout {
    id: root

    property bool output: true
    property bool expanded: false

    readonly property var activeNode: output
        ? Pipewire.defaultAudioSink : Pipewire.defaultAudioSource
    readonly property bool isMuted: !activeNode || !activeNode.audio
        ? true : activeNode.audio.muted
    readonly property bool isActive: activeNode !== null && activeNode.audio !== null && !isMuted
    readonly property string regularIcon: output ? "󰋋" : "󰍬"
    readonly property string mutedIcon: output ? "󰟎" : "󰍭"

    Layout.fillWidth: true
    Layout.fillHeight: false
    spacing: 0

    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: false
        Layout.preferredHeight: 56
        radius: 0
        color: Theme.withOpacity(Theme.surfaceContainer, 0.9)
        border.color: root.expanded ? Theme.accent : Theme.outline
        border.width: 1

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            spacing: 8

            Item {
                Layout.preferredWidth: 32
                Layout.fillHeight: true

                Rectangle {
                    anchors.centerIn: parent
                    width: 30
                    height: 30
                    radius: 0
                    color: root.isActive ? Theme.accentContainer : Theme.bg
                    border.color: root.isActive ? Theme.accent : Theme.outline
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: root.isMuted ? root.mutedIcon : root.regularIcon
                        color: root.isActive ? Theme.accentContainerFg : Theme.fgMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 16
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: root.activeNode !== null && root.activeNode.audio !== null
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: AudioDeviceService.toggleMute(root.activeNode)
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                RowLayout {
                    anchors.fill: parent
                    spacing: 6

                    Text {
                        Layout.fillWidth: true
                        text: AudioDeviceService.displayName(root.activeNode)
                        color: root.activeNode ? Theme.fg : Theme.fgMuted
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                    }

                    Text {
                        text: root.expanded ? "⌃" : "⌄"
                        color: Theme.fgMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.expanded = !root.expanded
                }
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: false
        Layout.preferredHeight: root.expanded
            ? Math.min(140, deviceRows.implicitHeight + 6) : 0
        visible: root.expanded
        clip: true
        radius: 0
        color: "transparent"
        border.width: 0

        Behavior on Layout.preferredHeight {
            NumberAnimation {
                duration: 180
                easing.type: Easing.OutCubic
            }
        }

        ColumnLayout {
            id: deviceRows
            anchors.fill: parent
            anchors.margins: 3
            spacing: 2

            Repeater {
                model: AudioDeviceService.nodes

                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: 28
                    visible: AudioDeviceService.isSelectable(modelData, root.output)
                    radius: 0
                    color: modelData === root.activeNode
                        ? Theme.withOpacity(Theme.accentContainer, 0.9)
                        : Theme.withOpacity(Theme.bg, 0.9)
                    border.color: modelData === root.activeNode ? Theme.accent : Theme.outline
                    border.width: 1

                    PwObjectTracker {
                        objects: AudioDeviceService.isSelectable(modelData, root.output)
                            ? [modelData] : []
                    }

                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        verticalAlignment: Text.AlignVCenter
                        text: AudioDeviceService.displayName(modelData)
                        color: Theme.fg
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: 9
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (AudioDeviceService.setDefault(modelData, root.output))
                                root.expanded = false;
                        }
                    }
                }
            }
        }
    }
}
