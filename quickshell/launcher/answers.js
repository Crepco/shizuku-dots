.pragma library
// Small answers the launcher can give without asking anyone.

const UNITS = {
    length: { mm: 0.001, cm: 0.01, m: 1, km: 1000, in: 0.0254, inch: 0.0254, inches: 0.0254, ft: 0.3048, feet: 0.3048, foot: 0.3048, yd: 0.9144, yards: 0.9144, mi: 1609.344, mile: 1609.344, miles: 1609.344, metres: 1, meters: 1, kilometres: 1000, kilometers: 1000 },
    mass: { mg: 1e-6, g: 0.001, kg: 1, t: 1000, tonne: 1000, oz: 0.028349523125, lb: 0.45359237, lbs: 0.45359237, pounds: 0.45359237, stone: 6.35029318, grams: 0.001 },
    data: { b: 1, kb: 1e3, mb: 1e6, gb: 1e9, tb: 1e12, kib: 1024, mib: 1048576, gib: 1073741824, tib: 1099511627776 },
    time: { s: 1, sec: 1, seconds: 1, min: 60, mins: 60, minutes: 60, h: 3600, hr: 3600, hours: 3600, day: 86400, days: 86400, week: 604800, weeks: 604800, month: 2629746, months: 2629746, year: 31556952, years: 31556952 },
    volume: { ml: 0.001, l: 1, litre: 1, litres: 1, liters: 1, tsp: 0.00492892, tbsp: 0.0147868, cup: 0.24, cups: 0.24, floz: 0.0295735, pint: 0.473176, gal: 3.78541, gallon: 3.78541, gallons: 3.78541 },
    speed: { kmh: 0.2777778, "km/h": 0.2777778, mph: 0.44704, "m/s": 1, knots: 0.514444 },
    area: { sqm: 1, sqft: 0.09290304, acre: 4046.8564, acres: 4046.8564, hectare: 10000, hectares: 10000 }
}
const TEMP = { c: "c", celsius: "c", "°c": "c", f: "f", fahrenheit: "f", "°f": "f", k: "k", kelvin: "k" }

function tidy(v) { return Math.abs(v) >= 1e15 || (v !== 0 && Math.abs(v) < 1e-6) ? v.toExponential(4) : String(Number(v.toPrecision(7))) }

// "5 km in miles" → { name: "3.106856 miles", sub }
function convert(text) {
    const m = text.trim().toLowerCase().match(/^(-?[\d,]*\.?\d+)\s*([a-z°\/]+)\s+(?:to|in|into|as|=)\s+([a-z°\/]+)$/)
    if (!m) return null
    const v = Number(m[1].replace(/,/g, "")), a = m[2], b = m[3]
    if (!isFinite(v)) return null
    if (TEMP[a] && TEMP[b]) {
        const c = TEMP[a] === "c" ? v : TEMP[a] === "f" ? (v - 32) / 1.8 : v - 273.15
        const r = TEMP[b] === "c" ? c : TEMP[b] === "f" ? c * 1.8 + 32 : c + 273.15
        return { name: String(Math.round(r * 100) / 100) + " " + (TEMP[b] === "k" ? "K" : "°" + TEMP[b].toUpperCase()), sub: text + " · Enter copies the answer" }
    }
    for (const k in UNITS)
        if (a in UNITS[k] && b in UNITS[k])
            return { name: tidy(v * UNITS[k][a] / UNITS[k][b]) + " " + b, sub: text + " · Enter copies the answer" }
    return null
}

// "#e3a4ae" → the colour, the other ways to write it
function colour(text) {
    const m = text.trim().match(/^#([0-9a-f]{3}|[0-9a-f]{6})$/i)
    if (!m) return null
    const h = m[1].length === 3 ? m[1].split("").map(c => c + c).join("") : m[1]
    const [r, g, b] = [0, 2, 4].map(i => parseInt(h.slice(i, i + 2), 16))
    const x = Math.max(r, g, b) / 255, n = Math.min(r, g, b) / 255, d = x - n, l = (x + n) / 2
    const s = d === 0 ? 0 : d / (1 - Math.abs(2 * l - 1))
    const u = d === 0 ? 0 : x === r / 255 ? ((g - b) / 255 / d + 6) % 6 : x === g / 255 ? (b - r) / 255 / d + 2 : (r - g) / 255 / d + 4
    return { swatch: "#" + h, name: "#" + h.toUpperCase(), sub: "rgb(" + r + ", " + g + ", " + b + ")   hsl(" + Math.round(u * 60) + ", " + Math.round(s * 100) + "%, " + Math.round(l * 100) + "%)" }
}

function size(b) { return b < 1000 ? b + " B" : b < 1e6 ? Math.round(b / 1e3) + " KB" : b < 1e9 ? (b / 1e6).toFixed(1) + " MB" : (b / 1e9).toFixed(1) + " GB" }
function ago(t) {
    const s = (Date.now() - t) / 1000
    return s < 90 ? "just now" : s < 3600 ? Math.round(s / 60) + " min ago" : s < 86400 ? Math.round(s / 3600) + " h ago" : s < 86400 * 60 ? Math.round(s / 86400) + " days ago" : new Date(t).getFullYear() === new Date().getFullYear() ? Math.round(s / 86400 / 30) + " months ago" : "in " + new Date(t).getFullYear()
}
function fileGlyph(name, dir) {
    if (dir) return "\u{F024B}"
    const x = name.split(".").pop().toLowerCase()
    if (/^(mp4|mkv|webm|mov|avi)$/.test(x)) return "\u{F0567}"
    if (/^(mp3|flac|ogg|opus|wav|m4a)$/.test(x)) return "\u{F075A}"
    if (/^(zip|tar|gz|xz|zst|7z|rar)$/.test(x)) return "\u{F05C4}"
    if (x === "pdf") return "\u{F0226}"
    if (/^(js|ts|tsx|jsx|py|qml|lua|c|h|cpp|rs|go|sh|java|css|html|json|toml|yaml|yml)$/.test(x)) return "\u{F0174}"
    return "\u{F0219}"
}
