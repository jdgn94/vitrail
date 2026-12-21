// Pure logic for the Photo Frame (`image`) desktop & lockscreen widget.
.pragma library

var STYLES = ["rounded", "polaroid", "circle", "squircle", "cookie"]
var FIT_MODES = ["cover", "contain"]
var ROTATION_OPTIONS = [0, 15, 30, 60, 300, 900, 1800, 3600]

function normalizeStyle(value) {
    if (typeof value !== "string")
        return "rounded"
    var s = value.trim()
    if (STYLES.indexOf(s) >= 0)
        return s
    if (s === "frame")
        return "polaroid"
    if (s === "cover" || s === "contain")
        return "rounded"
    return "rounded"
}

function shapeOf(style) {
    switch (style) {
    case "circle": return "circle"
    case "squircle": return "square"
    case "cookie": return "cookie9"
    default: return ""
    }
}

function isSquareShape(style) {
    return style === "circle" || style === "squircle" || style === "cookie"
}

function isImagePath(path) {
    if (typeof path !== "string")
        return false
    var s = path.trim()
    if (s === "")
        return false
    if (s.indexOf("data:image/") === 0)
        return true
    return /\.(png|jpe?g|webp|bmp|svg|avif|gif)$/i.test(s)
}

function toImageUrl(path) {
    if (!isImagePath(path))
        return ""
    var s = path.trim()
    if (/^(file:\/\/|data:|qrc:)/.test(s))
        return s
    return "file://" + s
}

function cleanInterval(value) {
    if (value === null || value === undefined || value === "" || typeof value === "boolean")
        return 0
    var n = Number(value)
    if (!isFinite(n) || n <= 0)
        return 0
    return Math.max(10, Math.min(86400, Math.round(n)))
}

function nextIndex(current, count, step) {
    if (!count || count <= 0)
        return 0
    var cur = Math.floor(Number(current) || 0)
    var st = Math.floor(Number(step) || 0)
    return ((cur + st) % count + count) % count
}

function captionOf(path, customCaption) {
    var custom = typeof customCaption === "string" ? customCaption.trim() : ""
    if (custom !== "")
        return custom
    if (typeof path !== "string")
        return ""
    var s = path.trim()
    if (s === "" || s.indexOf("data:") === 0)
        return ""
    var name = s.split("/").pop().split("?")[0].split("#")[0]
    var dot = name.lastIndexOf(".")
    var stem = dot > 0 ? name.slice(0, dot) : name
    return stem.replace(/[_-]+/g, " ").trim()
}

function sampleSvgDataUrl() {
    var svg = "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 400 300'>"
            + "<rect width='400' height='300' fill='%23f6b29f'/>"
            + "<rect y='95' width='400' height='115' fill='%23fbd1a2'/>"
            + "<rect y='180' width='400' height='120' fill='%23d9b8e6'/>"
            + "<circle cx='280' cy='105' r='38' fill='%23fff2cc' opacity='0.92'/>"
            + "<path d='M0 215 L95 135 L185 195 L275 115 L400 205 L400 300 L0 300 Z' fill='%238c7aa9' opacity='0.8'/>"
            + "<path d='M0 245 L110 170 L220 225 L325 160 L400 220 L400 300 L0 300 Z' fill='%235a4a78'/>"
            + "</svg>"
    return "data:image/svg+xml;utf8," + svg
}
