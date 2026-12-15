import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import "../Services"

PanelWindow {
    id: hubWindow

    screen: NotificationService.hubScreen
    visible: NotificationService.hubOpen

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"

    WlrLayershell.namespace: "quickshell-center-hub"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore

    property int viewYear: Time.now.getFullYear()
    property int viewMonth: Time.now.getMonth()

    function closeHub() {
        NotificationService.setHubOpen(false);
    }

    function prevMonth() {
        if (viewMonth === 0) {
            viewMonth = 11;
            viewYear -= 1;
        } else {
            viewMonth -= 1;
        }
    }

    function nextMonth() {
        if (viewMonth === 11) {
            viewMonth = 0;
            viewYear += 1;
        } else {
            viewMonth += 1;
        }
    }

    function goToToday() {
        const now = Time.now;
        viewYear = now.getFullYear();
        viewMonth = now.getMonth();
    }

    function monthTitle(year, month) {
        const name = Qt.locale().monthName(month, Locale.LongFormat);
        const cap = name ? name.charAt(0).toUpperCase() + name.slice(1) : "";
        return cap + " " + year;
    }

    function weekdayLabel(dayIndex) {
        // Qt Locale.ShortFormat: 0 = Sunday .. 6 = Saturday
        const raw = Qt.locale().dayName(dayIndex, Locale.ShortFormat).replace(".", "");
        return raw ? raw.charAt(0).toUpperCase() + raw.slice(1) : "";
    }

    function buildCalendarCells(year, month, nowDate) {
        const firstDay = new Date(year, month, 1).getDay(); // 0 (Sun) .. 6 (Sat)
        const daysInMonth = new Date(year, month + 1, 0).getDate();
        const daysInPrevMonth = new Date(year, month, 0).getDate();

        const todayY = nowDate.getFullYear();
        const todayM = nowDate.getMonth();
        const todayD = nowDate.getDate();

        const cells = [];

        // Leading days from previous month
        for (let i = firstDay - 1; i >= 0; i--) {
            cells.push({
                day: daysInPrevMonth - i,
                inMonth: false,
                isToday: false
            });
        }

        // Current month days
        for (let d = 1; d <= daysInMonth; d++) {
            cells.push({
                day: d,
                inMonth: true,
                isToday: (year === todayY && month === todayM && d === todayD)
            });
        }

        // Trailing days to fill 6x7 = 42 cells
        let nextDay = 1;
        while (cells.length < 42) {
            cells.push({
                day: nextDay++,
                inMonth: false,
                isToday: false
            });
        }

        return cells;
    }

    onVisibleChanged: {
        if (visible) {
            goToToday();
            container.forceActiveFocus();
        }
    }

    // Fullscreen click-outside dismiss backdrop
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: hubWindow.closeHub()
    }

    Rectangle {
        id: container
        anchors.top: parent.top
        anchors.topMargin: Theme.barHeight
        width: Math.min(760, parent.width - 24)
        height: Math.min(460, parent.height - Theme.barHeight - 24)
        x: {
            const anchorX = NotificationService.hubAnchorX;
            const targetX = anchorX >= 0 ? anchorX - width / 2 : (parent.width - width) / 2;
            return Math.max(12, Math.min(targetX, parent.width - width - 12));
        }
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

        Keys.onEscapePressed: hubWindow.closeHub()

        // Swallow clicks inside the card so they don't hit the dismiss backdrop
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
                spacing: 6

                Repeater {
                    model: [
                        { tab: "main", label: "Main" },
                        { tab: "wallpapers", label: "Wallpapers" },
                        { tab: "weather", label: "Weather" }
                    ]

                    delegate: Rectangle {
                        required property var modelData
                        implicitWidth: tabLabel.implicitWidth + 20
                        implicitHeight: 28
                        radius: 0
                        color: modelData.tab === NotificationService.hubTab
                            ? Theme.accentContainer
                            : (tabMouse.containsMouse ? Theme.surfaceContainerHigh : Theme.surfaceContainer)
                        border.color: modelData.tab === NotificationService.hubTab ? Theme.accent : Theme.outline
                        border.width: 1

                        Text {
                            id: tabLabel
                            anchors.centerIn: parent
                            text: modelData.label
                            color: modelData.tab === NotificationService.hubTab
                                ? Theme.accentContainerFg
                                : Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.bold: modelData.tab === NotificationService.hubTab
                        }

                        MouseArea {
                            id: tabMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: NotificationService.openHubTab(modelData.tab)
                        }
                    }
                }

                Item {
                    Layout.fillWidth: true
                }
            }

            StackLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: NotificationService.hubTab === "wallpapers"
                    ? 1
                    : (NotificationService.hubTab === "weather" ? 2 : 0)

                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 14

                    // Left column: Big Clock + Weather + Calendar
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.preferredWidth: (container.width - 42) / 2
                        Layout.fillHeight: true
                        spacing: 10

                        // Big Clock & Weather card
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: clockCol.implicitHeight + 22
                            radius: 0
                            color: Theme.withOpacity(Theme.surfaceContainer, 0.9)
                            border.color: Theme.outline
                            border.width: 1

                            ColumnLayout {
                                id: clockCol
                                anchors.fill: parent
                                anchors.margins: 14
                                spacing: 4

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Text {
                                        text: Time.time
                                        color: Theme.fg
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 32
                                        font.bold: true
                                    }

                                    // Compact weather badge (click to refresh)
                                    Rectangle {
                                        implicitWidth: wRow.implicitWidth + 14
                                        implicitHeight: 28
                                        radius: 0
                                        color: wMouse.containsMouse ? Theme.surfaceContainerHigh : Theme.bg
                                        border.color: Theme.outline
                                        border.width: 1

                                        Row {
                                            id: wRow
                                            anchors.centerIn: parent
                                            spacing: 5

                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: WeatherService.icon
                                                color: WeatherService.loading ? Theme.fgMuted : Theme.accent
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 13
                                            }

                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: WeatherService.temperature
                                                color: Theme.fg
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 12
                                                font.bold: true
                                            }
                                        }

                                        MouseArea {
                                            id: wMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: WeatherService.refresh()
                                        }
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    text: WeatherService.condition
                                        ? (Time.fullDate + " • " + WeatherService.condition)
                                        : Time.fullDate
                                    color: Theme.fgMuted
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                }
                            }
                        }

                        // Calendar card
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 0
                            color: Theme.withOpacity(Theme.surfaceContainer, 0.9)
                            border.color: Theme.outline
                            border.width: 1

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 12
                                spacing: 8

                                // Month header & navigation
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    Text {
                                        Layout.fillWidth: true
                                        text: hubWindow.monthTitle(hubWindow.viewYear, hubWindow.viewMonth)
                                        color: Theme.fg
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 13
                                        font.bold: true
                                    }

                                    Rectangle {
                                        visible: hubWindow.viewYear !== Time.now.getFullYear()
                                            || hubWindow.viewMonth !== Time.now.getMonth()
                                        implicitWidth: todayText.implicitWidth + 12
                                        implicitHeight: 24
                                        radius: 0
                                        color: todayMouse.containsMouse ? Theme.surfaceContainerHigh : Theme.bg
                                        border.color: Theme.outline
                                        border.width: 1

                                        Text {
                                            id: todayText
                                            anchors.centerIn: parent
                                            text: "Today"
                                            color: Theme.accent
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 10
                                            font.bold: true
                                        }

                                        MouseArea {
                                            id: todayMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: hubWindow.goToToday()
                                        }
                                    }

                                    Rectangle {
                                        implicitWidth: 24
                                        implicitHeight: 24
                                        radius: 0
                                        color: prevMouse.containsMouse ? Theme.surfaceContainerHigh : Theme.bg
                                        border.color: Theme.outline
                                        border.width: 1

                                        Text {
                                            anchors.centerIn: parent
                                            text: "‹"
                                            color: Theme.fg
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 14
                                        }

                                        MouseArea {
                                            id: prevMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: hubWindow.prevMonth()
                                        }
                                    }

                                    Rectangle {
                                        implicitWidth: 24
                                        implicitHeight: 24
                                        radius: 0
                                        color: nextMouse.containsMouse ? Theme.surfaceContainerHigh : Theme.bg
                                        border.color: Theme.outline
                                        border.width: 1

                                        Text {
                                            anchors.centerIn: parent
                                            text: "›"
                                            color: Theme.fg
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 14
                                        }

                                        MouseArea {
                                            id: nextMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: hubWindow.nextMonth()
                                        }
                                    }
                                }

                                // Weekday headers
                                GridLayout {
                                    Layout.fillWidth: true
                                    columns: 7
                                    columnSpacing: 4

                                    Repeater {
                                        model: 7

                                        Text {
                                            required property int index
                                            Layout.fillWidth: true
                                            horizontalAlignment: Text.AlignHCenter
                                            text: hubWindow.weekdayLabel(index)
                                            color: Theme.fgMuted
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 10
                                            font.bold: true
                                        }
                                    }
                                }

                                // Days grid
                                GridLayout {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    columns: 7
                                    rows: 6
                                    columnSpacing: 4
                                    rowSpacing: 4

                                    Repeater {
                                        model: hubWindow.buildCalendarCells(
                                            hubWindow.viewYear,
                                            hubWindow.viewMonth,
                                            Time.now
                                        )

                                        Rectangle {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            Layout.fillHeight: true
                                            radius: 0
                                            color: modelData.isToday ? Theme.accent : "transparent"

                                            Text {
                                                anchors.centerIn: parent
                                                text: modelData.day
                                                color: modelData.isToday
                                                    ? Theme.accentFg
                                                    : (modelData.inMonth ? Theme.fg : Theme.fgMuted)
                                                opacity: modelData.inMonth || modelData.isToday ? 1.0 : 0.4
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 12
                                                font.bold: modelData.isToday
                                            }
                                        }

                                    }
                                }
                            }
                        }
                    }
                    // Right column: Notification Hub
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredWidth: (container.width - 42) / 2
                        Layout.fillHeight: true
                        radius: 0
                        color: Theme.withOpacity(Theme.surfaceContainer, 0.9)
                        border.color: Theme.outline
                        border.width: 1

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 10

                            // Header row: Title, count, and Do Not Disturb toggle
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                Text {
                                    text: NotificationService.showingHistory
                                        ? "Last 7 days"
                                        : "Notifications"
                                    color: Theme.fg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 14
                                    font.bold: true
                                }

                                Rectangle {
                                    visible: NotificationService.showingHistory
                                        ? NotificationService.historyNotifications.length > 0
                                        : NotificationService.count > 0
                                    implicitWidth: countText.implicitWidth + 12
                                    implicitHeight: 20
                                    radius: 0
                                    color: Theme.accentContainer

                                    Text {
                                        id: countText
                                        anchors.centerIn: parent
                                        text: NotificationService.showingHistory
                                            ? NotificationService.historyNotifications.length
                                            : NotificationService.count
                                        color: Theme.accentContainerFg
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 10
                                        font.bold: true
                                    }
                                }

                                Item {
                                    Layout.fillWidth: true
                                }

                                // Do Not Disturb toggle
                                Rectangle {
                                    implicitWidth: dndRow.implicitWidth + 16
                                    implicitHeight: 26
                                    radius: 0
                                    color: NotificationService.doNotDisturb
                                        ? Theme.accent
                                        : (dndMouse.containsMouse ? Theme.surfaceContainerHigh : Theme.bg)
                                    border.color: NotificationService.doNotDisturb ? Theme.accent : Theme.outline
                                    border.width: 1

                                    Row {
                                        id: dndRow
                                        anchors.centerIn: parent
                                        spacing: 5

                                        Rectangle {
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: 7
                                            height: 7
                                            radius: 4
                                            color: NotificationService.doNotDisturb ? Theme.accentFg : Theme.fgMuted
                                        }

                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: NotificationService.doNotDisturb ? "DND: On" : "DND: Off"
                                            color: NotificationService.doNotDisturb ? Theme.accentFg : Theme.fg
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 11
                                            font.bold: NotificationService.doNotDisturb
                                        }
                                    }

                                    MouseArea {
                                        id: dndMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: NotificationService.toggleDnd()
                                    }
                                }

                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                Item {
                                    Layout.fillWidth: true
                                }

                                // Clear active notifications without deleting archived history
                                Rectangle {
                                    visible: NotificationService.count > 0
                                    implicitWidth: clearText.implicitWidth + 14
                                    implicitHeight: 26
                                    radius: 0
                                    color: clearAllMouse.containsMouse ? Theme.surfaceContainerHigh : Theme.bg
                                    border.color: Theme.outline
                                    border.width: 1

                                    Text {
                                        id: clearText
                                        anchors.centerIn: parent
                                        text: "Clear"
                                        color: Theme.fgMuted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 11
                                    }

                                    MouseArea {
                                        id: clearAllMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: NotificationService.clearAll()
                                    }
                                }

                                Rectangle {
                                    implicitWidth: historyText.implicitWidth + 14
                                    implicitHeight: 26
                                    radius: 0
                                    color: historyMouse.containsMouse ? Theme.surfaceContainerHigh : Theme.bg
                                    border.color: Theme.outline
                                    border.width: 1

                                    Text {
                                        id: historyText
                                        anchors.centerIn: parent
                                        text: NotificationService.showingHistory
                                            ? "Show inbox"
                                            : "Show history"
                                        color: Theme.fgMuted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 11
                                    }

                                    MouseArea {
                                        id: historyMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: NotificationService.toggleHistoryView()
                                    }
                                }
                            }

                            // Notifications list (newest first)
                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                ListView {
                                    id: notifList
                                    anchors.fill: parent
                                    spacing: 8
                                    clip: true
                                    visible: !NotificationService.showingHistory
                                    model: [...NotificationService.notifications.values].reverse()

                                    delegate: Rectangle {
                                        id: notifCard
                                        required property var modelData

                                        readonly property string iconSource: modelData && modelData.appIcon
                                            ? Quickshell.iconPath(modelData.appIcon, true)
                                            : ""

                                        width: notifList.width
                                        implicitHeight: notifCol.implicitHeight + 18
                                        radius: 0
                                        color: Theme.withOpacity(Theme.bg, 0.9)
                                        border.color: Theme.outline
                                        border.width: 1

                                        ColumnLayout {
                                            id: notifCol
                                            anchors.fill: parent
                                            anchors.margins: 10
                                            spacing: 4

                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 8

                                                IconImage {
                                                    visible: notifCard.iconSource !== ""
                                                    source: notifCard.iconSource
                                                    implicitSize: 16
                                                    width: 16
                                                    height: 16
                                                    asynchronous: true
                                                    mipmap: true
                                                }

                                                Text {
                                                    Layout.fillWidth: true
                                                    elide: Text.ElideRight
                                                    text: (notifCard.modelData && notifCard.modelData.appName)
                                                        ? notifCard.modelData.appName
                                                        : "Notification"
                                                    color: Theme.accent
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: 11
                                                    font.bold: true
                                                }

                                                Rectangle {
                                                    implicitWidth: 20
                                                    implicitHeight: 20
                                                    radius: 0
                                                    color: dismissMouse.containsMouse ? Theme.surfaceContainerHigh : "transparent"

                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: "×"
                                                        color: Theme.fgMuted
                                                        font.family: Theme.fontFamily
                                                        font.pixelSize: 13
                                                    }

                                                    MouseArea {
                                                        id: dismissMouse
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: NotificationService.dismiss(notifCard.modelData)
                                                    }
                                                }
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                visible: text !== ""
                                                elide: Text.ElideRight
                                                text: notifCard.modelData ? (notifCard.modelData.summary || "") : ""
                                                color: Theme.fg
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 12
                                                font.bold: true
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                visible: text !== ""
                                                wrapMode: Text.WordWrap
                                                maximumLineCount: 3
                                                elide: Text.ElideRight
                                                text: notifCard.modelData ? (notifCard.modelData.body || "") : ""
                                                color: Theme.fgMuted
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 11
                                            }

                                            RowLayout {
                                                visible: notifCard.modelData
                                                    && notifCard.modelData.actions
                                                    && notifCard.modelData.actions.length > 0
                                                spacing: 6

                                                Repeater {
                                                    model: notifCard.modelData ? notifCard.modelData.actions : []

                                                    delegate: Rectangle {
                                                        required property var modelData
                                                        implicitWidth: actText.implicitWidth + 14
                                                        implicitHeight: 22
                                                        radius: 0
                                                        color: actMouse.containsMouse ? Theme.accent : Theme.accentContainer

                                                        Text {
                                                            id: actText
                                                            anchors.centerIn: parent
                                                            text: modelData.text
                                                            color: actMouse.containsMouse ? Theme.accentFg : Theme.accentContainerFg
                                                            font.family: Theme.fontFamily
                                                            font.pixelSize: 10
                                                            font.bold: true
                                                        }

                                                        MouseArea {
                                                            id: actMouse
                                                            anchors.fill: parent
                                                            hoverEnabled: true
                                                            cursorShape: Qt.PointingHandCursor
                                                            onClicked: modelData.invoke()
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                ListView {
                                    id: historyList
                                    anchors.fill: parent
                                    spacing: 8
                                    clip: true
                                    visible: NotificationService.showingHistory
                                    model: NotificationService.historyNotifications

                                    delegate: Rectangle {
                                        id: historyCard
                                        required property var modelData

                                        readonly property string iconSource: modelData.appIcon
                                            ? Quickshell.iconPath(modelData.appIcon, true)
                                            : ""

                                        width: historyList.width
                                        implicitHeight: historyCol.implicitHeight + 18
                                        radius: 0
                                        color: Theme.withOpacity(Theme.bg, 0.9)
                                        border.color: Theme.outline
                                        border.width: 1

                                        ColumnLayout {
                                            id: historyCol
                                            anchors.fill: parent
                                            anchors.margins: 10
                                            spacing: 4

                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 8

                                                IconImage {
                                                    visible: historyCard.iconSource !== ""
                                                    source: historyCard.iconSource
                                                    implicitSize: 16
                                                    width: 16
                                                    height: 16
                                                    asynchronous: true
                                                    mipmap: true
                                                }

                                                Text {
                                                    Layout.fillWidth: true
                                                    elide: Text.ElideRight
                                                    text: historyCard.modelData.appName || "Notification"
                                                    color: Theme.accent
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: 11
                                                    font.bold: true
                                                }

                                                Text {
                                                    text: Qt.locale().toString(
                                                        new Date(historyCard.modelData.timestamp),
                                                        "ddd, d MMM, hh:mm"
                                                    )
                                                    color: Theme.fgMuted
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: 10
                                                }
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                visible: text !== ""
                                                elide: Text.ElideRight
                                                text: historyCard.modelData.summary || ""
                                                color: Theme.fg
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 12
                                                font.bold: true
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                visible: text !== ""
                                                wrapMode: Text.WordWrap
                                                maximumLineCount: 3
                                                elide: Text.ElideRight
                                                text: historyCard.modelData.body || ""
                                                color: Theme.fgMuted
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 11
                                            }
                                        }
                                    }
                                }

                                // Empty state
                                Column {
                                    anchors.centerIn: parent
                                    spacing: 6
                                    visible: NotificationService.showingHistory
                                        ? NotificationService.historyNotifications.length === 0
                                        : NotificationService.count === 0

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: NotificationService.showingHistory
                                            && NotificationService.historyError !== ""
                                            ? "History unavailable"
                                            : (NotificationService.showingHistory
                                                ? "No notification history"
                                                : "No notifications")
                                        color: Theme.fg
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 13
                                        font.bold: true
                                    }

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: NotificationService.showingHistory
                                            && NotificationService.historyError !== ""
                                            ? NotificationService.historyError
                                            : (NotificationService.showingHistory
                                                ? "Notifications from the past 7 days appear here"
                                                : (NotificationService.doNotDisturb
                                                    ? "Do Not Disturb is active"
                                                    : "Recent notifications will appear here"))
                                        color: Theme.fgMuted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 11
                                    }
                                }
                            }
                        }
                    }
                }

                WallpapersTab {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }

                WeatherTab {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }
            }
        }
    }
}
