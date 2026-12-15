import QtQuick
import "../Services"

BarPill {
    id: root

    property var hubScreen: null

    contentWidth: dateRow.implicitWidth
    selected: NotificationService.hubOpen && NotificationService.hubTab === "main"

    Row {
        id: dateRow
        anchors.centerIn: parent
        spacing: 6

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Time.date
            color: Theme.fg
            font.family: Theme.fontFamily
            font.pixelSize: 12

            Behavior on color {
                ColorAnimation { duration: 200 }
            }
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            visible: NotificationService.count > 0 || NotificationService.doNotDisturb
            width: 7
            height: 7
            radius: 4
            color: NotificationService.doNotDisturb ? Theme.fgMuted : Theme.accent
        }
    }

    onClicked: {
        const anchor = root.mapToItem(null, root.width / 2, root.height);
        NotificationService.toggleHubTab("main", anchor.x, root.hubScreen);
    }
}
