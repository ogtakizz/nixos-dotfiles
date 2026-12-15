import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import QtQuick
import QtQuick.Controls
import "../Services"

Item {
    id: root

    property var trayItem: null
    property bool iconFailed: false

    readonly property string itemTitle: {
        if (!trayItem)
            return "";
        const values = [trayItem.tooltipTitle, trayItem.title, trayItem.id];
        for (let i = 0; i < values.length; ++i) {
            if (typeof values[i] === "string" && values[i].trim() !== "")
                return values[i].trim();
        }
        return "";
    }
    readonly property string itemIcon: {
        if (!trayItem || typeof trayItem.icon !== "string")
            return "";
        return trayItem.icon;
    }
    readonly property bool needsAttention: trayItem
        && trayItem.status === Status.NeedsAttention
    readonly property bool hasMenu: trayItem && trayItem.hasMenu && trayItem.menu

    onTrayItemChanged: {
        if (!trayItem) {
            console.log("TrayIconItem: bound null tray item");
            return;
        }
        console.log(
            "TrayIconItem: bound",
            itemTitle || "(untitled)",
            "id=", trayItem.id || "(empty)",
            "hasMenu=", trayItem.hasMenu === true,
            "onlyMenu=", trayItem.onlyMenu === true,
            "menuPresent=", trayItem.menu !== null && trayItem.menu !== undefined
        );
    }

    function openNativeMenu(mouseButton) {
        if (!trayItem || !hasMenu) {
            console.warn(
                "TrayIconItem: cannot open menu",
                itemTitle || "(untitled)",
                "button=", mouseButton,
                "hasMenu=", trayItem ? trayItem.hasMenu === true : false,
                "onlyMenu=", trayItem ? trayItem.onlyMenu === true : false,
                "menuPresent=", trayItem && trayItem.menu !== null && trayItem.menu !== undefined
            );
            return false;
        }

        itemMenu.open();
        console.log(
            "TrayIconItem: menu open requested",
            itemTitle || "(untitled)",
            "button=", mouseButton,
            "anchorVisible=", itemMenu.visible
        );
        return true;
    }

    onItemIconChanged: iconFailed = false

    implicitWidth: Theme.barHeight - 8
    implicitHeight: Theme.barHeight - 8
    width: implicitWidth
    height: implicitHeight

    IconImage {
        id: appIcon
        anchors.centerIn: parent
        visible: root.itemIcon !== "" && !root.iconFailed
        source: root.itemIcon
        implicitSize: 15
        width: 15
        height: 15
        asynchronous: true

        onStatusChanged: {
            if (status === Image.Error)
                root.iconFailed = true;
            else if (status === Image.Ready)
                root.iconFailed = false;
        }
    }

    Text {
        anchors.centerIn: parent
        visible: !appIcon.visible || root.iconFailed
        text: root.itemTitle !== "" ? root.itemTitle.charAt(0).toUpperCase() : "?"
        color: root.needsAttention ? Theme.accent : Theme.fg
        font.family: Theme.fontFamily
        font.pixelSize: 12
    }

    Rectangle {
        visible: root.needsAttention
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.rightMargin: 2
        anchors.topMargin: 2
        width: 4
        height: 4
        radius: 0
        color: Theme.accent
    }

    QsMenuAnchor {
        id: itemMenu
        menu: root.hasMenu ? root.trayItem.menu : null
        anchor.item: root
        // The bar is top/right aligned: open below the icon and expand leftward.
        anchor.edges: Edges.Bottom | Edges.Right
        anchor.gravity: Edges.Bottom | Edges.Left

        onOpened: {
            console.log(
                "TrayIconItem: native menu opened",
                root.itemTitle || "(untitled)",
                "hasMenu=", root.trayItem ? root.trayItem.hasMenu === true : false,
                "onlyMenu=", root.trayItem ? root.trayItem.onlyMenu === true : false
            );
        }

        onClosed: {
            console.log("TrayIconItem: native menu closed", root.itemTitle || "(untitled)");
        }
    }

    MouseArea {
        id: iconMouse
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        onPressed: (mouse) => {
            console.log(
                "TrayIconItem: mouse press",
                root.itemTitle || "(untitled)",
                "button=", mouse.button,
                "hasMenu=", root.trayItem ? root.trayItem.hasMenu === true : false,
                "onlyMenu=", root.trayItem ? root.trayItem.onlyMenu === true : false,
                "menuPresent=", root.trayItem
                    && root.trayItem.menu !== null && root.trayItem.menu !== undefined
            );
        }

        onClicked: (mouse) => {
            if (!root.trayItem) {
                console.warn("TrayIconItem: click received with no tray item", mouse.button);
                return;
            }

            console.log(
                "TrayIconItem: click",
                root.itemTitle || "(untitled)",
                "button=", mouse.button,
                "hasMenu=", root.trayItem.hasMenu === true,
                "onlyMenu=", root.trayItem.onlyMenu === true,
                "menuPresent=", root.trayItem.menu !== null && root.trayItem.menu !== undefined
            );

            if (mouse.button === Qt.LeftButton) {
                if (root.trayItem.onlyMenu && root.hasMenu)
                    root.openNativeMenu(mouse.button);
                else
                    root.trayItem.activate();
            } else if (mouse.button === Qt.MiddleButton) {
                root.trayItem.secondaryActivate();
            } else if (mouse.button === Qt.RightButton) {
                root.openNativeMenu(mouse.button);
            }
        }

        onWheel: (wheel) => {
            if (!root.trayItem) {
                console.warn("TrayIconItem: wheel event received with no tray item");
                return;
            }
            const horizontal = wheel.angleDelta.x !== 0;
            const delta = horizontal ? wheel.angleDelta.x : wheel.angleDelta.y;
            if (delta !== 0)
                root.trayItem.scroll(delta, horizontal);
            wheel.accepted = true;
        }

        ToolTip.visible: containsMouse && root.itemTitle !== ""
        ToolTip.text: root.itemTitle
        ToolTip.delay: 500
        ToolTip.timeout: 5000
    }
}
