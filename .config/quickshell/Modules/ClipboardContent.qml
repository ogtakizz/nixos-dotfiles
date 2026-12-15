import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "../Services"

Item {
    id: root

    property bool active: false
    property bool clearArmed: false
    readonly property bool hasUnpinnedEntries: ClipboardStore.entries.some(entry => !entry.pinned)

    function copyCurrent() {
        if (historyList.currentIndex < 0 || historyList.currentIndex >= historyList.count)
            return;
        ClipboardStore.copyEntry(ClipboardStore.entriesModel.get(historyList.currentIndex).entryId);
    }

    function toggleCurrentPin() {
        if (historyList.currentIndex < 0 || historyList.currentIndex >= historyList.count)
            return;
        ClipboardStore.togglePinned(ClipboardStore.entriesModel.get(historyList.currentIndex).entryId);
    }

    function deleteCurrent() {
        if (historyList.currentIndex < 0 || historyList.currentIndex >= historyList.count)
            return;
        ClipboardStore.deleteEntry(ClipboardStore.entriesModel.get(historyList.currentIndex).entryId);
        historyList.currentIndex = Math.min(historyList.currentIndex, historyList.count - 1);
    }

    onActiveChanged: {
        if (active) {
            historyList.currentIndex = historyList.count > 0 ? 0 : -1;
            Qt.callLater(() => historyList.forceActiveFocus());
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: 0
        color: Theme.withOpacity(Theme.bg, 0.9)
        border.color: Theme.outline
        border.width: 1

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        text: "Clipboard history"
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: 15
                        font.bold: true
                    }

                    Text {
                        text: historyList.count + " entries"
                        color: Theme.fgMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                    }
                }

                Rectangle {
                    implicitWidth: clearLabel.implicitWidth + 18
                    implicitHeight: 28
                    radius: 0
                    color: clearMouse.containsMouse
                        ? Theme.withOpacity(Theme.error, 0.28)
                        : Theme.withOpacity(Theme.surfaceContainer, 0.9)
                    border.color: clearArmed ? Theme.error : Theme.outline
                    border.width: 1
                    opacity: root.hasUnpinnedEntries ? 1 : 0.45

                    Text {
                        id: clearLabel
                        anchors.centerIn: parent
                        text: clearArmed ? "Confirm clear" : "Clear all"
                        color: clearArmed ? Theme.error : Theme.fgMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        font.bold: clearArmed
                    }

                    MouseArea {
                        id: clearMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: root.hasUnpinnedEntries
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            if (root.clearArmed) {
                                ClipboardStore.clearUnpinned();
                                root.clearArmed = false;
                                clearTimer.stop();
                            } else {
                                root.clearArmed = true;
                                clearTimer.restart();
                            }
                        }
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
                clip: true

                ListView {
                    id: historyList
                    anchors.fill: parent
                    anchors.margins: 6
                    clip: true
                    spacing: 4
                    model: ClipboardStore.entriesModel
                    currentIndex: -1

                    Keys.onDownPressed: (event) => {
                        if (historyList.count > 0) {
                            currentIndex = Math.min(historyList.count - 1, currentIndex + 1);
                            historyList.positionViewAtIndex(currentIndex, ListView.Contain);
                        }
                        event.accepted = true;
                    }

                    Keys.onUpPressed: (event) => {
                        if (historyList.count > 0) {
                            currentIndex = Math.max(0, currentIndex - 1);
                            historyList.positionViewAtIndex(currentIndex, ListView.Contain);
                        }
                        event.accepted = true;
                    }

                    Keys.onReturnPressed: (event) => {
                        root.copyCurrent();
                        event.accepted = true;
                    }

                    Keys.onEnterPressed: (event) => {
                        root.copyCurrent();
                        event.accepted = true;
                    }

                    Keys.onDeletePressed: (event) => {
                        root.deleteCurrent();
                        event.accepted = true;
                    }

                    Keys.onPressed: (event) => {
                        if (event.key === Qt.Key_P) {
                            root.toggleCurrentPin();
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Escape) {
                            ClipboardStore.close();
                            event.accepted = true;
                        }
                    }

                    delegate: Rectangle {
                        id: entryCard
                        required property string entryId
                        required property string hash
                        required property string kind
                        required property string mime
                        required property double timestamp
                        required property bool pinned
                        required property string payloadPath
                        required property string preview
                        required property int imageWidth
                        required property int imageHeight
                        required property int size
                        required property int index

                        property bool expanded: false
                        property string fullText: preview
                        readonly property bool selected: index === historyList.currentIndex

                        width: historyList.width
                        height: kind === "image" ? 88 : (expanded ? 112 : 68)
                        radius: 0
                        color: selected
                            ? Theme.withOpacity(Theme.accentContainer, 0.65)
                            : (pinned
                                ? Theme.withOpacity(Theme.accentContainer, 0.35)
                                : Theme.withOpacity(Theme.surfaceContainerHigh, 0.7))
                        border.color: selected ? Theme.accent : (pinned ? Theme.accent : Theme.outline)
                        border.width: selected || pinned ? 1 : 0

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: historyList.currentIndex = entryCard.index
                            onClicked: {
                                historyList.currentIndex = entryCard.index;
                                ClipboardStore.copyEntry(entryCard.entryId);
                            }
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 6
                            spacing: 8

                            Item {
                                Layout.preferredWidth: entryCard.kind === "image" ? 70 : 30
                                Layout.preferredHeight: entryCard.kind === "image" ? 70 : 30

                                Image {
                                    anchors.fill: parent
                                    visible: entryCard.kind === "image"
                                    source: visible ? "file://" + entryCard.payloadPath : ""
                                    sourceSize.width: 96
                                    sourceSize.height: 96
                                    fillMode: Image.PreserveAspectFit
                                    asynchronous: true
                                    cache: false
                                }

                                Text {
                                    anchors.centerIn: parent
                                    visible: entryCard.kind === "text"
                                    text: "T"
                                    color: Theme.accent
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 18
                                    font.bold: true
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                spacing: 3

                                Text {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    wrapMode: entryCard.expanded ? Text.Wrap : Text.NoWrap
                                    maximumLineCount: entryCard.expanded ? 3 : 1
                                    text: entryCard.kind === "image"
                                        ? (entryCard.imageWidth > 0 && entryCard.imageHeight > 0
                                            ? "Image  •  " + entryCard.imageWidth + " × " + entryCard.imageHeight
                                            : "Image")
                                        : (entryCard.expanded ? entryCard.fullText : entryCard.preview)
                                    color: Theme.fg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    Layout.fillHeight: entryCard.expanded
                                }

                                Text {
                                    Layout.fillWidth: true
                                    visible: entryCard.kind === "image"
                                    text: Math.round(entryCard.size / 1024) + " KB"
                                    color: Theme.fgMuted
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 9
                                }

                                FileView {
                                    id: fullTextFile
                                    path: ""

                                    onLoaded: entryCard.fullText = text()
                                    onLoadFailed: (error) => {
                                        console.warn("ClipboardContent: unable to load full text:", error);
                                    }
                                }
                            }

                            Rectangle {
                                implicitWidth: 24
                                implicitHeight: 24
                                radius: 0
                                color: entryCard.pinned
                                    ? Theme.withOpacity(Theme.accent, 0.8)
                                    : (pinMouse.containsMouse ? Theme.surfaceContainer : "transparent")

                                Text {
                                    anchors.centerIn: parent
                                    text: entryCard.pinned ? "◆" : "◇"
                                    color: entryCard.pinned ? Theme.accentFg : Theme.fgMuted
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                }

                                MouseArea {
                                    id: pinMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: ClipboardStore.togglePinned(entryCard.entryId)
                                }
                            }

                            Rectangle {
                                visible: entryCard.kind === "text"
                                implicitWidth: 24
                                implicitHeight: 24
                                radius: 0
                                color: expandMouse.containsMouse ? Theme.surfaceContainer : "transparent"

                                Text {
                                    anchors.centerIn: parent
                                    text: entryCard.expanded ? "−" : "+"
                                    color: Theme.fgMuted
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 13
                                    font.bold: true
                                }

                                MouseArea {
                                    id: expandMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        entryCard.expanded = !entryCard.expanded;
                                        if (entryCard.expanded) {
                                            entryCard.fullText = entryCard.preview;
                                            fullTextFile.path = entryCard.payloadPath;
                                        } else {
                                            fullTextFile.path = "";
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                implicitWidth: 24
                                implicitHeight: 24
                                radius: 0
                                color: deleteMouse.containsMouse
                                    ? Theme.withOpacity(Theme.error, 0.28)
                                    : "transparent"

                                Text {
                                    anchors.centerIn: parent
                                    text: "×"
                                    color: deleteMouse.containsMouse ? Theme.error : Theme.fgMuted
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 15
                                }

                                MouseArea {
                                    id: deleteMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: ClipboardStore.deleteEntry(entryCard.entryId)
                                }
                            }
                        }

                        Component.onCompleted: {
                            if (kind === "text")
                                fullText = preview;
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: ClipboardStore.entriesModel.count === 0
                    text: ClipboardStore.loaded ? "Clipboard history is empty" : "Loading history..."
                    color: Theme.fgMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: ClipboardStore.entries.length > ClipboardStore.maxEntries
                        ? ClipboardStore.statusMessage + "  •  Over limit while all older entries are pinned"
                        : ClipboardStore.statusMessage
                    color: ClipboardStore.watcherAvailable ? Theme.fgMuted : Theme.error
                    font.family: Theme.fontFamily
                    font.pixelSize: 9
                }

                Text {
                    text: "Enter copy  •  Del remove  •  P pin  •  Esc close"
                    color: Theme.fgMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 9
                }
            }
        }
    }

    Timer {
        id: clearTimer
        interval: 3000
        repeat: false
        onTriggered: root.clearArmed = false
    }
}
