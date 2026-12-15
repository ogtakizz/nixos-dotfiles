pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property string location: ""
    property string locationName: ""

    property string temperature: "--°C"
    property string feelsLike: "--°C"
    property string condition: ""
    property string icon: "󰖐"
    property string humidity: "--%"
    property string windSpeed: "-- km/h"
    property string precipitation: "-- mm"
    property string sunrise: "--:--"
    property string sunset: "--:--"

    property var hourlyForecast: []
    property var weeklyForecast: []

    property bool loading: false
    property bool hasData: false
    property string lastError: ""
    property string _locationRequestType: ""
    property string _resolvedLocationName: ""

    function _glyphForCode(codeStr) {
        const code = parseInt(codeStr, 10);
        if (isNaN(code))
            return "󰖐";
        if (code === 0)
            return "󰖙"; // Clear/Sunny
        if (code === 1 || code === 2)
            return "󰖕"; // Partly cloudy
        if (code === 3)
            return "󰖐"; // Cloudy / Overcast
        if (code === 45 || code === 48)
            return "󰖑"; // Fog / Mist
        if (code >= 95)
            return "󰖓"; // Thunder
        if (code === 71 || code === 73 || code === 75 || code === 77 || code === 85 || code === 86)
            return "󰖘"; // Snow
        return "󰖗"; // Rain / Drizzle / Showers
    }

    function _conditionForCode(code) {
        if (code === null || code === undefined || code === "" || !Number.isFinite(Number(code)))
            return "Unknown";
        switch (Number(code)) {
        case 0:
            return "Clear";
        case 1:
            return "Mainly clear";
        case 2:
            return "Partly cloudy";
        case 3:
            return "Overcast";
        case 45:
        case 48:
            return "Fog";
        case 51:
        case 53:
        case 55:
            return "Drizzle";
        case 56:
        case 57:
            return "Freezing drizzle";
        case 61:
        case 63:
        case 65:
            return "Rain";
        case 66:
        case 67:
            return "Freezing rain";
        case 71:
        case 73:
        case 75:
        case 77:
            return "Snow";
        case 80:
        case 81:
        case 82:
            return "Rain showers";
        case 85:
        case 86:
            return "Snow showers";
        case 95:
        case 96:
        case 99:
            return "Thunderstorm";
        default:
            return "Unknown";
        }
    }

    function _formatNumber(value, decimals) {
        if (value === null || value === undefined || value === "")
            return "--";
        const number = Number(value);
        if (!Number.isFinite(number))
            return "--";
        return decimals > 0 ? number.toFixed(decimals) : String(Math.round(number));
    }

    function _buildHourlyForecast(hourly, currentTime) {
        const currentHour = currentTime.slice(0, 13) + ":00";
        let firstIndex = 0;
        while (firstIndex < hourly.time.length && hourly.time[firstIndex] < currentHour)
            firstIndex++;
        if (firstIndex >= hourly.time.length)
            throw new Error("Weather provider returned no current or future hourly data");

        const entries = [];
        for (let index = firstIndex; index < hourly.time.length; index++) {
            const time = hourly.time[index];
            const temperature = hourly.temperature_2m[index];
            const weatherCode = hourly.weather_code[index];
            const chanceOfRain = hourly.precipitation_probability[index];
            entries.push({
                time: time,
                label: time.slice(11, 16),
                temperature: temperature === null || temperature === undefined
                    ? "--°"
                    : root._formatNumber(temperature, 0) + "°",
                icon: weatherCode === null || weatherCode === undefined ? "" : root._glyphForCode(weatherCode),
                condition: weatherCode === null || weatherCode === undefined ? "" : root._conditionForCode(weatherCode),
                precipitationProbability: chanceOfRain === null || chanceOfRain === undefined
                    ? ""
                    : root._formatNumber(chanceOfRain, 0) + "%",
                isCurrent: index === firstIndex
            });
        }
        return entries;
    }

    function _buildWeeklyForecast(daily, currentDate) {
        const entries = [];
        for (let i = 0; i < daily.time.length && entries.length < 7; i++) {
            if (daily.time[i] < currentDate)
                continue;
            entries.push({
                date: daily.time[i],
                min: root._formatNumber(daily.temperature_2m_min[i], 0) + "°",
                max: root._formatNumber(daily.temperature_2m_max[i], 0) + "°",
                icon: root._glyphForCode(daily.weather_code[i]),
                condition: root._conditionForCode(daily.weather_code[i])
            });
        }
        if (entries.length !== 7)
            throw new Error("Weather provider did not return seven forecast days");
        return entries;
    }

    function _fail(message) {
        loading = false;
        lastError = message;
        if (!hasData && !retryTimer.running)
            retryTimer.start();
    }

    function _requestForecast(latitude, longitude, name) {
        const params = [
            "latitude=" + encodeURIComponent(latitude),
            "longitude=" + encodeURIComponent(longitude),
            "current=temperature_2m,apparent_temperature,relative_humidity_2m,precipitation,weather_code,wind_speed_10m",
            "hourly=temperature_2m,relative_humidity_2m,apparent_temperature,precipitation,precipitation_probability,weather_code,wind_speed_10m",
            "daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,precipitation_sum",
            "timezone=auto",
            "forecast_days=7",
            "past_days=1",
            "temperature_unit=celsius",
            "wind_speed_unit=kmh",
            "precipitation_unit=mm"
        ].join("&");
        forecastProcess.command = [
            "curl", "-fsSL", "--max-time", "10",
            "https://api.open-meteo.com/v1/forecast?" + params
        ];
        _resolvedLocationName = name;
        forecastProcess.running = true;
    }

    function _applyForecast(data) {
        if (!data || !data.current || !data.hourly || !data.daily)
            throw new Error("Weather response is missing forecast sections");
        if (!Array.isArray(data.hourly.time)
                || !Array.isArray(data.hourly.temperature_2m)
                || !Array.isArray(data.hourly.weather_code)
                || !Array.isArray(data.hourly.precipitation_probability)
                || !Array.isArray(data.daily.time)
                || !Array.isArray(data.daily.temperature_2m_min)
                || !Array.isArray(data.daily.temperature_2m_max)
                || !Array.isArray(data.daily.weather_code)
                || !Array.isArray(data.daily.sunrise)
                || !Array.isArray(data.daily.sunset))
            throw new Error("Weather response has incomplete forecast arrays");

        const current = data.current;
        const currentDate = String(current.time || "").slice(0, 10);
        if (!currentDate || currentDate.length !== 10)
            throw new Error("Weather response has no local current time");

        const todayIndex = data.daily.time.indexOf(currentDate);
        if (todayIndex < 0)
            throw new Error("Weather response has no data for today");

        temperature = _formatNumber(current.temperature_2m, 0) + "°C";
        feelsLike = _formatNumber(current.apparent_temperature, 0) + "°C";
        humidity = _formatNumber(current.relative_humidity_2m, 0) + "%";
        windSpeed = _formatNumber(current.wind_speed_10m, 0) + " km/h";
        precipitation = _formatNumber(current.precipitation, 1) + " mm";
        condition = _conditionForCode(current.weather_code);
        icon = _glyphForCode(current.weather_code);
        sunrise = String(data.daily.sunrise[todayIndex] || "").slice(11, 16) || "--:--";
        sunset = String(data.daily.sunset[todayIndex] || "").slice(11, 16) || "--:--";
        hourlyForecast = _buildHourlyForecast(data.hourly, current.time);
        weeklyForecast = _buildWeeklyForecast(data.daily, currentDate);
        locationName = _resolvedLocationName;
        hasData = true;
        loading = false;
        lastError = "";
        retryTimer.stop();
    }

    function refresh() {
        if (loading)
            return;

        loading = true;
        lastError = "";
        _locationRequestType = location.trim() ? "configured" : "automatic";

        const url = _locationRequestType === "configured"
            ? "https://geocoding-api.open-meteo.com/v1/search?name="
                + encodeURIComponent(location.trim())
                + "&count=1&language=en&format=json"
            : "https://wttr.in/?format=j1";
        locationProcess.command = ["curl", "-fsSL", "--max-time", "10", url];
        locationProcess.running = true;
    }

    Component.onCompleted: refresh()

    Process {
        id: locationProcess
        running: false

        stdout: StdioCollector {
            id: locationStdout
        }

        stderr: StdioCollector {
            id: locationStderr
        }

        onExited: (exitCode) => {
            if (exitCode !== 0) {
                root._fail(locationStderr.text.trim() || ("Location lookup exited with code " + exitCode));
                return;
            }

            try {
                const data = JSON.parse(locationStdout.text);
                let latitude = "";
                let longitude = "";
                let name = root.location.trim();

                if (root._locationRequestType === "configured") {
                    const result = data && data.results && data.results[0];
                    if (!result)
                        throw new Error("No matching location found");
                    latitude = result.latitude;
                    longitude = result.longitude;
                    name = result.name || name;
                } else {
                    const area = data && data.nearest_area && data.nearest_area[0];
                    if (!area)
                        throw new Error("Automatic location lookup returned no area");
                    latitude = area.latitude;
                    longitude = area.longitude;
                    name = area.areaName && area.areaName[0]
                        ? area.areaName[0].value
                        : "Current location";
                }

                if (!Number.isFinite(Number(latitude)) || !Number.isFinite(Number(longitude)))
                    throw new Error("Location lookup returned invalid coordinates");
                root._requestForecast(latitude, longitude, name);
            } catch (error) {
                root._fail("Failed to resolve weather location: " + error);
            }
        }
    }

    Process {
        id: forecastProcess
        running: false

        stdout: StdioCollector {
            id: forecastStdout
        }

        stderr: StdioCollector {
            id: forecastStderr
        }

        onExited: (exitCode) => {
            if (exitCode !== 0) {
                root._fail(forecastStderr.text.trim() || ("Weather request exited with code " + exitCode));
                return;
            }

            try {
                root._applyForecast(JSON.parse(forecastStdout.text));
            } catch (error) {
                root._fail("Failed to parse weather forecast: " + error);
            }
        }
    }

    // Periodic 15-minute refresh
    Timer {
        interval: 15 * 60 * 1000
        repeat: true
        running: true
        onTriggered: root.refresh()
    }

    // Retry quickly if startup fetch failed before network was ready
    Timer {
        id: retryTimer
        interval: 30 * 1000
        repeat: false
        running: false
        onTriggered: root.refresh()
    }
}
