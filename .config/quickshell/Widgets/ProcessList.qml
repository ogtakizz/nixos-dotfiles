import QtQuick
import QtQuick.Layouts
import "../Services"

Rectangle {
    id: root

    property var processes: []
    property string errorMessage: ""
    property string sortBy: "cpu"

    Layout.fillWidth: true
    Layout.fillHeight: true
    Layout.minimumHeight: 180
    radius: 0
    color: Theme.withOpacity(Theme.surfaceContainer, 0.9)
    border.color: Theme.outline
    border.width: 1

    function formatMemory(kb) {
        const mb = Math.max(0, Number(kb) || 0) / 1024;
        if (mb >= 1000)
            return (mb / 1024).toFixed(1) + " GB";
        return Math.round(mb) + " MB";
    }

    function syncModel() {
        const rows = Array.isArray(processes) ? processes.slice() : [];
        rows.sort((a, b) => {
            const aValue = sortBy === "cpu" ? a.cpuPercent : a.rssKb;
            const bValue = sortBy === "cpu" ? b.cpuPercent : b.rssKb;
            if (bValue !== aValue)
                return bValue - aValue;
            return String(a.name).localeCompare(String(b.name));
        });
        const topRows = rows.slice(0, 15);
        const wantedNames = topRows.map(row => String(row.name));

        for (let i = processModel.count - 1; i >= 0; i--) {
            if (wantedNames.indexOf(processModel.get(i).name) === -1)
                processModel.remove(i);
        }

        for (let targetIndex = 0; targetIndex < topRows.length; targetIndex++) {
            const row = topRows[targetIndex];
            const name = String(row.name || "unknown");
            let currentIndex = -1;
            for (let i = targetIndex; i < processModel.count; i++) {
                if (processModel.get(i).name === name) {
                    currentIndex = i;
                    break;
                }
            }

            if (currentIndex === -1) {
                processModel.insert(targetIndex, {
                    name: name,
                    cpuPercent: 0,
                    rssKb: 0,
                    processCount: 0
                });
            } else if (currentIndex !== targetIndex) {
                processModel.move(currentIndex, targetIndex, 1);
            }

            processModel.setProperty(targetIndex, "cpuPercent", Number(row.cpuPercent) || 0);
            processModel.setProperty(targetIndex, "rssKb", Number(row.rssKb) || 0);
            processModel.setProperty(targetIndex, "processCount", Number(row.processCount) || 0);
        }

        while (processModel.count > topRows.length)
            processModel.remove(processModel.count - 1);
    }

    onProcessesChanged: syncModel()
    onSortByChanged: syncModel()
    Component.onCompleted: syncModel()

    ListModel {
        id: processModel
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 9
        spacing: 5

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 24
            spacing: 8

            Text {
                text: "Processes"
                color: Theme.fg
                font.family: Theme.fontFamily
                font.pixelSize: 10
                font.bold: true
            }

            Item { Layout.fillWidth: true }

            Text {
                text: "SORT"
                color: Theme.fgMuted
                font.family: Theme.fontFamily
                font.pixelSize: 8
            }

            Repeater {
                model: [
                    { key: "cpu", label: "CPU" },
                    { key: "ram", label: "RAM" }
                ]

                delegate: Rectangle {
                    required property var modelData
                    Layout.preferredWidth: 38
                    Layout.preferredHeight: 22
                    radius: 0
                    color: root.sortBy === modelData.key
                        ? Theme.accentContainer : Theme.bg
                    border.color: root.sortBy === modelData.key ? Theme.accent : Theme.outline
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: modelData.label
                        color: root.sortBy === modelData.key ? Theme.accentContainerFg : Theme.fgMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 8
                        font.bold: root.sortBy === modelData.key
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.sortBy = modelData.key
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 16
            visible: root.errorMessage !== ""
            Text {
                Layout.fillWidth: true
                text: root.errorMessage
                color: Theme.error
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: 8
            }
        }

        ListView {
            id: processView
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 130
            model: processModel
            clip: true
            spacing: 2
            boundsBehavior: Flickable.StopAtBounds

            delegate: RowLayout {
                required property string name
                required property real cpuPercent
                required property real rssKb
                required property int processCount
                width: processView.width
                height: 22
                spacing: 8

                Text {
                    Layout.fillWidth: true
                    text: processCount > 1 ? name + " ×" + processCount : name
                    color: Theme.fg
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: 9
                }

                Text {
                    Layout.preferredWidth: 64
                    horizontalAlignment: Text.AlignRight
                    text: root.sortBy === "cpu"
                        ? cpuPercent.toFixed(1) + "%"
                        : root.formatMemory(rssKb)
                    color: root.sortBy === "cpu" ? Theme.accent : Theme.fgMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 9
                }
            }

            Text {
                anchors.centerIn: parent
                visible: processModel.count === 0
                text: root.errorMessage !== "" ? "Process data unavailable" : "Collecting process data…"
                color: Theme.fgMuted
                font.family: Theme.fontFamily
                font.pixelSize: 9
            }
        }
    }
}
