import Quickshell
import QtQuick
import "../Services"
import "../Widgets"

Scope {
  Variants {
    model: Quickshell.screens

    PanelWindow {
      required property var modelData
      screen: modelData

      anchors {
        top: true
        left: true
        right: true
      }

      implicitHeight: Theme.barHeight
      color: Theme.withOpacity(Theme.bg, 0.9)

      Behavior on color {
        ColorAnimation { duration: 200 }
      }

      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: {
          MenuService.setMenuOpen(false);
          ClipboardStore.close();
          NotificationService.setHubOpen(false);
          SystemControlService.setTrayOpen(false);
          WallpaperService.pickerOpen = false;
        }
      }

      MenuButton {
        id: menuButton
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: 8
      }

      WorkspacesPill {
        screen: modelData
        anchors.left: menuButton.right
        anchors.leftMargin: 8
        anchors.verticalCenter: parent.verticalCenter
      }

      WeatherWidget {
        hubScreen: modelData
        anchors.right: clockWidget.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
      }

      ClockWidget {
        id: clockWidget
        hubScreen: modelData
        anchors.centerIn: parent
      }

      DateWidget {
        hubScreen: modelData
        anchors.left: clockWidget.right
        anchors.leftMargin: 8
        anchors.verticalCenter: parent.verticalCenter
      }

      SystemTrayRow {
        id: systemTrayRow
        anchors.right: systemWidget.left
        anchors.rightMargin: systemTrayRow.visible ? 8 : 0
        anchors.verticalCenter: parent.verticalCenter
      }

      SystemWidget {
        id: systemWidget
        hubScreen: modelData
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
      }

    }
  }
}
