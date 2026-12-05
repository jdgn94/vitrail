// The bar editor's view of bar.ini. The pages that used to live in the
// settings window read `prefs.<key>` and write `prefs.<key> = value`; in the
// bar the files are plain text, so this model gives them the same shape:
//
//   * a read follows the merged preferences (`bag`) and coerces the text the
//     way QSettings did in the settings window: "true"/"false" are booleans,
//     digits are numbers, anything else is the text itself;
//   * a write goes through `write(key, value)`, which persists it and keeps
//     the bag current;
//   * every read also reads `revision()`, so a binding that reads a
//     preference updates the moment it is written, before the file watcher
//     has reloaded the file.
.pragma library

// The text a preference file holds, as the control that reads it expects it.
function coerce(raw) {
    if (raw === undefined || raw === null || raw === true || raw === false)
        return raw
    var text = String(raw)
    if (text === "true")
        return true
    if (text === "false")
        return false
    if (text !== "" && /^-?\d+(\.\d+)?$/.test(text) && isFinite(Number(text)))
        return Number(text)
    return text
}

// The preference object for the editor. `keys` is every key the file may
// hold (its lines in vitrail/prefs.map), so a value never written yet can
// still be set; the bag's own keys are added on top.
function model(bag, keys, write, revision) {
    var out = {}
    var names = (keys || []).slice()
    var present = Object.keys(bag || {})
    for (var i = 0; i < present.length; i++) {
        if (names.indexOf(present[i]) < 0)
            names.push(present[i])
    }
    for (var j = 0; j < names.length; j++) {
        (function (name) {
            Object.defineProperty(out, name, {
                enumerable: true,
                get: function () {
                    revision()
                    return coerce(bag[name])
                },
                set: function (value) {
                    write(name, value)
                }
            })
        })(names[j])
    }
    return out
}
