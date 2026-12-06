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
