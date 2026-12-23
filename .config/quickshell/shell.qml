//@ pragma UseQApplication

import Quickshell
import QtQuick
import "Modules"
import "Services"

Scope {
  WallpaperBackground{}
  Bar{}
  SystemTray{}
  AppMenu{}
  CenteredMenuPopup{}
  ClipboardPopup{}
  PowerMenuPopup{}
  Loader {
    active: BatteryService.popupOpen && Hardware.isLaptop
    sourceComponent: Component {
      BatteryPopup {}
    }
  }
  CenterHub{}
  NotificationToasts{}
}
