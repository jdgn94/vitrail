.pragma library

var WALLPAPER_KEYS = [
    "wallpaper",
    "wallpaperLight",
    "wallpaperType",
    "wallpaperLightType",
    "wallpaperSelection",
    "wallpaperLightSelection",
    "wallpaperMonitors",
    "colorTheme",
    "systemColor"
]

function cloneSnapshot(prefs) {
    var copy = {}
    if (!prefs || typeof prefs !== "object")
        return copy
    var keys = Object.keys(prefs)
    for (var i = 0; i < keys.length; i++) {
        var key = keys[i]
        var val = prefs[key]
        copy[key] = val === undefined || val === null ? "" : String(val)
    }
    return copy
}

function diffToRestore(snapshot, currentPrefs, touchedKeys) {
    var seen = {}
    var sources = [snapshot, currentPrefs, touchedKeys]
    for (var s = 0; s < sources.length; s++) {
        var src = sources[s]
        if (!src || typeof src !== "object")
            continue
        var keys = Object.keys(src)
        for (var k = 0; k < keys.length; k++)
            seen[keys[k]] = true
    }

    var out = []
    var allKeys = Object.keys(seen)
    for (var i = 0; i < allKeys.length; i++) {
        var key = allKeys[i]
        var hadOriginal = !!(snapshot && Object.prototype.hasOwnProperty.call(snapshot, key))
        var origVal = hadOriginal ? String(snapshot[key]) : ""
        var hasCurrent = !!(currentPrefs && Object.prototype.hasOwnProperty.call(currentPrefs, key))
        var currVal = hasCurrent ? String(currentPrefs[key]) : ""
        var wasTouched = !!(touchedKeys && touchedKeys[key] === true)
        if (wasTouched || (hadOriginal !== hasCurrent) || (origVal !== currVal))
            out.push({ key: key, value: origVal })
    }
    out.sort(function (a, b) {
        return a.key < b.key ? -1 : (a.key > b.key ? 1 : 0)
    })
    return out
}
