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
        anchors.right: batteryLoader.visible ? batteryLoader.left : systemWidget.left
        anchors.rightMargin: systemTrayRow.visible ? 8 : 0
        anchors.verticalCenter: parent.verticalCenter
      }

      Loader {
        id: batteryLoader
        active: Hardware.isLaptop
        visible: active && status === Loader.Ready
        anchors.right: systemWidget.left
        anchors.rightMargin: visible ? 8 : 0
        anchors.verticalCenter: parent.verticalCenter
        sourceComponent: BatteryPill {
          hubScreen: modelData
        }
        Component.onCompleted: console.log("BL init active="+active+" status="+status+" visible="+visible+" isLaptop="+Hardware.isLaptop+" itemW="+(item?item.width:null)+" itemVis="+(item?item.visible:null))
        onVisibleChanged: console.log("BL vis="+visible+" status="+status+" item="+item+" itemVis="+(item?item.visible:null)+" itemW="+(item?item.width:null)+" itemH="+(item?item.height:null)+" itemX="+(item?item.x:null))
        onStatusChanged: console.log("BL status="+status+" active="+active+" item="+item)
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
