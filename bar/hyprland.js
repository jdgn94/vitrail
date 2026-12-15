// Hyprland dispatchers, in the form this compositor takes them.
//
// Vitrail ships a Lua Hyprland config (dots/.config/hypr/hyprland.lua) and
// Hyprland 0.56 runs the IPC `dispatch` argument as Lua: `hyprctl dispatch
// workspace 2` becomes `hl.dispatch(workspace 2)` and fails with a syntax
// error, silently doing nothing. The call that works is a dispatcher object,
// `hl.dsp.focus({ workspace = 2 })`. `Hyprland.dispatch(request)` sends
// `dispatch <request>`, so these helpers return exactly that.
.pragma library

function text(value) {
    return String(value === undefined || value === null ? "" : value)
}

function focusWorkspace(id) {
    var number = Number(id)
    if (!isFinite(number) || number <= 0)
        return ""
    return "hl.dsp.focus({ workspace = " + number + " })"
}

function focusWindow(address) {
    var hex = text(address).replace(/^0x/, "")
    if (hex === "")
        return ""
    return 'hl.dsp.focus({ window = "address:0x' + hex + '" })'
}

function focusMonitor(name) {
    var monitor = text(name).replace(/"/g, "")
    if (monitor === "")
        return ""
    return 'hl.dsp.focus({ monitor = "' + monitor + '" })'
}

function closeWindow(address) {
    var hex = text(address).replace(/^0x/, "")
    if (hex === "")
        return ""
    return 'hl.dsp.window.close({ window = "address:0x' + hex + '" })'
}

function moveWindowToWorkspace(address, id) {
    var hex = text(address).replace(/^0x/, "")
    var number = Number(id)
    if (hex === "" || !isFinite(number) || number <= 0)
        return ""
    return 'hl.dsp.window.move({ workspace = ' + number + ', window = "address:0x' + hex + '" })'
}

function setDpms(on) {
    return 'hl.dsp.dpms("' + (on ? "on" : "off") + '")'
}
