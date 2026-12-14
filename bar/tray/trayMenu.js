// Pure helpers for the M3E system tray context menu: grouped card corner
// radii around separators and mnemonic label cleanup.
.pragma library

function isVisibleEntry(entry) {
    return !!entry && !entry.isSeparator && entry.visible !== false
}

function toArray(items) {
    if (Array.isArray(items))
        return items
    if (items && items.values !== undefined && typeof items.values !== "function")
        return items.values
    return items || []
}

// Compute top/bottom corner radii for `index` inside `items`.
// First visible non-separator entry in a group gets `outerRadius` on top;
// last visible non-separator entry in a group gets `outerRadius` on bottom;
// interior entries get `innerRadius`; separators and hidden entries get 0.
function rowCorners(items, index, outerRadius, innerRadius) {
    var list = toArray(items)
    if (index < 0 || index >= list.length || !isVisibleEntry(list[index]))
        return { top: 0, bottom: 0 }

    var isFirst = true
    for (var i = index - 1; i >= 0; i--) {
        if (list[i] && list[i].isSeparator)
            break
        if (isVisibleEntry(list[i])) {
            isFirst = false
            break
        }
    }

    var isLast = true
    for (var j = index + 1; j < list.length; j++) {
        if (list[j] && list[j].isSeparator)
            break
        if (isVisibleEntry(list[j])) {
            isLast = false
            break
        }
    }

    return {
        top: isFirst ? outerRadius : innerRadius,
        bottom: isLast ? outerRadius : innerRadius
    }
}

// Strip a single mnemonic underscore (e.g. "_Quit" -> "Quit") while keeping
// escaped double underscores intact (e.g. "A__B" -> "A__B").
function cleanLabel(text) {
    return String(text || "").replace(/(^|[^_])_(?!_)/, "$1")
}
