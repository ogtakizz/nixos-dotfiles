import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts
import "../Services"

ColumnLayout {
    id: root

    property bool output: true
    property bool expanded: false
    property int maxVisibleItems: 10

    readonly property var activeNode: output
        ? Pipewire.defaultAudioSink : Pipewire.defaultAudioSource
    readonly property bool isMuted: !activeNode || !activeNode.audio
        ? true : activeNode.audio.muted
    readonly property bool isActive: activeNode !== null && activeNode.audio !== null && !isMuted
    readonly property string regularIcon: output ? "󰋋" : "󰍬"
    readonly property string mutedIcon: output ? "󰟎" : "󰍭"
    readonly property real deviceItemHeight: 28
    readonly property real deviceItemSpacing: 2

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

    ExpandableList {
        visible: root.expanded
        Layout.fillWidth: true
        maxVisibleItems: root.maxVisibleItems
        itemHeight: root.deviceItemHeight
        itemSpacing: root.deviceItemSpacing
        verticalPadding: 3

        Repeater {
            model: AudioDeviceService.nodes

            delegate: Rectangle {
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredHeight: root.deviceItemHeight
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
