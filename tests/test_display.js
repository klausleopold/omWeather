const vm = require("node:vm");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const context = {};
vm.createContext(context);
vm.runInContext(fs.readFileSync(path.join(__dirname, "../Display.js"), "utf8").replace(/^\.pragma library\n/, ""), context);
assert.equal(context.convert(0, "F"), 32);
assert.equal(context.convert(-40, "F"), -40);
assert.equal(context.convert(25.4, "in"), 1);
assert.equal(context.convert(3.6, "m/s"), 1);
assert.equal(context.convert(1.852, "kn"), 1);
assert.equal(context.convert(1.609344, "mph"), 1);
assert.equal(context.convert(null, "F"), null);
assert.equal(context.convert(0, "mm"), 0);
assert.ok(Math.abs(context.convert(1013.25, "inHg") - 29.9213) < 0.001);
const original = [{min: 0, max: 10, wind: 10, gusts: null, rain: 25.4}];
const converted = context.days(original, {temperatureUnit:"F", windUnit:"km/h", rainUnit:"in"});
assert.equal(converted[0].rain, 1);
assert.equal(converted[0].gusts,null);
assert.equal(original[0].rain,25.4);

// Symbols and their descriptions share a finite set of translated WMO categories.
const categories = {
    clear: [0], partly: [1, 2], cloudy: [3], fog: [45, 48],
    drizzle: [51, 53, 55, 56, 57], rain: [61, 63, 65, 66, 67],
    snow: [71, 73, 75, 77, 85, 86], showers: [80, 81, 82],
    storm: [95, 96, 99]
};
for (const [category, codes] of Object.entries(categories)) {
    for (const code of codes) {
        assert.equal(context.weatherCategory(code), category);
        assert.equal(context.weatherDescriptionKey(code, false), category);
    }
}
for (const value of [null, undefined, NaN, Infinity, -1, 1.5, 4, 100, "0", true, "<img>"]) {
    assert.equal(context.weatherCategory(value), "unknown");
    assert.equal(context.weatherDescriptionKey(value, true), "unknown");
}
assert.equal(context.weatherDescriptionKey(0, true), "clear_night");
assert.equal(context.weatherDescriptionKey(2, true), "partly_night");
assert.equal(context.weatherDescriptionKey(61, true), "rain");
for (const locale of ["en", "de"]) {
    const catalog = JSON.parse(fs.readFileSync(path.join(__dirname, "../i18n", locale + ".json"), "utf8"));
    for (const key of [...Object.keys(categories), "unknown", "clear_night", "partly_night"]) {
        assert.ok(typeof catalog[key] === "string" && catalog[key].length > 0, locale + ": " + key);
    }
}

// Both catalogs must offer the same keys, with matching argument placeholders.
const en = JSON.parse(fs.readFileSync(path.join(__dirname, "../i18n/en.json"), "utf8"));
const de = JSON.parse(fs.readFileSync(path.join(__dirname, "../i18n/de.json"), "utf8"));
assert.deepEqual(Object.keys(en).sort(), Object.keys(de).sort());
for (const key of Object.keys(en)) {
    assert.equal(typeof en[key], "string");
    assert.equal(typeof de[key], "string");
    assert.deepEqual((en[key].match(/%[1-9]\d*/g) || []).sort(),
                     (de[key].match(/%[1-9]\d*/g) || []).sort(), key);
}

assert.ok(Math.abs(context.wavePower(2, 8) - 15.68) < 1e-9);
assert.equal(context.wavePower(0, 8), 0);
assert.equal(context.wavePower(2, null), null);
assert.equal(context.wavePower(-1, 8), null);
assert.equal(context.wavePower(1, Infinity), null);
const marine = [{height: 2, swell: 0.5, period: 8}];
const metric = context.marineDays(marine, "m")[0];
const imperial = context.marineDays(marine, "ft")[0];
assert.equal(metric.power, imperial.power);
assert.ok(imperial.height > metric.height);
assert.equal(marine[0].height, 2);
