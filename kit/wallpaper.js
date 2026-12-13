// Which animation the incoming wallpaper gets.
//
// The choice is a hash of the picture's path, not a coin flipped at random:
// two outputs showing the same picture start the same animation together, and
// a picture keeps its signature when it comes back. `random` picks from the
// creative effect pool; videos use the same transitions via their first frame.
.pragma library

var MODES = ["random", "none", "fade", "ink", "outline", "stained", "ripple", "swirl", "wave", "prism", "glitch", "burn", "blinds"]
var RANDOM_POOL = ["ink", "outline", "stained", "ripple", "swirl", "wave", "prism", "glitch", "burn", "blinds"]
var MODE_INDEX = { ink: 0, outline: 1, fade: 2, stained: 3, ripple: 4, swirl: 5, wave: 6, prism: 7, glitch: 8, burn: 9, blinds: 10 }
var VIDEO = /\.(mp4|webm|mkv|mov|m4v|avi)$/i
var DEFAULT_TIME = 1600
var VIDEO_SLOWDOWN_MS = 380
var VIDEO_RAMPUP_MS = 480

function isVideo(path) {
    return VIDEO.test(String(path || ""))
}

function modeIndex(kind) {
    return MODE_INDEX.hasOwnProperty(kind) ? MODE_INDEX[kind] : 2
}

function stemOf(path) {
    var base = String(path || "").split("/").pop()
    return base.replace(/\.[^.]+$/, "")
}

function videoFirstFrame(path, cacheDir) {
    return isVideo(path) && cacheDir ? String(cacheDir) + "/previews/videos/" + stemOf(path) + "-first.jpg" : ""
}

function videoPreviewFrame(path, cacheDir) {
    return isVideo(path) && cacheDir ? String(cacheDir) + "/previews/videos/" + stemOf(path) + ".jpg" : ""
}

// FNV-1a, 32 bits: small, stable across Qt versions, enough to seed a look.
function hash(text) {
    var value = 2166136261
    var source = String(text || "")
    for (var index = 0; index < source.length; index++) {
        value ^= source.charCodeAt(index)
        value = Math.imul(value, 16777619) >>> 0
    }
    return value >>> 0
}

function mode(raw) {
    return MODES.indexOf(raw) >= 0 ? raw : "random"
}

// The kind, duration (ms), noise seed and the point the transition grows from.
function spec(source, preference, time) {
    var chosen = mode(preference)
    if (chosen === "none" || !source)
        return { kind: "none", duration: 0, seed: 0, originX: 0.5, originY: 0.5 }

    var seed = hash(source)
    var base = Number(time)
    if (!isFinite(base) || base <= 0)
        base = DEFAULT_TIME

    return {
        kind: chosen === "random" ? RANDOM_POOL[seed % RANDOM_POOL.length] : chosen,
        // A little longer or shorter each picture, never off the setting by
        // more than a sixth.
        duration: Math.round(base * (0.85 + ((seed >>> 8) % 31) / 100)),
        seed: ((seed >>> 13) % 1000) / 1000,
        originX: 0.15 + ((seed >>> 20) % 71) / 100,
        originY: 0.15 + ((seed >>> 24) % 71) / 100
    }
}

// Whether the wallpaper stands still: the Settings switch and a fullscreen
// window on the screen, or an external hold (games, modes, lock). A preference
// that was never written reads as on.
function hold(preference, fullscreen, extraHold) {
    return (preference !== false && fullscreen === true) || extraHold === true
}
