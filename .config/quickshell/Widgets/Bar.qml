import Quickshell
import QtQuick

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
      color: Theme.bg

      Behavior on color {
        ColorAnimation { duration: 200 }
      }

      ClockWidget {
        hubScreen: modelData
        anchors.centerIn: parent
      }

    }
  }
}
