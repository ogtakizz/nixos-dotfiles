import QtQuick
import "../Services"

BarPill {
    id: root

    property var hubScreen: null

    contentWidth: clockText.implicitWidth
    selected: NotificationService.hubOpen && NotificationService.hubTab === "main"

    Text {
        id: clockText
        anchors.centerIn: parent
        text: Time.time
        color: Theme.fg
        font.family: Theme.fontFamily
        font.pixelSize: 12
        font.bold: true

        Behavior on color {
            ColorAnimation { duration: 200 }
        }
    }

    onClicked: {
        const anchor = root.mapToItem(null, root.width / 2, root.height);
        NotificationService.toggleHubTab("main", anchor.x, root.hubScreen);
    }
}
