import QtQuick
import "../Services"

BarPill {
    id: root

    property var hubScreen: null

    contentWidth: weatherRow.implicitWidth
    selected: NotificationService.hubOpen && NotificationService.hubTab === "weather"
    acceptedButtons: Qt.LeftButton | Qt.RightButton

    Row {
        id: weatherRow
        anchors.centerIn: parent
        spacing: 6

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: WeatherService.icon
            color: WeatherService.loading ? Theme.fgMuted : Theme.accent
            font.family: Theme.fontFamily
            font.pixelSize: 13

            Behavior on color {
                ColorAnimation { duration: 200 }
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: WeatherService.temperature
            color: Theme.fg
            font.family: Theme.fontFamily
            font.pixelSize: 12

            Behavior on color {
                ColorAnimation { duration: 200 }
            }
        }
    }

    onClicked: (mouse) => {
        if (mouse.button === Qt.RightButton)
            WeatherService.refresh();
        else {
            const anchor = root.mapToItem(null, root.width / 2, root.height);
            NotificationService.toggleHubTab("weather", anchor.x, root.hubScreen);
        }
    }
}
