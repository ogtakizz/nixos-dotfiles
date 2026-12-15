import QtQuick
import QtQuick.Layouts
import "../Services"

Item {
    id: weatherTab

    property int hourlyStartIndex: 0
    readonly property int hourlyVisibleCount: 8

    function hourlyRange() {
        const forecast = WeatherService.hourlyForecast;
        if (forecast.length === 0)
            return "Next 8 hours";
        const first = forecast[Math.min(hourlyStartIndex, forecast.length - 1)];
        const last = forecast[Math.min(hourlyStartIndex + hourlyVisibleCount - 1, forecast.length - 1)];
        return "Next 8 · " + first.label + " — " + last.label;
    }

    function stepHourly(direction) {
        const maxStart = Math.max(0, WeatherService.hourlyForecast.length - hourlyVisibleCount);
        hourlyStartIndex = Math.max(0, Math.min(maxStart, hourlyStartIndex + direction));
        const targetIndex = hourlyStartIndex;
        Qt.callLater(function() {
            hourlyList.positionViewAtIndex(targetIndex, ListView.Beginning);
        });
    }

    Connections {
        target: WeatherService

        function onHourlyForecastChanged() {
            weatherTab.hourlyStartIndex = 0;
            Qt.callLater(function() {
                hourlyList.positionViewAtIndex(0, ListView.Beginning);
            });
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 112
            spacing: 8

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 0
                color: Theme.withOpacity(Theme.surfaceContainer, 0.9)
                border.color: Theme.outline
                border.width: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 10

                    Text {
                        text: WeatherService.icon
                        color: Theme.accent
                        font.family: Theme.fontFamily
                        font.pixelSize: 36
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            Layout.fillWidth: true
                            text: WeatherService.locationName || "Current weather"
                            elide: Text.ElideRight
                            color: Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.bold: true
                        }

                        Text {
                            text: WeatherService.temperature
                            color: Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: 25
                            font.bold: true
                        }

                        Text {
                            text: WeatherService.condition
                            color: Theme.fgMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                        }
                    }

                    ColumnLayout {
                        spacing: 7

                        RowLayout {
                            spacing: 5
                            Text {
                                text: "↑"
                                color: Theme.accent
                                font.family: Theme.fontFamily
                                font.pixelSize: 13
                            }
                            Text {
                                text: WeatherService.sunrise
                                color: Theme.fg
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                            }
                        }

                        RowLayout {
                            spacing: 5
                            Text {
                                text: "↓"
                                color: Theme.accent
                                font.family: Theme.fontFamily
                                font.pixelSize: 13
                            }
                            Text {
                                text: WeatherService.sunset
                                color: Theme.fg
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                            }
                        }

                        Text {
                            text: "Feels like " + WeatherService.feelsLike
                            color: Theme.fgMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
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

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 5

                    RowLayout {
                        Layout.fillWidth: true

                        Text {
                            text: "Conditions"
                            color: Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.bold: true
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        Text {
                            visible: WeatherService.loading || WeatherService.lastError !== ""
                            Layout.maximumWidth: 130
                            text: WeatherService.loading ? "Updating…" : WeatherService.lastError
                            color: WeatherService.lastError !== "" ? Theme.error : Theme.fgMuted
                            elide: Text.ElideLeft
                            font.family: Theme.fontFamily
                            font.pixelSize: 9
                        }
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        columns: 3
                        columnSpacing: 8
                        rowSpacing: 3

                        Repeater {
                            model: [
                                { label: "Humidity", value: WeatherService.humidity },
                                { label: "Wind", value: WeatherService.windSpeed },
                                { label: "Precipitation", value: WeatherService.precipitation },
                                { label: "Sunrise", value: WeatherService.sunrise },
                                { label: "Sunset", value: WeatherService.sunset }
                            ]

                            delegate: ColumnLayout {
                                required property var modelData
                                Layout.fillWidth: true
                                spacing: 1

                                Text {
                                    text: modelData.label
                                    color: Theme.fgMuted
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 9
                                }

                                Text {
                                    text: modelData.value
                                    color: Theme.fg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    font.bold: true
                                }
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 112
            radius: 0
            color: Theme.withOpacity(Theme.surfaceContainer, 0.9)
            border.color: Theme.outline
            border.width: 1

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        text: "Hourly forecast"
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.bold: true
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    Text {
                        text: weatherTab.hourlyRange()
                        color: Theme.fgMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 8

                    Rectangle {
                        Layout.preferredWidth: 28
                        Layout.preferredHeight: 28
                        Layout.alignment: Qt.AlignVCenter
                        enabled: weatherTab.hourlyStartIndex > 0
                        radius: 0
                        color: !enabled
                            ? "transparent"
                            : (previousMouse.containsMouse ? Theme.surfaceContainerHigh : Theme.bg)
                        border.color: enabled ? Theme.outline : "transparent"
                        border.width: 1

                        Text {
                            anchors.centerIn: parent
                            text: "‹"
                            color: Theme.fg
                            opacity: parent.enabled ? 1 : 0.35
                            font.family: Theme.fontFamily
                            font.pixelSize: 16
                        }

                        MouseArea {
                            id: previousMouse
                            anchors.fill: parent
                            enabled: parent.enabled
                            hoverEnabled: true
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: weatherTab.stepHourly(-1)
                        }
                    }

                    ListView {
                        id: hourlyList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.minimumHeight: 78
                        orientation: ListView.Horizontal
                        interactive: false
                        clip: true
                        model: WeatherService.hourlyForecast

                        Behavior on contentX {
                            NumberAnimation {
                                duration: 180
                                easing.type: Easing.OutCubic
                            }
                        }

                        delegate: Item {
                            required property var modelData
                            width: hourlyList.width / weatherTab.hourlyVisibleCount
                            height: hourlyList.height

                            Column {
                                anchors.centerIn: parent
                                spacing: 3

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: modelData.label
                                    color: Theme.fgMuted
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 10
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: modelData.icon || "·"
                                    color: modelData.isCurrent ? Theme.accent : Theme.fgMuted
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 18
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: modelData.temperature
                                    color: Theme.fg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    font.bold: true
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 28
                        Layout.preferredHeight: 28
                        Layout.alignment: Qt.AlignVCenter
                        enabled: weatherTab.hourlyStartIndex + weatherTab.hourlyVisibleCount
                            < WeatherService.hourlyForecast.length
                        radius: 0
                        color: !enabled
                            ? "transparent"
                            : (nextMouse.containsMouse ? Theme.surfaceContainerHigh : Theme.bg)
                        border.color: enabled ? Theme.outline : "transparent"
                        border.width: 1

                        Text {
                            anchors.centerIn: parent
                            text: "›"
                            color: Theme.fg
                            opacity: parent.enabled ? 1 : 0.35
                            font.family: Theme.fontFamily
                            font.pixelSize: 16
                        }

                        MouseArea {
                            id: nextMouse
                            anchors.fill: parent
                            enabled: parent.enabled
                            hoverEnabled: true
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: weatherTab.stepHourly(1)
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 96
            radius: 0
            color: Theme.withOpacity(Theme.surfaceContainer, 0.9)
            border.color: Theme.outline
            border.width: 1

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 5

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        text: "7-day forecast"
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.bold: true
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    Text {
                        text: "Low / High"
                        color: Theme.fgMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 9
                    }
                }

                RowLayout {
                    id: weeklyRow
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 4

                    Repeater {
                        model: WeatherService.weeklyForecast

                        delegate: Rectangle {
                            required property var modelData
                            required property int index
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 0
                            color: Theme.withOpacity(
                                index === 0 ? Theme.accentContainer : Theme.bg,
                                0.9
                            )
                            border.color: index === 0 ? Theme.accent : Theme.outline
                            border.width: 1

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 4
                                spacing: 2

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: Qt.locale().toString(
                                        new Date(modelData.date + "T12:00:00"),
                                        "ddd"
                                    )
                                    color: index === 0 ? Theme.accentContainerFg : Theme.fgMuted
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 9
                                }

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: modelData.icon
                                    color: index === 0 ? Theme.accent : Theme.fgMuted
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 14
                                }

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: modelData.min + " / " + modelData.max
                                    color: index === 0 ? Theme.accentContainerFg : Theme.fg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 9
                                    font.bold: true
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
