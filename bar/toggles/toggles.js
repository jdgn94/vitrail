// The quick toggles read their state from the tools' own text, so the panel
// shows what the system says instead of what was clicked. Tested in
// tests/qml/tst_toggles.qml.
.pragma library

// `nmcli radio wifi` prints enabled or disabled.
function wifiOn(text) {
    return String(text || "").trim() === "enabled"
}

// `bluetoothctl show` has "Powered: yes" while an adapter is on.
function bluetoothOn(text) {
    return /Powered:\s*yes/i.test(String(text || ""))
}

// No adapter (no Controller line, no Powered line): the toggle is hidden.
function bluetoothPresent(text) {
    return /(Controller|Powered:)/i.test(String(text || ""))
}

// `rfkill -J` lists every radio: airplane mode is all of them soft-blocked.
function airplaneOn(text) {
    try {
        var devices = JSON.parse(text).rfkilldevices || []
        if (devices.length === 0)
            return false
        for (var i = 0; i < devices.length; i++) {
            if (devices[i].soft !== "blocked")
                return false
        }
        return true
    } catch (error) {
        return false
    }
}

// `wpctl get-volume @DEFAULT_AUDIO_SOURCE@` adds "[MUTED]" when it is muted.
function micMuted(text) {
    return /\[MUTED\]/i.test(String(text || ""))
}

var ALL_ITEMS = ["wifi", "bluetooth", "mic", "airplane", "dnd", "caffeine", "dark", "vpn", "modes"]
var DEFAULT_DESKTOP_ITEMS = ["wifi", "bluetooth", "mic", "airplane", "dnd", "caffeine"]
var DEFAULT_PANEL_ITEMS = ["wifi", "bluetooth", "mic", "airplane", "dnd"]
var STYLES = ["grid", "pill", "compact"]

var META = {
    wifi:      { key: "wifi",      iconOn: "wifi",                iconOff: "wifi_off",              labelKey: "toggles.item.wifi",      toneOn: "primary" },
    bluetooth: { key: "bluetooth", iconOn: "bluetooth",           iconOff: "bluetooth_disabled",    labelKey: "toggles.item.bluetooth", toneOn: "primary" },
    mic:       { key: "mic",       iconOn: "mic_off",             iconOff: "mic",                   labelKey: "toggles.item.mic",       toneOn: "error" },
    airplane:  { key: "airplane",  iconOn: "airplanemode_active", iconOff: "airplanemode_inactive", labelKey: "toggles.item.airplane",  toneOn: "warning" },
    dnd:       { key: "dnd",       iconOn: "do_not_disturb_on",   iconOff: "notifications",         labelKey: "toggles.item.dnd",       toneOn: "primary" },
    caffeine:  { key: "caffeine",  iconOn: "coffee",              iconOff: "coffee",                labelKey: "toggles.item.caffeine",  toneOn: "warning" },
    dark:      { key: "dark",      iconOn: "dark_mode",           iconOff: "light_mode",            labelKey: "toggles.item.dark",      toneOn: "info" },
    vpn:       { key: "vpn",       iconOn: "vpn_key",             iconOff: "vpn_key",               labelKey: "toggles.item.vpn",       toneOn: "primary" },
    modes:     { key: "modes",     iconOn: "bolt",                iconOff: "bolt",                  labelKey: "toggles.item.modes",     toneOn: "primary" }
}

function isListLike(value) {
    return Array.isArray(value)
           || (value !== null && value !== undefined && typeof value === "object" && typeof value.length === "number")
}

function cleanItems(raw, fallback) {
    var list = isListLike(raw)
               ? raw
               : (typeof raw === "string" && raw.trim() !== "" ? raw.split(",") : [])
    var out = []
    for (var i = 0; i < list.length; i++) {
        var key = typeof list[i] === "string" ? list[i].trim() : ""
        if (key !== "" && ALL_ITEMS.indexOf(key) >= 0 && out.indexOf(key) < 0)
            out.push(key)
    }
    if (out.length === 0) {
        var base = isListLike(fallback) && fallback.length > 0 ? fallback : DEFAULT_DESKTOP_ITEMS
        var copy = []
        for (var j = 0; j < base.length; j++)
            copy.push(base[j])
        return copy
    }
    return out
}

function toggleItem(list, key) {
    var current = cleanItems(list, DEFAULT_DESKTOP_ITEMS)
    if (typeof key !== "string" || ALL_ITEMS.indexOf(key) < 0)
        return current
    var index = current.indexOf(key)
    if (index >= 0) {
        if (current.length <= 1)
            return current
        current.splice(index, 1)
        return current
    }
    current.push(key)
    return current
}

function meta(key) {
    if (typeof key === "string" && Object.prototype.hasOwnProperty.call(META, key))
        return META[key]
    return {
        key: String(key || ""),
        iconOn: "toggle_on",
        iconOff: "toggle_on",
        labelKey: "toggles.item." + String(key || ""),
        toneOn: "primary"
    }
}
