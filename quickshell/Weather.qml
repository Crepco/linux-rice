pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Current weather for Hyderabad via Open-Meteo (no API key). Refreshes every 15 min.
Singleton {
    id: root

    readonly property string city: "Hyderabad"
    readonly property real lat: 17.385
    readonly property real lon: 78.4867

    property bool ready: false
    property real temp: 0
    property real feels: 0
    property int humidity: 0
    property real wind: 0
    property int code: 0
    property bool isDay: true
    property real hi: 0
    property real lo: 0

    readonly property string label: describe(code)
    readonly property string icon: glyph(code, isDay)

    function describe(c) {
        if (c === 0) return "Clear"
        if (c <= 2)  return "Partly cloudy"
        if (c === 3) return "Overcast"
        if (c <= 48) return "Fog"
        if (c <= 57) return "Drizzle"
        if (c <= 67) return "Rain"
        if (c <= 77) return "Snow"
        if (c <= 82) return "Showers"
        if (c <= 86) return "Snow showers"
        return "Thunderstorm"
    }
    function glyph(c, day) {
        if (c === 0) return day ? "󰖙" : "󰖔"
        if (c <= 2)  return day ? "󰖕" : "󰼱"
        if (c === 3) return "󰖐"
        if (c <= 48) return "󰖑"
        if (c <= 67) return "󰖗"
        if (c <= 86) return "󰖘"
        return "󰖓"
    }

    function refresh() { if (!proc.running) proc.running = true }

    Process {
        id: proc
        running: true
        command: ["curl", "-sf", "--max-time", "10",
            "https://api.open-meteo.com/v1/forecast?latitude=" + root.lat + "&longitude=" + root.lon +
            "&current=temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,weather_code,is_day" +
            "&daily=temperature_2m_max,temperature_2m_min&forecast_days=1&timezone=Asia%2FKolkata"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const j = JSON.parse(text)
                    const c = j.current
                    root.temp = c.temperature_2m
                    root.feels = c.apparent_temperature
                    root.humidity = c.relative_humidity_2m
                    root.wind = c.wind_speed_10m
                    root.code = c.weather_code
                    root.isDay = c.is_day === 1
                    root.hi = j.daily.temperature_2m_max[0]
                    root.lo = j.daily.temperature_2m_min[0]
                    root.ready = true
                } catch (e) { /* offline — keep last values */ }
            }
        }
    }
    Timer { interval: 15 * 60 * 1000; running: true; repeat: true; onTriggered: root.refresh() }
}
