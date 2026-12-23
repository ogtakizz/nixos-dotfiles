import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../Services"

Item {
    id: root

    property int maxVisibleItems: 10
    property real itemHeight: 32
    property real itemSpacing: 3
    property real verticalPadding: 0

    default property alias contentData: contentColumn.data

    readonly property real maxListHeight: maxVisibleItems * itemHeight
        + Math.max(0, maxVisibleItems - 1) * itemSpacing
        + verticalPadding * 2
    readonly property real contentHeight: contentColumn.implicitHeight + verticalPadding * 2
    readonly property real fittedHeight: Math.min(contentHeight, maxListHeight)
    readonly property bool overflowing: contentHeight > maxListHeight + 0.5

    Layout.fillWidth: true
    Layout.preferredHeight: fittedHeight
    implicitHeight: fittedHeight
    clip: true

    Flickable {
        id: flick
        anchors.fill: parent
        contentWidth: width
        contentHeight: root.contentHeight
        clip: true
        interactive: root.overflowing
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick

        ScrollBar.vertical: ScrollBar {
            policy: root.overflowing ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
            padding: 0
            minimumSize: 0.1
            contentItem: Rectangle {
                implicitWidth: 4
                radius: 0
                color: Theme.withOpacity(Theme.fgMuted, 0.75)
            }
            background: Rectangle {
                implicitWidth: 4
                radius: 0
                color: Theme.withOpacity(Theme.surfaceContainerHigh, 0.35)
            }
        }

        ColumnLayout {
            id: contentColumn
            x: 0
            y: root.verticalPadding
            width: flick.width - (root.overflowing ? 6 : 0)
            spacing: root.itemSpacing
        }
    }
}
