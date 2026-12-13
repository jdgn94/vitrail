// Pure helpers for the system modes bar button and popup: formatting the
// active mode label, icon, activation reason, live tooltips and a concise
// summary caption of each mode's triggers and actions.
.pragma library

function labelOf(mode, t) {
    if (!mode)
        return ""
    var custom = mode.name && String(mode.name).trim() !== "" ? String(mode.name).trim() : ""
    if (custom !== "")
        return custom
    var key = mode.nameKey || mode.labelKey || ""
    if (key !== "")
        return typeof t === "function" ? t(key) : String(key)
    return String(mode.id || "")
}

function iconOf(mode) {
    return (mode && mode.icon) ? mode.icon : "bolt"
}

function reasonLabel(reason, t) {
    if (reason === "manual")
        return t("bar.modes.reason.manual")
    if (reason === "game")
        return t("bar.modes.reason.game")
    if (reason === "app")
        return t("bar.modes.reason.app")
    if (reason === "schedule")
        return t("bar.modes.reason.schedule")
    return t("bar.modes.auto")
}

function tooltipTitle(activeMode, t) {
    if (activeMode)
        return t("bar.widget.modes") + " · " + labelOf(activeMode, t)
    return t("bar.widget.modes")
}

function tooltipDetail(activeMode, reason, t) {
    if (!activeMode)
        return t("bar.modes.hintAuto")
    var detail = reasonLabel(reason, t)
    if (reason === "manual")
        detail += " · " + t("bar.modes.hintManual")
    return detail
}

function modeCaption(mode, t) {
    if (!mode)
        return ""
    var triggers = mode.triggers || ({})
    var actions = mode.actions || ({})
    var parts = []
    var hasTrigger = false

    if (triggers.detectGames || triggers.fullscreenGame) {
        parts.push(t("bar.modes.summary.game"))
        hasTrigger = true
    }
    if (Array.isArray(triggers.apps) && triggers.apps.length > 0) {
        parts.push(t("bar.modes.summary.apps").replace("%1", String(triggers.apps.length)))
        hasTrigger = true
    }
    if (triggers.schedule && triggers.schedule.enabled) {
        parts.push(
            t("bar.modes.summary.schedule")
                .replace("%1", String(triggers.schedule.start || ""))
                .replace("%2", String(triggers.schedule.end || ""))
        )
        hasTrigger = true
    }
    if (!hasTrigger)
        parts.push(t("bar.modes.summary.manualOnly"))

    if (actions.presetId)
        parts.push(t("bar.modes.summary.preset"))
    if (actions.pauseWallpaper)
        parts.push(t("bar.modes.summary.pauseWall"))
    if (actions.dnd)
        parts.push(t("bar.modes.summary.dnd"))
    if (actions.nightLight === "on" || actions.nightLight === "off")
        parts.push(t("bar.modes.summary.night"))
    if (actions.visualiser === "on" || actions.visualiser === "off")
        parts.push(t("bar.modes.summary.vis"))

    return parts.join(" · ")
}
