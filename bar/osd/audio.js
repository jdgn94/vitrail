// Pure helpers for the apps of the volume and microphone cards. No QML type
// is touched here: `tests/qml/tst_osd.qml` feeds them plain objects.
.pragma library

function text(value) {
    return String(value === undefined || value === null ? "" : value).trim()
}

// What names an app: its own name, its binary, then the node's name.
function appKey(props, fallback) {
    var source = props || ({})
    var name = text(source["application.name"])
    if (name !== "")
        return name
    var binary = text(source["application.process.binary"])
    if (binary !== "")
        return binary
    return text(fallback)
}

function appName(props, fallback) {
    return appKey(props, fallback)
}

// The icon the stream recommends, when it names one.
function iconName(props) {
    return text((props || ({}))["application.icon-name"])
}

// One group per app, in the order the apps first appear. `entries` are
// { key, name, icon, binary, node }; the group keeps the nodes together.
function groups(entries) {
    var out = []
    var index = ({})
    var list = entries || []
    for (var i = 0; i < list.length; i++) {
        var entry = list[i] || ({})
        var key = text(entry.key)
        if (key === "")
            key = text(entry.name)
        if (key === "")
            key = text(entry.binary)
        if (key === "")
            continue
        if (index[key] === undefined) {
            index[key] = { key: key, name: text(entry.name) || key, icon: text(entry.icon),
                           binary: text(entry.binary), nodes: [] }
            out.push(index[key])
        }
        if (entry.node !== undefined)
            index[key].nodes.push(entry.node)
    }
    return out
}

// Does a Hyprland window class belong to this app? Exact names first; a
// binary such as "firefox" also matches "firefox-esr" and friends.
function classMatches(binary, name, ipcClass) {
    var cls = text(ipcClass).toLowerCase()
    if (cls === "")
        return false
    var bin = text(binary).toLowerCase()
    var app = text(name).toLowerCase()
    return cls === bin || cls === app
        || (bin !== "" && (cls.indexOf(bin) >= 0 || bin.indexOf(cls) >= 0))
        || (app !== "" && (cls.indexOf(app) >= 0 || app.indexOf(cls) >= 0))
}

// The sink a group of streams plays on: the first node the snapshot places on
// one; -1 when it cannot say.
function streamSink(streams, nodes) {
    var streamList = streams || []
    var nodeList = nodes || []
    for (var i = 0; i < nodeList.length; i++) {
        var node = nodeList[i] || ({})
        for (var j = 0; j < streamList.length; j++) {
            var stream = streamList[j] || ({})
            if (String(stream.id) === String(node.id)
                    && stream.sink !== null && stream.sink !== undefined)
                return stream.sink
        }
    }
    return -1
}

// The glyph of an output choice: what the device is (`form`, from the card's
// port and hints), then a word check for an older snapshot. `entry` is one of
// vitrail.audio's `outputs`.
function deviceIcon(entry) {
    var source = entry || ({})
    var form = String(source.form || "")
    if (form === "monitor")
        return "monitor"
    if (form === "headphones")
        return "headphones"
    if (form === "bluetooth")
        return "bluetooth"
    if (form === "speakers")
        return "speaker"
    // A fallback for a snapshot without forms: the card's hint and the words.
    var icon = String(source.icon || "")
    var words = (String(source.label || "") + " " + String(source.detail || "")).toLowerCase()
    if (icon === "video-display" || icon === "computer" || words.indexOf("hdmi") >= 0
            || words.indexOf("displayport") >= 0)
        return "monitor"
    if (icon === "audio-headset" || icon === "audio-headphones" || words.indexOf("headset") >= 0
            || words.indexOf("headphone") >= 0)
        return "headphones"
    if (icon.indexOf("bluetooth") >= 0 || words.indexOf("bluetooth") >= 0)
        return "bluetooth"
    if (words.indexOf("usb") >= 0)
        return "headphones"
    return "speaker"
}
