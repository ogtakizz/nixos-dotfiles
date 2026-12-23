import Quickshell
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import "../Services"

Item {
    id: menuWindow

    property bool active: false
    property string selectedCategory: "All"
    property alias focusTarget: searchInput

    implicitWidth: 460
    implicitHeight: 540

    readonly property var categoriesList: [
        "All", "Internet", "Development", "System",
        "Utilities", "Media", "Office", "Graphics", "Games"
    ]

    readonly property bool calcMode: searchInput.text.startsWith("=")
    readonly property string calcExpression: calcMode ? searchInput.text.slice(1) : ""
    readonly property string calcResult: calcMode ? CalculatorService.evaluate(calcExpression) : ""
    readonly property bool calcValid: calcMode && calcResult !== null && calcResult !== ""
    readonly property string calcDisplay: {
        if (!calcMode)
            return "";
        if (calcExpression.trim() === "")
            return "digite uma expressão";
        if (calcValid)
            return calcResult;
        return "expressão inválida";
    }

    function closeMenu() {
        searchInput.focus = false;
        MenuService.setMenuOpen(false);
    }

    function launchSelected(entry) {
        if (!entry)
            return;
        searchInput.focus = false;
        MenuService.launchEntry(entry);
    }

    function submitCurrent() {
        if (calcMode) {
            if (calcValid) {
                CalculatorService.copy(calcResult);
                closeMenu();
            }
            return;
        }

        const list = filteredModel.values;
        if (list && appList.currentIndex >= 0 && appList.currentIndex < list.length)
            launchSelected(list[appList.currentIndex]);
    }

    function _categoryAliases(cat) {
        switch (cat) {
        case "Internet":
            return ["network", "webbrowser", "email", "chat", "instantmessaging"];
        case "Development":
            return ["development", "ide", "building", "debugger", "revisioncontrol"];
        case "System":
            return ["system", "settings", "desktopsettings", "hardware", "monitor", "packagemanager"];
        case "Utilities":
            return ["utility", "accessories", "texteditor", "filemanager", "archiving"];
        case "Media":
            return ["audiovideo", "audio", "video", "music", "player"];
        case "Office":
            return ["office", "wordprocessor", "spreadsheet", "presentation", "calendar"];
        case "Graphics":
            return ["graphics", "2dgraphics", "3dgraphics", "photography", "viewer"];
        case "Games":
            return ["game", "arcade", "strategy", "simulation"];
        default:
            return [];
        }
    }

    function _matchesCategory(entry, category) {
        if (category === "All")
            return true;
        const cats = entry.categories;
        if (!cats || cats.length === 0)
            return false;
        const aliases = _categoryAliases(category);
        for (let i = 0; i < cats.length; i++) {
            const c = String(cats[i]).toLowerCase();
            if (aliases.indexOf(c) !== -1)
                return true;
        }
        return false;
    }

    function _matchScore(entry, query) {
        if (!query)
            return 0;

        const name = (entry.name || "").toLowerCase();
        if (name === query)
            return 0;
        if (name.startsWith(query))
            return 1;
        if (name.indexOf(query) !== -1)
            return 2;

        const generic = (entry.genericName || "").toLowerCase();
        if (generic.indexOf(query) !== -1)
            return 3;

        const keywords = entry.keywords;
        if (keywords && keywords.length > 0) {
            for (let i = 0; i < keywords.length; i++) {
                if (String(keywords[i]).toLowerCase().indexOf(query) !== -1)
                    return 4;
            }
        }

        const comment = (entry.comment || "").toLowerCase();
        if (comment.indexOf(query) !== -1)
            return 5;

        const cats = entry.categories;
        if (cats && cats.length > 0) {
            for (let i = 0; i < cats.length; i++) {
                if (String(cats[i]).toLowerCase().indexOf(query) !== -1)
                    return 6;
            }
        }

        const idStr = (entry.id || "").toLowerCase();
        if (idStr.indexOf(query) !== -1)
            return 7;

        return -1;
    }

    function filterAndSortEntries(entries, rawQuery, category) {
        if (!entries)
            return [];

        const query = (rawQuery || "").trim().toLowerCase();
        const scored = [];

        for (let i = 0; i < entries.length; i++) {
            const entry = entries[i];
            if (!entry || entry.noDisplay)
                continue;
            if (!_matchesCategory(entry, category))
                continue;

            const score = _matchScore(entry, query);
            if (score >= 0)
                scored.push({ entry: entry, score: score });
        }

        scored.sort((a, b) => {
            if (a.score !== b.score)
                return a.score - b.score;
            return AppUsage.compareEntries(a.entry, b.entry);
        });

        return scored.map(item => item.entry);
    }

    onActiveChanged: {
        if (active) {
            searchInput.text = "";
            selectedCategory = "All";
            appList.currentIndex = 0;
            appList.positionViewAtBeginning();
            Qt.callLater(() => {
                if (menuWindow.active)
                    searchInput.forceActiveFocus();
            });
        } else {
            searchInput.focus = false;
        }
    }

    Rectangle {
        id: container
        anchors.fill: parent
        radius: 0
        color: Theme.withOpacity(Theme.bg, 0.9)
        border.color: Theme.outline
        border.width: 1

        Behavior on color {
            ColorAnimation { duration: 200 }
        }

        Behavior on border.color {
            ColorAnimation { duration: 200 }
        }

        // Swallow clicks inside the card so they don't hit the dismiss backdrop
        MouseArea {
            anchors.fill: parent
            onPressed: (mouse) => {
                mouse.accepted = true;
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 10

            // Search bar
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 38
                radius: 0
                color: Theme.withOpacity(Theme.surfaceContainer, 0.9)
                border.color: searchInput.activeFocus ? Theme.accent : Theme.outline
                border.width: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 8
                    spacing: 8

                    Text {
                        text: ">"
                        color: Theme.accent
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        font.bold: true
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        Text {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            text: "Search applications..."
                            color: Theme.fgMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            visible: searchInput.text === ""
                        }

                        TextInput {
                            id: searchInput
                            anchors.fill: parent
                            verticalAlignment: TextInput.AlignVCenter
                            clip: true
                            selectByMouse: true
                            color: Theme.fg
                            selectionColor: Theme.accent
                            selectedTextColor: Theme.accentFg
                            font.family: Theme.fontFamily
                            font.pixelSize: 12

                            onTextChanged: {
                                appList.currentIndex = 0;
                            }

                            onAccepted: {
                                menuWindow.submitCurrent();
                            }

                            Keys.onEscapePressed: (event) => {
                                menuWindow.closeMenu();
                                event.accepted = true;
                            }

                            Keys.onDownPressed: (event) => {
                                if (appList.count > 0) {
                                    appList.currentIndex = Math.min(appList.count - 1, appList.currentIndex + 1);
                                    appList.positionViewAtIndex(appList.currentIndex, ListView.Contain);
                                }
                                event.accepted = true;
                            }

                            Keys.onUpPressed: (event) => {
                                if (appList.count > 0) {
                                    appList.currentIndex = Math.max(0, appList.currentIndex - 1);
                                    appList.positionViewAtIndex(appList.currentIndex, ListView.Contain);
                                }
                                event.accepted = true;
                            }
                        }
                    }

                    Rectangle {
                        visible: searchInput.text !== ""
                        implicitWidth: 22
                        implicitHeight: 22
                        radius: 0
                        color: clearMouse.containsMouse ? Theme.surfaceContainerHigh : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: "×"
                            color: Theme.fgMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                            font.bold: true
                        }

                        MouseArea {
                            id: clearMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                searchInput.text = "";
                                searchInput.forceActiveFocus();
                            }
                        }
                    }
                }
            }

            // Category filter strip
            ListView {
                Layout.fillWidth: true
                implicitHeight: 28
                orientation: ListView.Horizontal
                spacing: 6
                clip: true
                visible: !menuWindow.calcMode
                model: menuWindow.categoriesList

                delegate: Rectangle {
                    required property string modelData
                    readonly property bool isSelected: menuWindow.selectedCategory === modelData

                    implicitWidth: catLabel.implicitWidth + 16
                    implicitHeight: 26
                    radius: 0
                    color: isSelected
                        ? Theme.accent
                        : (catMouse.containsMouse ? Theme.surfaceContainerHigh : Theme.surfaceContainer)
                    border.color: isSelected ? Theme.accent : Theme.outline
                    border.width: 1

                    Text {
                        id: catLabel
                        anchors.centerIn: parent
                        text: modelData
                        color: isSelected ? Theme.accentFg : Theme.fgMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        font.bold: isSelected
                    }

                    MouseArea {
                        id: catMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            menuWindow.selectedCategory = modelData;
                            appList.currentIndex = 0;
                            searchInput.forceActiveFocus();
                        }
                    }
                }
            }

            // Desktop entries list
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 0
                color: Theme.withOpacity(Theme.surfaceContainer, 0.9)
                border.color: Theme.outline
                border.width: 1
                clip: true

                ListView {
                    id: appList
                    anchors.fill: parent
                    anchors.margins: 6
                    spacing: 4
                    clip: true
                    currentIndex: 0
                    visible: !menuWindow.calcMode

                    model: ScriptModel {
                        id: filteredModel
                        values: menuWindow.calcMode ? [] : menuWindow.filterAndSortEntries(
                            DesktopEntries.applications.values,
                            searchInput.text,
                            menuWindow.selectedCategory
                        )
                    }

                    delegate: Rectangle {
                        id: entryCard
                        required property var modelData
                        required property int index

                        readonly property bool isHighlighted: index === appList.currentIndex
                        readonly property string resolvedIcon: modelData && modelData.icon
                            ? Quickshell.iconPath(modelData.icon, true)
                            : ""

                        width: appList.width
                        height: 54
                        radius: 0
                        color: isHighlighted
                            ? Theme.withOpacity(Theme.accentContainer, 0.9)
                            : (entryMouse.containsMouse
                                ? Theme.withOpacity(Theme.surfaceContainerHigh, 0.9)
                                : "transparent")
                        border.color: isHighlighted ? Theme.accent : "transparent"
                        border.width: isHighlighted ? 1 : 0

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 10

                            // App icon or fallback initial badge
                            Item {
                                width: 32
                                height: 32

                                IconImage {
                                    anchors.centerIn: parent
                                    visible: entryCard.resolvedIcon !== ""
                                    source: entryCard.resolvedIcon
                                    implicitSize: 30
                                    width: 30
                                    height: 30
                                    asynchronous: true
                                    mipmap: true
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: 0
                                    visible: entryCard.resolvedIcon === ""
                                    color: Theme.withOpacity(Theme.accent, 0.9)

                                    Text {
                                        anchors.centerIn: parent
                                        text: entryCard.modelData && entryCard.modelData.name
                                            ? entryCard.modelData.name.charAt(0).toUpperCase()
                                            : "?"
                                        color: Theme.accentFg
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 14
                                        font.bold: true
                                    }
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    Text {
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                        text: entryCard.modelData ? (entryCard.modelData.name || entryCard.modelData.id) : ""
                                        color: entryCard.isHighlighted ? Theme.accentContainerFg : Theme.fg
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 12
                                        font.bold: true
                                    }

                                    Rectangle {
                                        visible: entryCard.modelData && entryCard.modelData.runInTerminal
                                        implicitWidth: termLabel.implicitWidth + 10
                                        implicitHeight: 16
                                        radius: 0
                                        color: Theme.withOpacity(Theme.surfaceContainerHigh, 0.9)
                                        border.color: Theme.outline
                                        border.width: 1

                                        Text {
                                            id: termLabel
                                            anchors.centerIn: parent
                                            text: "TUI"
                                            color: Theme.fgMuted
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 9
                                        }
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    readonly property string sub: entryCard.modelData
                                        ? (entryCard.modelData.genericName || entryCard.modelData.comment || "")
                                        : ""
                                    visible: sub !== ""
                                    text: sub
                                    color: Theme.fgMuted
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 10
                                }
                            }
                        }

                        MouseArea {
                            id: entryMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: appList.currentIndex = entryCard.index
                            onClicked: menuWindow.launchSelected(entryCard.modelData)
                        }
                    }
                }

                Rectangle {
                    id: calcResultItem
                    visible: menuWindow.calcMode
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 6
                    height: 54
                    radius: 0
                    color: Theme.withOpacity(Theme.accentContainer, 0.9)
                    border.color: Theme.accent
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10

                        Rectangle {
                            width: 32
                            height: 32
                            radius: 0
                            color: Theme.withOpacity(Theme.accent, 0.9)

                            Text {
                                anchors.centerIn: parent
                                text: "="
                                color: Theme.accentFg
                                font.family: Theme.fontFamily
                                font.pixelSize: 16
                                font.bold: true
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: menuWindow.calcDisplay
                                color: menuWindow.calcValid ? Theme.accentContainerFg : Theme.fgMuted
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.bold: true
                            }

                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: menuWindow.calcValid ? "Enter: copiar resultado" : "Expressão"
                                color: Theme.fgMuted
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: menuWindow.calcValid ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            if (menuWindow.calcValid) {
                                CalculatorService.copy(menuWindow.calcResult);
                                menuWindow.closeMenu();
                            }
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: !menuWindow.calcMode && appList.count === 0
                    text: "No matching applications"
                    color: Theme.fgMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }
            }

            // Footer
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    text: menuWindow.calcMode
                        ? (menuWindow.calcValid ? "resultado" : "calculadora")
                        : (appList.count + (appList.count === 1 ? " entry" : " entries"))
                    color: Theme.fgMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                }

                Item {
                    Layout.fillWidth: true
                }

                Text {
                    text: menuWindow.calcMode ? "Enter: copiar • Esc: fechar" : "Enter: launch • Esc: close"
                    color: Theme.fgMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                }
            }
        }
    }
}
