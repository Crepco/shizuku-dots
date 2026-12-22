pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Weather for Hyderabad via Open-Meteo (no API key): now, the next 24 hours and
// the coming week. Refreshes every 15 min
// (every 30 s until the first answer, so logging in before Wi-Fi is up is fine).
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

    property int cloud: 0
    property real uv: 0
    property real sunrise: 6             // hours, 6.5 = 6:30
    property real sunset: 18
    property var hours: []               // [{ date, temp, code, day, rain }], the next 24
    property var days: []                // [{ date, code, hi, lo, rain, sunrise, sunset }], today first

    // the sun and the rain in one sentence
    readonly property string outlook: {
        if (!ready) return ""
        const wet = hours.findIndex(h => h.rain >= 50)
        if (code >= 51) {
            const dry = hours.findIndex(h => h.rain < 30)
            return dry > 0 ? "Should stop around " + hourName(hours[dry].date) : "Wet for the rest of the day"
        }
        if (wet > 0) return "Rain likely around " + hourName(hours[wet].date)
        const peak = hours.reduce((a, b) => b.temp > a.temp ? b : a, hours[0] ?? { temp: temp, date: new Date() })
        if (peak.temp - temp >= 2) return "Warming to " + Math.round(peak.temp) + "° by " + hourName(peak.date)
        const low = hours.reduce((a, b) => b.temp < a.temp ? b : a, peak)
        return "Down to " + Math.round(low.temp) + "° by " + hourName(low.date)
    }
    function hourName(d) { const h = d.getHours(); return (h % 12 || 12) + (h < 12 ? " am" : " pm") }
    function clockOf(h) { const m = Math.round(h * 60), x = Math.floor(m / 60); return (x % 12 || 12) + ":" + String(m % 60).padStart(2, "0") + (x < 12 ? " am" : " pm") }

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
        if (c >= 80 && c <= 82) return "󰖖"      // showers
        if (c <= 86) return "󰖘"
        return "󰖓"
    }

    function refresh() { if (!proc.running) proc.running = true }

    Process {
        id: proc
        running: true
        command: ["curl", "-sf", "--max-time", "10",
            "https://api.open-meteo.com/v1/forecast?latitude=" + root.lat + "&longitude=" + root.lon +
            "&current=temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,weather_code,is_day,cloud_cover" +
            "&hourly=temperature_2m,weather_code,is_day,precipitation_probability&forecast_hours=25" +
            "&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,sunrise,sunset,uv_index_max" +
            "&forecast_days=7&timezone=Asia%2FKolkata"]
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
                    root.cloud = c.cloud_cover
                    // times come as local "2026-12-22T06:41"
                    const at = t => new Date(t), frac = t => { const d = at(t); return d.getHours() + d.getMinutes() / 60 }
                    const h = j.hourly, d = j.daily
                    root.hours = h.time.map((t, i) => ({ date: at(t), temp: h.temperature_2m[i], code: h.weather_code[i],
                                                         day: h.is_day[i] === 1, rain: h.precipitation_probability[i] ?? 0 }))
                    root.days = d.time.map((t, i) => ({ date: at(t + "T12:00"), code: d.weather_code[i], hi: d.temperature_2m_max[i],
                                                        lo: d.temperature_2m_min[i], rain: d.precipitation_probability_max[i] ?? 0,
                                                        sunrise: frac(d.sunrise[i]), sunset: frac(d.sunset[i]) }))
                    root.sunrise = root.days[0].sunrise
                    root.sunset = root.days[0].sunset
                    root.uv = d.uv_index_max[0]
                    root.hi = d.temperature_2m_max[0]
                    root.lo = d.temperature_2m_min[0]
                    root.ready = true
                } catch (e) { if (text.trim()) console.warn("weather:", e) }   // offline: keep the last values
            }
        }
    }
    Timer { interval: root.ready ? 15 * 60 * 1000 : 30 * 1000; running: true; repeat: true; onTriggered: root.refresh() }
}
