import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import QtQuick.Dialogs
import Qt.labs.folderlistmodel

PanelWindow {
    id: pickerWindow

    visible: WallpaperService.pickerOpen

    anchors {
        top: true
        right: true
    }

    margins {
        top: 8
        right: 12
    }

    implicitWidth: 740
    implicitHeight: 520
    color: "transparent"

    WlrLayershell.namespace: "quickshell-wallpaper-picker"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore

    FolderDialog {
        id: folderDialog
        title: "Select Wallpaper Directory"
        currentFolder: WallpaperService.folderUrl
        onAccepted: {
            if (selectedFolder)
                WallpaperService.setDirectory(selectedFolder.toString());
        }
    }

    FolderListModel {
        id: subfoldersModel
        folder: WallpaperService.folderUrl
        showDirs: true
        showFiles: false
        showDotAndDotDot: false
        sortField: FolderListModel.Name
    }

    FolderListModel {
        id: imagesModel
        folder: WallpaperService.folderUrl
        showDirs: false
        showFiles: true
        showDotAndDotDot: false
        caseSensitive: false
        nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.bmp"]
        sortField: FolderListModel.Name
    }

    Rectangle {
        id: container
        anchors.fill: parent
        radius: 14
        color: Theme.bg
        border.color: Theme.outline
        border.width: 1
        focus: pickerWindow.visible

        Behavior on color {
            ColorAnimation { duration: 200 }
        }

        Behavior on border.color {
            ColorAnimation { duration: 200 }
        }

        Keys.onEscapePressed: WallpaperService.pickerOpen = false

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 10

            // Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    width: 10
                    height: 10
                    radius: 5
                    color: Theme.accent
                }

                Text {
                    text: "Wallpapers"
                    color: Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: 15
                    font.bold: true
                }

                Text {
                    visible: WallpaperService.isGenerating
                    text: "Generating Matugen colors..."
                    color: Theme.accent
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                }

                Item {
                    Layout.fillWidth: true
                }

                // Dark / Light mode toggle
                Rectangle {
                    implicitWidth: modeText.implicitWidth + 18
                    implicitHeight: 28
                    radius: 8
                    color: modeMouse.containsMouse ? Theme.surfaceContainerHigh : Theme.surfaceContainer
                    border.color: Theme.outline
                    border.width: 1

                    Text {
                        id: modeText
                        anchors.centerIn: parent
                        text: WallpaperService.colorMode === "dark" ? "Mode: Dark" : "Mode: Light"
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }

                    MouseArea {
                        id: modeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const nextMode = WallpaperService.colorMode === "dark" ? "light" : "dark";
                            WallpaperService.setColorMode(nextMode);
                        }
                    }
                }

                // Close button
                Rectangle {
                    implicitWidth: 28
                    implicitHeight: 28
                    radius: 8
                    color: closeMouse.containsMouse ? Theme.surfaceContainerHigh : Theme.surfaceContainer
                    border.color: Theme.outline
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: "×"
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: 15
                        font.bold: true
                    }

                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: WallpaperService.pickerOpen = false
                    }
                }
            }

            // Directory bar
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                // Parent folder button
                Rectangle {
                    implicitWidth: 32
                    implicitHeight: 32
                    radius: 8
                    color: upMouse.containsMouse ? Theme.surfaceContainerHigh : Theme.surfaceContainer
                    border.color: Theme.outline
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: "↑"
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        font.bold: true
                    }

                    MouseArea {
                        id: upMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: WallpaperService.goUpDirectory()
                    }
                }

                // Path input
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 32
                    radius: 8
                    color: Theme.surfaceContainer
                    border.color: dirInput.activeFocus ? Theme.accent : Theme.outline
                    border.width: 1

                    TextInput {
                        id: dirInput
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true
                        selectByMouse: true
                        color: Theme.fg
                        selectionColor: Theme.accent
                        selectedTextColor: Theme.accentFg
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        text: WallpaperService.wallpaperDir

                        onAccepted: WallpaperService.setDirectory(text)

                        Connections {
                            target: WallpaperService
                            function onWallpaperDirChanged() {
                                dirInput.text = WallpaperService.wallpaperDir;
                            }
                        }
                    }
                }

                // Apply typed path button
                Rectangle {
                    implicitWidth: goText.implicitWidth + 18
                    implicitHeight: 32
                    radius: 8
                    color: goMouse.containsMouse ? Theme.accent : Theme.accentContainer

                    Text {
                        id: goText
                        anchors.centerIn: parent
                        text: "Go"
                        color: goMouse.containsMouse ? Theme.accentFg : Theme.accentContainerFg
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.bold: true
                    }

                    MouseArea {
                        id: goMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: WallpaperService.setDirectory(dirInput.text)
                    }
                }

                // Native folder dialog button
                Rectangle {
                    implicitWidth: browseText.implicitWidth + 18
                    implicitHeight: 32
                    radius: 8
                    color: browseMouse.containsMouse ? Theme.surfaceContainerHigh : Theme.surfaceContainer
                    border.color: Theme.outline
                    border.width: 1

                    Text {
                        id: browseText
                        anchors.centerIn: parent
                        text: "Browse"
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }

                    MouseArea {
                        id: browseMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: folderDialog.open()
                    }
                }
            }

            // Subdirectories strip
            ListView {
                Layout.fillWidth: true
                implicitHeight: subfoldersModel.count > 0 ? 28 : 0
                visible: subfoldersModel.count > 0
                orientation: ListView.Horizontal
                spacing: 6
                clip: true
                model: subfoldersModel

                delegate: Rectangle {
                    required property string fileName
                    required property string filePath

                    implicitWidth: folderLabel.implicitWidth + 16
                    implicitHeight: 26
                    radius: 6
                    color: subMouse.containsMouse ? Theme.surfaceContainerHigh : Theme.surfaceContainer
                    border.color: Theme.outline
                    border.width: 1

                    Text {
                        id: folderLabel
                        anchors.centerIn: parent
                        text: fileName + "/"
                        color: Theme.fgMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }

                    MouseArea {
                        id: subMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: WallpaperService.setDirectory(filePath)
                    }
                }
            }

            // Wallpaper thumbnail grid
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 10
                color: Theme.surfaceContainer
                border.color: Theme.outline
                border.width: 1
                clip: true

                GridView {
                    id: wallpaperGrid
                    anchors.fill: parent
                    anchors.margins: 8
                    cellWidth: Math.floor(width / 3)
                    cellHeight: 146
                    clip: true
                    model: imagesModel

                    delegate: Item {
                        required property string fileName
                        required property string filePath
                        required property url fileUrl

                        readonly property bool isActive: filePath === WallpaperService.currentWallpaper

                        width: wallpaperGrid.cellWidth
                        height: wallpaperGrid.cellHeight

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 5
                            radius: 10
                            color: Theme.surfaceContainerHigh
                            border.color: isActive ? Theme.accent : (cardMouse.containsMouse ? Theme.fgMuted : Theme.outline)
                            border.width: isActive ? 2 : 1
                            clip: true

                            Image {
                                anchors.fill: parent
                                anchors.bottomMargin: 24
                                source: fileUrl
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                sourceSize: Qt.size(260, 140)
                                smooth: true
                            }

                            Rectangle {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                height: 24
                                color: isActive ? Theme.accent : Theme.bg

                                Text {
                                    anchors.fill: parent
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8
                                    verticalAlignment: Text.AlignVCenter
                                    elide: Text.ElideRight
                                    text: fileName
                                    color: isActive ? Theme.accentFg : Theme.fg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    font.bold: isActive
                                }
                            }

                            MouseArea {
                                id: cardMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: WallpaperService.applyWallpaper(filePath)
                            }
                        }
                    }
                }

                Column {
                    anchors.centerIn: parent
                    spacing: 6
                    visible: imagesModel.count === 0

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "No wallpapers found"
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        font.bold: true
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: WallpaperService.wallpaperDir
                        color: Theme.fgMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }
                }
            }

            // Footer status
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    text: imagesModel.count + (imagesModel.count === 1 ? " image" : " images")
                    color: Theme.fgMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                }

                Item {
                    Layout.fillWidth: true
                }

                Text {
                    Layout.maximumWidth: 500
                    elide: Text.ElideLeft
                    text: WallpaperService.lastError !== ""
                        ? WallpaperService.lastError
                        : (WallpaperService.statusMessage !== ""
                            ? WallpaperService.statusMessage
                            : WallpaperService.currentWallpaper)
                    color: WallpaperService.lastError !== "" ? Theme.error : Theme.fgMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                }
            }
        }
    }
}
