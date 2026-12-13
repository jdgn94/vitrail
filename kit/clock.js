.pragma library

var TIME_FORMATS = ["24h", "12h"]
var DATE_FORMATS = ["long", "short", "numeric", "iso", "custom"]
var DIGITAL_STYLES = ["full", "compact", "minimal", "stacked", "overlap", "pill", "oval", "split", "editorial", "card"]
var ANALOG_STYLES = ["analogClassic", "analogClassicMinimal", "analogModern", "analogMinimal"]
var ALL_STYLES = DIGITAL_STYLES.concat(ANALOG_STYLES)
var ANALOG_BACKGROUNDS = ["none", "circle", "filled", "squircle", "cookie", "clover", "flower", "sunny", "gem"]
var ANALOG_HANDS = ["classic", "material", "needle", "lollipop", "minimal"]

function validDate(date) {
    if (!date || typeof date.getTime !== "function" || isNaN(date.getTime()))
        return new Date()
    return date
}

function pad2(n) {
    var v = Math.floor(Number(n) || 0)
    return v >= 0 && v < 10 ? "0" + v : String(v)
}

function timeFormat(value) {
    return value === "12h" ? "12h" : "24h"
}

function dateFormat(value) {
    return DATE_FORMATS.indexOf(value) >= 0 ? value : "long"
}

function widgetStyle(value) {
    return ALL_STYLES.indexOf(value) >= 0 ? value : "full"
}

function isAnalog(style) {
    return ANALOG_STYLES.indexOf(widgetStyle(style)) >= 0
}

function modeOf(style) {
    return isAnalog(style) ? "analog" : "digital"
}

function stylesForMode(mode) {
    return mode === "analog" ? ANALOG_STYLES.slice() : DIGITAL_STYLES.slice()
}

function defaultStyleForMode(mode) {
    return mode === "analog" ? "analogClassic" : "full"
}

function analogBackground(value) {
    return ANALOG_BACKGROUNDS.indexOf(value) >= 0 ? value : "circle"
}

function analogHands(value) {
    return ANALOG_HANDS.indexOf(value) >= 0 ? value : "classic"
}

function clampUnit(value, fallback) {
    if (value === null || value === undefined || value === "" || !isFinite(Number(value)))
        return fallback
    return Math.max(0, Math.min(1, Number(value)))
}

function clampOpacity(value, fallback) {
    return clampUnit(value, fallback !== undefined ? fallback : 1)
}

function clampMargin(value, fallback) {
    return clampUnit(value, fallback !== undefined ? fallback : 0.5)
}

function analogNumeralInset(margin, twelve) {
    var m = clampMargin(margin, 0.5)
    return (twelve ? 0.14 : 0.16) + m * 0.20
}

function analogTickInset(margin) {
    var m = clampMargin(margin, 0.5)
    return 0.02 + m * 0.12
}

function hasSurface(style, analogBg) {
    if (isAnalog(style))
        return analogBackground(analogBg) !== "none"
    var s = widgetStyle(style)
    return s === "pill" || s === "oval" || s === "card"
}

function supportsSeconds(style) {
    return isAnalog(style) && widgetStyle(style) !== "analogMinimal"
}

function timeParts(date, format, showAmPm) {
    var d = validDate(date)
    var h24 = d.getHours()
    var m = d.getMinutes()
    var is12 = timeFormat(format) === "12h"
    var hDisplay = is12 ? (h24 % 12 === 0 ? 12 : h24 % 12) : h24
    var hours = is12 ? String(hDisplay) : pad2(hDisplay)
    var hoursPadded = pad2(hDisplay)
    var minutes = pad2(m)
    var period = is12 && showAmPm !== false ? (h24 >= 12 ? "PM" : "AM") : ""
    return {
        hours: hours,
        hoursPadded: hoursPadded,
        minutes: minutes,
        period: period,
        is12h: is12
    }
}

function formatTime(date, format, showAmPm) {
    var p = timeParts(date, format, showAmPm)
    return p.hours + ":" + p.minutes + (p.period !== "" ? " " + p.period : "")
}

function formatBarTime(date, format, showAmPm, vertical) {
    if (!vertical)
        return formatTime(date, format, showAmPm)
    var p = timeParts(date, format, showAmPm)
    return p.hoursPadded + "\n" + p.minutes + (p.period !== "" ? "\n" + p.period : "")
}

function formatDate(date, format, language, customPattern) {
    var d = validDate(date)
    var fmt = dateFormat(format)
    if (fmt === "iso")
        return d.getFullYear() + "-" + pad2(d.getMonth() + 1) + "-" + pad2(d.getDate())
    if (fmt === "numeric")
        return pad2(d.getDate()) + "/" + pad2(d.getMonth() + 1) + "/" + d.getFullYear()
    var locale = Qt.locale(language || "en")
    if (fmt === "custom") {
        var customPat = typeof customPattern === "string" ? customPattern.trim() : ""
        if (customPat === "")
            return formatDate(d, "long", language)
        var customRaw = d.toLocaleDateString(locale, customPat)
        return customRaw.length > 0 ? customRaw.charAt(0).toUpperCase() + customRaw.slice(1) : customRaw
    }
    var pattern = fmt === "short" ? "ddd d MMM" : "dddd d MMMM yyyy"
    var raw = d.toLocaleDateString(locale, pattern)
    return raw.length > 0 ? raw.charAt(0).toUpperCase() + raw.slice(1) : raw
}

function formatWeekday(date, language) {
    var d = validDate(date)
    var raw = d.toLocaleDateString(Qt.locale(language || "en"), "dddd")
    return raw.length > 0 ? raw.charAt(0).toUpperCase() + raw.slice(1) : raw
}

function handAngles(date) {
    var d = validDate(date)
    var seconds = d.getSeconds()
    var minutes = d.getMinutes() + seconds / 60
    var hours = (d.getHours() % 12) + minutes / 60
    return {
        hour: hours * 30,
        minute: minutes * 6,
        second: seconds * 6
    }
}
