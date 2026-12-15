import QtQuick
import "../Services"

BarPill {
    id: root

    contentWidth: contentRow.implicitWidth
    selected: MenuService.menuOpen

    Row {
        id: contentRow
        anchors.centerIn: parent
        spacing: 7

        Grid {
            anchors.verticalCenter: parent.verticalCenter
            columns: 2
            spacing: 2

            Repeater {
                model: 4
                Rectangle {
                    width: 4
                    height: 4
                    radius: 1
                    color: Theme.accent
                }
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "Apps"
            color: Theme.fg
            font.family: Theme.fontFamily
            font.pixelSize: 12
        }
    }

    onClicked: MenuService.toggleMenu()
}
