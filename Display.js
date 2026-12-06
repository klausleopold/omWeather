.pragma library
function convert(value, unit) {
    if (typeof value !== "number" || !isFinite(value)) return null
    switch (unit) {
    case "F": return value * 9 / 5 + 32
    case "m/s": return value / 3.6
    case "mph": return value / 1.609344
    case "kn": return value / 1.852
    case "in": return value / 25.4
    case "inHg": return value / 33.8638866667
    case "mmHg": return value / 1.33322387415
    default: return value
    }
}
function days(source, preferences) {
    return source.map(function(day) {
        return Object.assign({}, day, {
            min: convert(day.min, preferences.temperatureUnit),
            max: convert(day.max, preferences.temperatureUnit),
            wind: convert(day.wind, preferences.windUnit),
            gusts: convert(day.gusts, preferences.windUnit),
            rain: convert(day.rain, preferences.rainUnit)
        })
    })
}

// Open-Meteo WMO weather interpretation codes, grouped by the displayed glyph.
function weatherCategory(code) {
    switch (code) {
    case 0: return "clear"
    case 1: case 2: return "partly"
    case 3: return "cloudy"
    case 45: case 48: return "fog"
    case 51: case 53: case 55: case 56: case 57: return "drizzle"
    case 61: case 63: case 65: case 66: case 67: return "rain"
    case 71: case 73: case 75: case 77: case 85: case 86: return "snow"
    case 80: case 81: case 82: return "showers"
    case 95: case 96: case 99: return "storm"
    default: return "unknown"
    }
}
function weatherDescriptionKey(code, night) {
    var category = weatherCategory(code)
    if (night && (category === "clear" || category === "partly")) return category + "_night"
    return category
}

// Approximate deep-water wave power in kW/m, using metre-based height.
function wavePower(height, period) {
    if (typeof height !== "number" || !isFinite(height) || height < 0 ||
        typeof period !== "number" || !isFinite(period) || period < 0) return null
    var power = 0.49 * height * height * period
    return isFinite(power) ? power : null
}
function marineDays(source, unit) {
    var factor = unit === "ft" ? 3.280839895 : 1
    return source.map(function(day) {
        return Object.assign({}, day, {
            height: typeof day.height === "number" ? day.height * factor : null,
            swell: typeof day.swell === "number" ? day.swell * factor : null,
            power: wavePower(day.height, day.period)
        })
    })
}
