import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import "../Services"

PanelWindow {
    id: toastWindow

    visible: !NotificationService.doNotDisturb
        && !NotificationService.hubOpen
        && NotificationService.activeToasts.length > 0

    anchors {
        top: true
        right: true
    }

    margins {
        top: Theme.barHeight + 8
        right: 12
    }

    implicitWidth: 340
    implicitHeight: Math.max(1, toastCol.implicitHeight)
    color: "transparent"

    WlrLayershell.namespace: "quickshell-notification-toasts"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    ColumnLayout {
        id: toastCol
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 8

        Repeater {
            model: NotificationService.activeToasts

            delegate: Rectangle {
                id: toastCard
                required property var modelData

                readonly property var notif: modelData ? modelData.notif : null
                readonly property string iconSource: notif && notif.appIcon
                    ? Quickshell.iconPath(notif.appIcon, true)
                    : ""

                Layout.fillWidth: true
                implicitHeight: innerCol.implicitHeight + 18
                radius: 0
                color: Theme.bg
                border.color: Theme.accent
                border.width: 1

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (toastCard.notif)
                            NotificationService.dismissToast(toastCard.notif);
                        NotificationService.openHubTab("main");
                    }
                }

                ColumnLayout {
                    id: innerCol
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        IconImage {
                            visible: toastCard.iconSource !== ""
                            source: toastCard.iconSource
                            implicitSize: 16
                            width: 16
                            height: 16
                            asynchronous: true
                            mipmap: true
                        }

                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: (toastCard.notif && toastCard.notif.appName)
                                ? toastCard.notif.appName
                                : "Notification"
                            color: Theme.accent
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.bold: true
                        }

                        Rectangle {
                            implicitWidth: 20
                            implicitHeight: 20
                            radius: 0
                            color: toastCloseMouse.containsMouse ? Theme.surfaceContainerHigh : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: "×"
                                color: Theme.fgMuted
                                font.family: Theme.fontFamily
                                font.pixelSize: 13
                            }

                            MouseArea {
                                id: toastCloseMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (toastCard.notif)
                                        NotificationService.dismiss(toastCard.notif);
                                }
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: text !== ""
                        elide: Text.ElideRight
                        text: toastCard.notif ? (toastCard.notif.summary || "") : ""
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.bold: true
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: text !== ""
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        text: toastCard.notif ? (toastCard.notif.body || "") : ""
                        color: Theme.fgMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }
                }
            }
        }
    }
}
