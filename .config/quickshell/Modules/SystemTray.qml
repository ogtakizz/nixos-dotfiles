import Quickshell
import Quickshell.Wayland
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../Services"
import "../Widgets"

PanelWindow {
    id: trayWindow

    screen: SystemControlService.trayScreen
    visible: SystemControlService.trayOpen

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"

    WlrLayershell.namespace: "quickshell-system-tray"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore

    property string networkView: "wifi"
    property bool networkExpanded: false
    property bool bluetoothExpanded: false
    property bool passwordDialogVisible: false
    property bool pendingNetworkIsFallback: false
    property var pendingNetwork: null
    property var audioSink: Pipewire.defaultAudioSink

    readonly property bool networkApiAvailable: Networking.backend !== NetworkBackendType.None
    readonly property bool bluetoothApiAvailable: Bluetooth.defaultAdapter !== null
    readonly property bool audioApiAvailable: Pipewire.ready && audioSink !== null && audioSink.audio !== null

    function closeTray() {
        passwordDialogVisible = false;
        pendingNetwork = null;
        pendingNetworkIsFallback = false;
        networkPassword.text = "";
        SystemControlService.shutdownMenuOpen = false;
        SystemControlService.setTrayOpen(false);
    }

    function cancelNetworkPassword() {
        passwordDialogVisible = false;
        pendingNetwork = null;
        pendingNetworkIsFallback = false;
        networkPassword.text = "";
    }

    function requiresPassword(security) {
        return security === WifiSecurityType.WpaPsk
            || security === WifiSecurityType.Wpa2Psk
            || security === WifiSecurityType.Sae;
    }

    function connectNetwork(network) {
        if (!network)
            return;
        SystemControlService.networkError = "";
        if (network.known || network.security === WifiSecurityType.Open
                || network.security === WifiSecurityType.Owe) {
            network.connect();
        } else if (requiresPassword(network.security)) {
            pendingNetwork = network;
            pendingNetworkIsFallback = false;
            passwordDialogVisible = true;
        } else {
            SystemControlService.networkError = "This Wi-Fi security type cannot be configured here";
        }
    }

    function connectFallbackNetwork(network) {
        if (!network)
            return;
        SystemControlService.networkError = "";
        if (network.known || !network.security || network.security === "--") {
            SystemControlService.connectFallbackNetwork(
                network.name,
                network.known,
                network.security
            );
        } else {
            pendingNetwork = network;
            pendingNetworkIsFallback = true;
            passwordDialogVisible = true;
        }
    }

    function submitNetworkPassword() {
        if (!pendingNetwork || !networkPassword.text) {
            SystemControlService.networkError = "Enter the Wi-Fi password";
            return;
        }
        const network = pendingNetwork;
        const isFallback = pendingNetworkIsFallback;
        const password = networkPassword.text;
        networkPassword.text = "";
        SystemControlService.networkError = "";
        passwordDialogVisible = false;
        if (isFallback) {
            pendingNetwork = null;
            SystemControlService.connectFallbackNetwork(
                network.name,
                network.known,
                network.security,
                password
            );
        } else {
            network.connectWithPsk(password);
        }
        pendingNetworkIsFallback = false;
    }

    onVisibleChanged: {
        if (visible) {
            trayCard.forceActiveFocus();
            if (!networkApiAvailable)
                SystemControlService.refreshFallbackNetworks();
            if (!bluetoothApiAvailable)
                SystemControlService.refreshFallbackBluetooth();
            if (!audioApiAvailable)
                SystemControlService.refreshFallbackVolume();
        } else {
            cancelNetworkPassword();
            SystemControlService.shutdownMenuOpen = false;
        }
    }

    Binding {
        target: SystemStats
        property: "monitoringEnabled"
        value: trayWindow.visible
    }

    Timer {
        interval: 15000
        repeat: true
        running: trayWindow.visible && !trayWindow.bluetoothApiAvailable
        onTriggered: SystemControlService.refreshFallbackBluetooth()
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: trayWindow.closeTray()
    }

    Rectangle {
        id: trayCard
        anchors {
            top: parent.top
            right: parent.right
            bottom: parent.bottom
        }
        anchors.topMargin: Theme.barHeight
        width: Math.min(560, parent.width - 24)
        radius: 0
        color: Theme.withOpacity(Theme.bg, 0.9)
        border.color: Theme.outline
        border.width: 1
        focus: true
        Keys.onEscapePressed: {
            if (passwordDialogVisible)
                trayWindow.cancelNetworkPassword();
            else if (SystemControlService.shutdownMenuOpen)
                SystemControlService.shutdownMenuOpen = false;
            else
                trayWindow.closeTray();
        }

        MouseArea {
            anchors.fill: parent
            onPressed: (mouse) => {
                mouse.accepted = true;
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: false
                Layout.preferredHeight: 58
                spacing: 10

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3

                    Text {
                        Layout.fillWidth: true
                        text: SystemControlService.userName + "@" + SystemControlService.hostName
                        color: Theme.fg
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                        font.bold: true
                    }

                    Text {
                        Layout.fillWidth: true
                        text: SystemControlService.windowManager
                        color: Theme.fgMuted
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                    }

                    RowLayout {
                        spacing: 5

                        Text {
                            text: "󰥔"
                            color: Theme.accent
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                        }

                        Text {
                            text: SystemControlService.uptimeText
                            color: Theme.fgMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                        }
                    }
                }

                Rectangle {
                    id: shutdownButton
                    Layout.preferredWidth: 94
                    Layout.preferredHeight: 36
                    radius: 0
                    color: SystemControlService.shutdownMenuOpen || shutdownMouse.containsMouse
                        ? Theme.surfaceContainerHigh : Theme.surfaceContainer
                    border.color: SystemControlService.shutdownMenuOpen ? Theme.accent : Theme.outline
                    border.width: 1

                    Row {
                        anchors.centerIn: parent
                        spacing: 6

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "󰐥"
                            color: Theme.error
                            font.family: Theme.fontFamily
                            font.pixelSize: 14
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Power"
                            color: Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                        }
                    }

                    MouseArea {
                        id: shutdownMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: SystemControlService.shutdownMenuOpen = !SystemControlService.shutdownMenuOpen
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: false
                Layout.preferredHeight: 56
                spacing: 10

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 0
                    color: Theme.withOpacity(Theme.surfaceContainer, 0.9)
                    border.color: Theme.outline
                    border.width: 1

                    Item {
                        anchors.fill: parent
                        anchors.margins: 5

                        RowLayout {
                            id: brightnessHeader
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            height: 14

                            Text {
                                text: "󰃠  Brightness"
                                color: Theme.fg
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                            }

                            Item { Layout.fillWidth: true }

                            Text {
                                text: Math.round(brightnessSlider.value) + "%"
                                color: Theme.fgMuted
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                            }
                        }

                        Slider {
                            id: brightnessSlider
                            objectName: "brightnessSlider"
                            z: 1
                            anchors.top: brightnessHeader.bottom
                            anchors.topMargin: 1
                            anchors.left: parent.left
                            anchors.right: parent.right
                            height: 22
                            from: 0
                            to: 100
                            value: SystemControlService.brightnessPercent
                            onValueChanged: {
                                if (pressed)
                                    SystemControlService.setBrightness(value);
                            }
                            onPressedChanged: {
                                if (!pressed)
                                    SystemControlService.setBrightness(value);
                            }

                            background: Rectangle {
                                x: brightnessSlider.leftPadding
                                y: brightnessSlider.topPadding
                                    + brightnessSlider.availableHeight / 2 - height / 2
                                width: brightnessSlider.availableWidth
                                height: 4
                                radius: 0
                                color: Theme.surfaceContainerHigh

                                Rectangle {
                                    width: brightnessSlider.visualPosition * parent.width
                                    height: parent.height
                                    radius: 0
                                    color: Theme.accent
                                }
                            }

                            handle: Rectangle {
                                x: brightnessSlider.leftPadding
                                    + brightnessSlider.visualPosition
                                    * (brightnessSlider.availableWidth - width)
                                y: brightnessSlider.topPadding
                                    + brightnessSlider.availableHeight / 2 - height / 2
                                width: 14
                                height: 14
                                radius: 7
                                color: Theme.accent
                                border.color: Theme.accentFg
                                border.width: 1
                            }
                        }

                        Text {
                            visible: SystemControlService.brightnessError !== ""
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: 9
                            text: SystemControlService.brightnessError
                            color: Theme.error
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: 8
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 0
                    color: Theme.withOpacity(Theme.surfaceContainer, 0.9)
                    border.color: Theme.outline
                    border.width: 1

                    Item {
                        anchors.fill: parent
                        anchors.margins: 5

                        RowLayout {
                            id: volumeHeader
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            height: 14

                            Text {
                                text: "󰕾  Output volume"
                                color: Theme.fg
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                            }

                            Item { Layout.fillWidth: true }

                            Text {
                                text: Math.round(volumeSlider.value) + "%"
                                color: Theme.fgMuted
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                            }
                        }

                        Slider {
                            id: volumeSlider
                            objectName: "volumeSlider"
                            z: 1
                            anchors.top: volumeHeader.bottom
                            anchors.topMargin: 1
                            anchors.left: parent.left
                            anchors.right: parent.right
                            height: 22
                            from: 0
                            to: 100
                            value: audioApiAvailable
                                ? Math.max(0, Math.min(100, audioSink.audio.volume * 100))
                                : SystemControlService.fallbackVolumePercent
                            function applyVolume() {
                                if (trayWindow.audioApiAvailable)
                                    trayWindow.audioSink.audio.volume = value / 100;
                                else
                                    SystemControlService.setFallbackVolume(value);
                            }
                            onValueChanged: {
                                if (pressed)
                                    applyVolume();
                            }
                            onPressedChanged: {
                                if (!pressed)
                                    applyVolume();
                            }

                            background: Rectangle {
                                x: volumeSlider.leftPadding
                                y: volumeSlider.topPadding
                                    + volumeSlider.availableHeight / 2 - height / 2
                                width: volumeSlider.availableWidth
                                height: 4
                                radius: 0
                                color: Theme.surfaceContainerHigh

                                Rectangle {
                                    width: volumeSlider.visualPosition * parent.width
                                    height: parent.height
                                    radius: 0
                                    color: Theme.accent
                                }
                            }

                            handle: Rectangle {
                                x: volumeSlider.leftPadding
                                    + volumeSlider.visualPosition
                                    * (volumeSlider.availableWidth - width)
                                y: volumeSlider.topPadding
                                    + volumeSlider.availableHeight / 2 - height / 2
                                width: 14
                                height: 14
                                radius: 7
                                color: Theme.accent
                                border.color: Theme.accentFg
                                border.width: 1
                            }
                        }

                        Text {
                            visible: !audioApiAvailable && SystemControlService.volumeError !== ""
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: 9
                            text: SystemControlService.volumeError
                            color: Theme.error
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: 8
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: networkExpanded ? 226 : 56
                radius: 0
                color: Theme.withOpacity(Theme.surfaceContainer, 0.9)
                border.color: Theme.outline
                border.width: 1
                clip: true

                Behavior on Layout.preferredHeight {
                    NumberAnimation {
                        duration: 180
                        easing.type: Easing.OutCubic
                    }
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 9
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 34
                        spacing: 8

                        Rectangle {
                            Layout.preferredWidth: 32
                            Layout.preferredHeight: 32
                            radius: 0
                            color: wifiEnabled
                                ? Theme.accentContainer
                                : Theme.bg
                            border.color: wifiEnabled ? Theme.accent : Theme.outline
                            border.width: 1

                            Text {
                                anchors.centerIn: parent
                                text: wifiEnabled ? "󰤨" : "󰤭"
                                color: wifiEnabled ? Theme.accentContainerFg : Theme.fgMuted
                                font.family: Theme.fontFamily
                                font.pixelSize: 16
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (trayWindow.networkApiAvailable) {
                                        Networking.wifiEnabled = !Networking.wifiEnabled;
                                    } else {
                                        SystemControlService.setFallbackWifiEnabled(!SystemControlService.fallbackWifiEnabled);
                                    }
                                }
                            }
                        }

                        Item {
                            id: networkHeading
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            ColumnLayout {
                                anchors.fill: parent
                                spacing: 1

                                Text {
                                    text: "Internet"
                                    color: Theme.fg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    font.bold: true
                                }

                                Text {
                                    text: trayWindow.networkApiAvailable
                                        ? (Networking.wifiEnabled ? "NetworkManager" : "Wi-Fi disabled")
                                        : (SystemControlService.fallbackWifiEnabled
                                            ? "NetworkManager command fallback" : "Wi-Fi disabled")
                                    color: Theme.fgMuted
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 9
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    networkExpanded = !networkExpanded;
                                    if (networkExpanded && !trayWindow.networkApiAvailable)
                                        SystemControlService.refreshFallbackNetworks();
                                }
                            }
                        }

                        Item { Layout.fillWidth: true }

                        Rectangle {
                            Layout.preferredWidth: 30
                            Layout.preferredHeight: 30
                            radius: 0
                            color: expandNetworkMouse.containsMouse ? Theme.surfaceContainerHigh : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: networkExpanded ? "⌃" : "⌄"
                                color: Theme.fg
                                font.family: Theme.fontFamily
                                font.pixelSize: 16
                            }

                            MouseArea {
                                id: expandNetworkMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    networkExpanded = !networkExpanded;
                                    if (networkExpanded && !trayWindow.networkApiAvailable)
                                        SystemControlService.refreshFallbackNetworks();
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        visible: networkExpanded
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 5

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 5

                            Repeater {
                                model: [
                                    { key: "wifi", label: "Wi-Fi" },
                                    { key: "ethernet", label: "Ethernet" }
                                ]

                                delegate: Rectangle {
                                    required property var modelData
                                    Layout.preferredWidth: 84
                                    Layout.preferredHeight: 24
                                    radius: 0
                                    color: networkView === modelData.key
                                        ? Theme.accentContainer
                                        : Theme.bg
                                    border.color: networkView === modelData.key
                                        ? Theme.accent : Theme.outline
                                    border.width: 1

                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.label
                                        color: networkView === modelData.key
                                            ? Theme.accentContainerFg : Theme.fgMuted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 9
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: networkView = modelData.key
                                    }
                                }
                            }

                            Item { Layout.fillWidth: true }

                            Text {
                                visible: networkView === "wifi" && !networkApiAvailable
                                text: "Command fallback"
                                color: Theme.fgMuted
                                font.family: Theme.fontFamily
                                font.pixelSize: 8
                            }
                        }

                        Flickable {
                            id: networkScroll
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            contentWidth: width
                            contentHeight: networkContent.implicitHeight
                            boundsBehavior: Flickable.StopAtBounds

                            ColumnLayout {
                                id: networkContent
                                width: networkScroll.width
                                spacing: 3

                                Repeater {
                                    model: Networking.devices

                                    delegate: ColumnLayout {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        spacing: 3
                                        visible: networkApiAvailable
                                            && networkView === "wifi"
                                            && modelData.type === DeviceType.Wifi

                                        Binding {
                                            target: modelData
                                            property: "scannerEnabled"
                                            value: trayWindow.networkExpanded && Networking.wifiEnabled
                                            when: modelData.type === DeviceType.Wifi
                                        }

                                        Repeater {
                                            model: modelData.networks

                                            delegate: Rectangle {
                                                required property var modelData
                                                Layout.fillWidth: true
                                                Layout.preferredHeight: 32
                                                radius: 0
                                                color: Theme.withOpacity(
                                                    networkMouse.containsMouse
                                                        ? Theme.surfaceContainerHigh : Theme.bg,
                                                    0.9
                                                )
                                                border.color: modelData.connected
                                                    ? Theme.accent : Theme.outline
                                                border.width: 1

                                                RowLayout {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 8
                                                    anchors.rightMargin: 8
                                                    spacing: 7

                                                    Text {
                                                        text: modelData.security === WifiSecurityType.Open
                                                            ? "󰤭" : "󰌾"
                                                        color: Theme.fgMuted
                                                        font.family: Theme.fontFamily
                                                        font.pixelSize: 11
                                                    }

                                                    Text {
                                                        Layout.fillWidth: true
                                                        text: modelData.name || "Hidden network"
                                                        color: Theme.fg
                                                        elide: Text.ElideRight
                                                        font.family: Theme.fontFamily
                                                        font.pixelSize: 9
                                                    }

                                                    Text {
                                                        text: Math.round(modelData.signalStrength * 100) + "%"
                                                        color: Theme.fgMuted
                                                        font.family: Theme.fontFamily
                                                        font.pixelSize: 8
                                                    }

                                                    Text {
                                                        visible: modelData.connected
                                                        text: "Connected"
                                                        color: Theme.accent
                                                        font.family: Theme.fontFamily
                                                        font.pixelSize: 8
                                                    }
                                                }

                                                MouseArea {
                                                    id: networkMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: trayWindow.connectNetwork(modelData)
                                                }

                                                Connections {
                                                    target: modelData
                                                    function onConnectionFailed(reason) {
                                                        SystemControlService.networkError =
                                                            "Connection to " + (modelData.name || "network")
                                                            + " failed (" + String(reason) + ")";
                                                        if (modelData.known
                                                                || modelData.security === WifiSecurityType.Open)
                                                            SystemControlService.connectFallbackNetwork(
                                                                modelData.name,
                                                                modelData.known,
                                                                modelData.security === WifiSecurityType.Open ? "" : "secure"
                                                            );
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                Repeater {
                                    model: SystemControlService.fallbackNetworks

                                    delegate: Rectangle {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 32
                                        visible: !networkApiAvailable && networkView === "wifi"
                                        radius: 0
                                        color: Theme.withOpacity(
                                            fallbackNetworkMouse.containsMouse
                                                ? Theme.surfaceContainerHigh : Theme.bg,
                                            0.9
                                        )
                                        border.color: modelData.active ? Theme.accent : Theme.outline
                                        border.width: 1

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: 8
                                            anchors.rightMargin: 8
                                            spacing: 7

                                            Text {
                                                text: modelData.security ? "󰌾" : "󰤭"
                                                color: Theme.fgMuted
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 11
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                text: modelData.name
                                                color: Theme.fg
                                                elide: Text.ElideRight
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 9
                                            }

                                            Text {
                                                text: modelData.signal + "%"
                                                color: Theme.fgMuted
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 8
                                            }
                                        }

                                        MouseArea {
                                            id: fallbackNetworkMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: trayWindow.connectFallbackNetwork(modelData)
                                        }
                                    }
                                }

                                Repeater {
                                    model: Networking.devices

                                    delegate: Rectangle {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 34
                                        visible: networkApiAvailable
                                            && networkView === "ethernet"
                                            && modelData.type === DeviceType.Wired
                                        radius: 0
                                        color: Theme.withOpacity(Theme.bg, 0.9)
                                        border.color: modelData.connected ? Theme.accent : Theme.outline
                                        border.width: 1

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: 8
                                            anchors.rightMargin: 8
                                            spacing: 7

                                            Text {
                                                text: "󰈀"
                                                color: Theme.accent
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 11
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                text: modelData.name
                                                color: Theme.fg
                                                elide: Text.ElideRight
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 9
                                            }

                                            Text {
                                                text: modelData.connected
                                                    ? "Connected"
                                                    : (modelData.hasLink ? "Disconnected" : "Cable unplugged")
                                                color: modelData.connected ? Theme.accent : Theme.fgMuted
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 8
                                            }
                                        }
                                    }
                                }

                                Repeater {
                                    model: SystemControlService.fallbackEthernetDevices

                                    delegate: Rectangle {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 34
                                        visible: !networkApiAvailable && networkView === "ethernet"
                                        radius: 0
                                        color: Theme.withOpacity(Theme.bg, 0.9)
                                        border.color: modelData.state === "connected"
                                            ? Theme.accent : Theme.outline
                                        border.width: 1

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: 8
                                            anchors.rightMargin: 8
                                            spacing: 7

                                            Text {
                                                text: "󰈀"
                                                color: Theme.accent
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 11
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                text: modelData.name
                                                color: Theme.fg
                                                elide: Text.ElideRight
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 9
                                            }

                                            Text {
                                                text: modelData.connection || modelData.state
                                                color: modelData.state === "connected" ? Theme.accent : Theme.fgMuted
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 8
                                            }
                                        }
                                    }
                                }

                                Text {
                                    visible: networkApiAvailable && networkView === "ethernet"
                                        && Networking.devices.values.filter(
                                            device => device.type === DeviceType.Wired
                                        ).length === 0
                                    Layout.fillWidth: true
                                    text: "No Ethernet devices found"
                                    color: Theme.fgMuted
                                    horizontalAlignment: Text.AlignHCenter
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 9
                                }

                                Text {
                                    visible: networkApiAvailable && networkView === "wifi"
                                        && !Networking.wifiEnabled
                                    Layout.fillWidth: true
                                    text: "Wi-Fi is disabled"
                                    color: Theme.fgMuted
                                    horizontalAlignment: Text.AlignHCenter
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 9
                                }

                                Text {
                                    visible: networkApiAvailable && networkView === "wifi"
                                        && Networking.devices.values.filter(
                                            device => device.type === DeviceType.Wifi
                                        ).length === 0
                                    Layout.fillWidth: true
                                    text: "No Wi-Fi devices found"
                                    color: Theme.fgMuted
                                    horizontalAlignment: Text.AlignHCenter
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 9
                                }

                                Text {
                                    visible: !networkApiAvailable
                                        && networkView === "ethernet"
                                        && SystemControlService.fallbackEthernetDevices.length === 0
                                    Layout.fillWidth: true
                                    text: "No Ethernet devices found"
                                    color: Theme.fgMuted
                                    horizontalAlignment: Text.AlignHCenter
                                    wrapMode: Text.Wrap
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 9
                                }

                                Text {
                                    visible: SystemControlService.networkError !== ""
                                    Layout.fillWidth: true
                                    text: SystemControlService.networkError
                                    color: Theme.error
                                    elide: Text.ElideRight
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 8
                                }
                            }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: bluetoothExpanded ? 150 : 56
                Layout.minimumHeight: bluetoothExpanded ? 120 : 56
                radius: 0
                color: Theme.withOpacity(Theme.surfaceContainer, 0.9)
                border.color: Theme.outline
                border.width: 1
                clip: true

                Behavior on Layout.preferredHeight {
                    NumberAnimation {
                        duration: 180
                        easing.type: Easing.OutCubic
                    }
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 9
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 32
                        spacing: 8

                        Rectangle {
                            Layout.preferredWidth: 32
                            Layout.preferredHeight: 32
                            radius: 0
                            color: bluetoothEnabled ? Theme.accentContainer : Theme.bg
                            border.color: bluetoothEnabled ? Theme.accent : Theme.outline
                            border.width: 1

                            Text {
                                anchors.centerIn: parent
                                text: bluetoothEnabled ? "󰂯" : "󰂲"
                                color: bluetoothEnabled ? Theme.accentContainerFg : Theme.fgMuted
                                font.family: Theme.fontFamily
                                font.pixelSize: 15
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (trayWindow.bluetoothApiAvailable)
                                        Bluetooth.defaultAdapter.enabled = !Bluetooth.defaultAdapter.enabled;
                                    else
                                        SystemControlService.setFallbackBluetoothPowered(
                                            !SystemControlService.fallbackBluetoothPowered
                                        );
                                }
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            ColumnLayout {
                                anchors.fill: parent
                                spacing: 1

                                Text {
                                    text: "Bluetooth"
                                    color: Theme.fg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    font.bold: true
                                }

                                Text {
                                    text: bluetoothEnabled ? "Enabled" : "Disabled"
                                    color: Theme.fgMuted
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 9
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: bluetoothExpanded = !bluetoothExpanded
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: 104
                            Layout.preferredHeight: 26
                            radius: 0
                            color: scanMouse.containsMouse
                                ? Theme.surfaceContainerHigh : Theme.bg
                            border.color: Theme.outline
                            border.width: 1

                            Text {
                                anchors.centerIn: parent
                                text: bluetoothScanning ? "Scanning…" : "Scan for devices"
                                color: bluetoothScanning ? Theme.accent : Theme.fg
                                font.family: Theme.fontFamily
                                font.pixelSize: 8
                            }

                            MouseArea {
                                id: scanMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                enabled: bluetoothEnabled
                                onClicked: {
                                    if (trayWindow.bluetoothApiAvailable)
                                        Bluetooth.defaultAdapter.discovering =
                                            !Bluetooth.defaultAdapter.discovering;
                                    else
                                        SystemControlService.setFallbackBluetoothScanning(
                                            !SystemControlService.fallbackBluetoothScanning
                                        );
                                }
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: 30
                            Layout.preferredHeight: 30
                            radius: 0
                            color: bluetoothExpandMouse.containsMouse
                                ? Theme.surfaceContainerHigh : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: bluetoothExpanded ? "⌃" : "⌄"
                                color: Theme.fg
                                font.family: Theme.fontFamily
                                font.pixelSize: 16
                            }

                            MouseArea {
                                id: bluetoothExpandMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: bluetoothExpanded = !bluetoothExpanded
                            }
                        }
                    }

                    Flickable {
                        id: bluetoothScroll
                        visible: bluetoothExpanded
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        contentWidth: width
                        contentHeight: bluetoothContent.implicitHeight
                        boundsBehavior: Flickable.StopAtBounds

                        ColumnLayout {
                            id: bluetoothContent
                            width: bluetoothScroll.width
                            spacing: 3

                            Repeater {
                                model: bluetoothApiAvailable
                                    ? Bluetooth.defaultAdapter.devices
                                    : SystemControlService.fallbackBluetoothDevices

                                delegate: Rectangle {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 30
                                    visible: bluetoothEnabled
                                        && (modelData.paired || bluetoothScanning)
                                    radius: 0
                                    color: Theme.withOpacity(
                                        bluetoothDeviceMouse.containsMouse
                                            ? Theme.surfaceContainerHigh : Theme.bg,
                                        0.9
                                    )
                                    border.color: modelData.connected ? Theme.accent : Theme.outline
                                    border.width: 1

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 8
                                        anchors.rightMargin: 8
                                        spacing: 7

                                        Text {
                                            text: modelData.connected ? "󰂱" : "󰂯"
                                            color: modelData.connected ? Theme.accent : Theme.fgMuted
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 11
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: modelData.name || modelData.deviceName || modelData.address
                                            color: Theme.fg
                                            elide: Text.ElideRight
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 9
                                        }

                                        Text {
                                            text: modelData.connected
                                                ? "Connected"
                                                : (modelData.paired
                                                    ? (modelData.pairing ? "Pairing…" : "Paired")
                                                    : "Pair & connect")
                                            color: modelData.connected ? Theme.accent : Theme.fgMuted
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 8
                                        }
                                    }

                                    MouseArea {
                                        id: bluetoothDeviceMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (trayWindow.bluetoothApiAvailable) {
                                                if (modelData.connected)
                                                    modelData.disconnect();
                                                else if (modelData.paired)
                                                    modelData.connect();
                                                else
                                                    modelData.pair();
                                            } else {
                                                SystemControlService.connectFallbackBluetooth(
                                                    modelData.address,
                                                    modelData.paired
                                                );
                                            }
                                        }
                                    }

                                    Connections {
                                        target: trayWindow.bluetoothApiAvailable ? modelData : null
                                        function onPairedChanged() {
                                            if (modelData.paired)
                                                modelData.connect();
                                        }
                                    }
                                }
                            }

                            Text {
                                visible: bluetoothEnabled
                                    && (bluetoothApiAvailable
                                        ? Bluetooth.defaultAdapter.devices.values.length === 0
                                        : SystemControlService.fallbackBluetoothDevices.length === 0)
                                Layout.fillWidth: true
                                text: bluetoothScanning
                                    ? "Searching for nearby devices…"
                                    : "No paired devices. Start a scan to find devices."
                                color: Theme.fgMuted
                                horizontalAlignment: Text.AlignHCenter
                                font.family: Theme.fontFamily
                                font.pixelSize: 9
                            }

                            Text {
                                visible: !bluetoothApiAvailable
                                    && SystemControlService.bluetoothError !== ""
                                Layout.fillWidth: true
                                text: SystemControlService.bluetoothError
                                color: Theme.error
                                elide: Text.ElideRight
                                font.family: Theme.fontFamily
                                font.pixelSize: 8
                            }
                        }
                    }
                }
            }

            Text {
                visible: SystemControlService.trayActionError !== ""
                Layout.fillWidth: true
                text: SystemControlService.trayActionError
                color: Theme.error
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: 9
            }

            AudioDeviceSelector {
                output: true
            }

            AudioDeviceSelector {
                output: false
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 126
                radius: 0
                color: Theme.withOpacity(Theme.surfaceContainer, 0.9)
                border.color: Theme.outline
                border.width: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 4
                    spacing: 4

                    Gauge {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        label: "CPU"
                        value: SystemStats.cpuUsage
                        detail: SystemStats.cpuTemperature
                    }

                    Gauge {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        label: "RAM"
                        value: SystemStats.memoryUsage
                        detail: SystemStats.usedMemoryGb.toFixed(1) + " GB"
                    }
                }
            }

            ProcessList {
                processes: SystemStats.processes
                errorMessage: SystemStats.errorMessage
            }
        }

        PowerMenuContent {
            id: shutdownMenu
            active: trayWindow.visible && SystemControlService.shutdownMenuOpen
            z: 5
            x: trayCard.width - width - 12
            y: 58
            width: implicitWidth
            height: implicitHeight
            closeFunction: function() {
                SystemControlService.shutdownMenuOpen = false;
                trayCard.forceActiveFocus();
            }
        }

        Rectangle {
            id: passwordOverlay
            anchors.fill: parent
            z: 10
            visible: passwordDialogVisible
            color: "#99000000"
            onVisibleChanged: {
                if (visible)
                    Qt.callLater(() => networkPassword.forceActiveFocus());
            }

            MouseArea {
                anchors.fill: parent
                onClicked: {}
            }

            Rectangle {
                id: passwordCard
                width: Math.min(340, parent.width - 36)
                height: 172
                anchors.centerIn: parent
                radius: 0
                color: Theme.withOpacity(Theme.surfaceContainer, 0.9)
                border.color: Theme.outline
                border.width: 1

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 9

                    Text {
                        Layout.fillWidth: true
                        text: "Connect to " + (pendingNetwork ? pendingNetwork.name : "Wi-Fi")
                        color: Theme.fg
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.bold: true
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 34
                        radius: 0
                        color: Theme.bg
                        border.color: networkPassword.activeFocus ? Theme.accent : Theme.outline
                        border.width: 1

                        TextInput {
                            id: networkPassword
                            anchors.fill: parent
                            anchors.leftMargin: 9
                            anchors.rightMargin: 9
                            verticalAlignment: TextInput.AlignVCenter
                            echoMode: TextInput.Password
                            color: Theme.fg
                            selectionColor: Theme.accent
                            selectedTextColor: Theme.accentFg
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            onAccepted: trayWindow.submitNetworkPassword()
                        }
                    }

                    Text {
                        visible: SystemControlService.networkError !== ""
                        Layout.fillWidth: true
                        text: SystemControlService.networkError
                        color: Theme.error
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: 8
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Item { Layout.fillWidth: true }

                        Rectangle {
                            Layout.preferredWidth: 78
                            Layout.preferredHeight: 28
                            radius: 0
                            color: cancelPasswordMouse.containsMouse
                                ? Theme.surfaceContainerHigh : Theme.bg
                            border.color: Theme.outline
                            border.width: 1

                            Text {
                                anchors.centerIn: parent
                                text: "Cancel"
                                color: Theme.fg
                                font.family: Theme.fontFamily
                                font.pixelSize: 9
                            }

                            MouseArea {
                                id: cancelPasswordMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    trayWindow.cancelNetworkPassword();
                                }
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: 78
                            Layout.preferredHeight: 28
                            radius: 0
                            color: submitPasswordMouse.containsMouse
                                ? Theme.accent : Theme.accentContainer

                            Text {
                                anchors.centerIn: parent
                                text: "Connect"
                                color: Theme.accentContainerFg
                                font.family: Theme.fontFamily
                                font.pixelSize: 9
                                font.bold: true
                            }

                            MouseArea {
                                id: submitPasswordMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: trayWindow.submitNetworkPassword()
                            }
                        }
                    }
                    }
                }
        }
    }

    PwObjectTracker {
        objects: trayWindow.audioSink ? [trayWindow.audioSink] : []
    }

    readonly property bool wifiEnabled: networkApiAvailable
        ? Networking.wifiEnabled : SystemControlService.fallbackWifiEnabled
    readonly property bool bluetoothEnabled: bluetoothApiAvailable
        ? Bluetooth.defaultAdapter.enabled : SystemControlService.fallbackBluetoothPowered
    readonly property bool bluetoothScanning: bluetoothApiAvailable
        ? Bluetooth.defaultAdapter.discovering : SystemControlService.fallbackBluetoothScanning

    Connections {
        target: trayWindow.pendingNetworkIsFallback ? null : trayWindow.pendingNetwork
        enabled: trayWindow.pendingNetwork !== null && !trayWindow.pendingNetworkIsFallback

        function onConnectionFailed(reason) {
            SystemControlService.networkError =
                "Connection to " + trayWindow.pendingNetwork.name
                + " failed (" + String(reason) + ")";
            if (trayWindow.requiresPassword(trayWindow.pendingNetwork.security))
                trayWindow.passwordDialogVisible = true;
        }

        function onConnectedChanged() {
            if (trayWindow.pendingNetwork && trayWindow.pendingNetwork.connected)
                trayWindow.pendingNetwork = null;
        }
    }
}
