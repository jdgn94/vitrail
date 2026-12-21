// The disks element's plain logic: which drives the bar and the popup draw,
// what each card says, which actions a device state allows and why it does not,
// and the automount rule that never mounts the same drive twice. No QML type
// is touched here, so tests/qml/tst_disks.qml feeds it plain objects.
.pragma library

function isList(value) {
    return Array.isArray(value)
           || (value !== null && value !== undefined && typeof value === "object" && typeof value.length === "number")
}

// A snapshot the element can draw: vitrail.disks prints `devices` and `total`;
// the BarSnapshot's `{ error: "unreadable" }` is an unavailable element.
function ready(snapshot) {
    return !!snapshot && !snapshot.error && isList(snapshot.devices)
}

// The ignore preference: one JSON array of labels or UUIDs, as typed.
function parseIgnore(text) {
    var list = []
    try {
        list = JSON.parse(String(text || "[]"))
    } catch (error) {
        return []
    }
    if (!Array.isArray(list))
        return []
    var out = []
    for (var i = 0; i < list.length; i++) {
        var entry = typeof list[i] === "string" ? list[i].trim() : ""
        if (entry === "" || matches(out, entry))
            continue
        out.push(entry)
    }
    return out
}

// Case-insensitive, so a hand-edited "kingston" still names KINGSTON.
function matches(name, entry) {
    var wanted = String(entry).trim().toLowerCase()
    for (var i = 0; i < name.length; i++) {
        if (String(name[i]).toLowerCase() === wanted)
            return true
    }
    return false
}

// The preference's text after `entry` is added (or removed); the entry keeps
// the case it was typed in.
function withIgnore(text, entry, on) {
    var value = String(entry || "").trim()
    var list = parseIgnore(text)
    if (value === "")
        return JSON.stringify(list)
    var out = list.filter(function (one) {
        return one.toLowerCase() !== value.toLowerCase()
    })
    if (on)
        out.push(value)
    return JSON.stringify(out)
}

// The devices the bar and the popup show: the snapshot's, minus the ignored
// ones. An ignored drive is left alone and does not keep the element visible.
function visibleDevices(snapshot, ignoreText) {
    if (!ready(snapshot))
        return []
    var ignore = parseIgnore(ignoreText)
    var out = []
    for (var i = 0; i < snapshot.devices.length; i++) {
        var device = snapshot.devices[i]
        if (!ignored(device, ignore))
            out.push(device)
    }
    return out
}

function ignored(device, ignore) {
    for (var i = 0; i < ignore.length; i++) {
        var wanted = ignore[i].toLowerCase()
        if (String(device.label || "").toLowerCase() === wanted
                || String(device.uuid || "").toLowerCase() === wanted)
            return true
    }
    return false
}

// What the button and the card call a drive: its label, then its model, then
// the node name without /dev/.
function nameOf(device) {
    if (!device)
        return ""
    if (device.label)
        return String(device.label)
    if (device.model)
        return String(device.model)
    return String(device.name || "").replace(/^\/dev\//, "")
}

// Bytes in the unit a person reads: 1536 -> "1.5 KB".
function humanSize(value) {
    if (value === null || value === undefined || value === "")
        return "--"
    var number = Number(value)
    if (!isFinite(number) || number < 0)
        return "--"
    var units = ["B", "KB", "MB", "GB", "TB", "PB"]
    var index = 0
    while (number >= 1024 && index < units.length - 1) {
        number /= 1024
        index += 1
    }
    return (index === 0 ? String(Math.round(number)) : number.toFixed(1)) + " " + units[index]
}

// One drive's space: its used and total while mounted, its size otherwise.
function space(device) {
    if (!device)
        return ""
    if (!device.mounted || device.used === null || device.used === undefined)
        return humanSize(device.size)
    return humanSize(device.used) + " / " + humanSize(device.size)
}

// How full a mounted drive is, 0-100, or -1 when it has no reading (an
// unmounted drive, or one whose usage could not be read).
function percent(device) {
    if (!device || !device.mounted)
        return -1
    var size = Number(device.size)
    var used = Number(device.used)
    if (!isFinite(size) || !isFinite(used) || size <= 0 || used < 0)
        return -1
    return Math.min(100, Math.round(used / size * 100))
}

// The meter's colour by how full the drive is: blue while there is room,
// orange as it fills, red when it is nearly full. A drive without a reading
// keeps the quiet blue.
function tone(device) {
    var share = percent(device)
    if (share < 0)
        return "primary"
    if (share >= 90)
        return "error"
    if (share >= 70)
        return "warning"
    return "primary"
}

// The drives mounted when the bar starts: one JSON array of labels or UUIDs,
// the same shape as the ignore list.
function parseBoot(text) {
    return parseIgnore(text)
}

function withBoot(text, entry, on) {
    return withIgnore(text, entry, on)
}

// Whether this drive is in the boot list, by label, UUID or node.
function bootWanted(text, device) {
    if (!device)
        return false
    var list = parseBoot(text)
    var names = [String(device.label || ""), String(device.uuid || ""), String(device.name || "")]
    for (var i = 0; i < list.length; i++) {
        if (matches(names, list[i]))
            return true
    }
    return false
}

// The one entry a switch writes for a drive: its UUID, which survives a
// relabel and a new node; its label, then its node, when it has none.
function bootEntry(device) {
    if (!device)
        return ""
    return String(device.uuid || device.label || device.name || "")
}

// The boot list after a drive's switch: every entry that names the drive (by
// label, UUID or node, as typed before) leaves, and its UUID comes back in
// when the switch is on.
function withBootDrive(text, device, on) {
    var names = device ? [String(device.label || ""), String(device.uuid || ""), String(device.name || "")] : []
    var out = parseBoot(text).filter(function (entry) {
        return !matches(names.filter(function (one) { return one !== "" }), entry)
    })
    var entry = bootEntry(device)
    if (on && entry !== "")
        out.push(entry)
    return JSON.stringify(out)
}

// The internal drives the settings window can offer: the shell's last
// `vitrail.disks state` keeps them in ~/.cache/vitrail/disks.json. An
// unreadable or missing document is null, so the page falls back to typing.
function bootDrives(text) {
    var document = null
    try {
        document = JSON.parse(String(text || ""))
    } catch (error) {
        return null
    }
    if (!document || !Array.isArray(document.drives))
        return null
    return document.drives.filter(function (drive) {
        return !!drive && typeof drive.name === "string" && drive.name !== ""
    })
}

// The boot entries that name none of the known drives (typed by hand, or a
// drive that is not connected now): they keep a row with a remove button.
function strayBoot(text, drives) {
    var list = drives || []
    return parseBoot(text).filter(function (entry) {
        for (var i = 0; i < list.length; i++) {
            if (bootWanted(JSON.stringify([entry]), list[i]))
                return false
        }
        return true
    })
}

// What kind of drive a card shows: a USB-style glyph and "Removable" for a
// drive that can be unplugged, a fixed disk and "Internal" otherwise.
function iconOf(device) {
    return device && device.internal ? "hard_drive" : "usb"
}

function kindKey(device) {
    return device && device.internal ? "bar.disks.kind.internal" : "bar.disks.kind.removable"
}

// The card's caption after its kind: the model (when the name is not
// already it) and the filesystem.
function details(device) {
    if (!device)
        return []
    var out = []
    var model = String(device.model || "")
    if (model !== "" && model !== nameOf(device))
        out.push(model)
    if (device.fstype)
        out.push(String(device.fstype))
    return out
}

// The tooltip's second line: one drive says its own space, several say the
// used and total of every connected one. An unmounted drive has no usage, so
// its size stands in for it.
function usage(devices) {
    var list = devices || []
    if (list.length === 0)
        return ""
    if (list.length === 1)
        return space(list[0])
    var used = 0
    var total = 0
    var mounted = false
    for (var i = 0; i < list.length; i++) {
        total += Number(list[i].size) || 0
        if (list[i].mounted && list[i].used !== null && list[i].used !== undefined) {
            used += Number(list[i].used) || 0
            mounted = true
        }
    }
    return mounted ? humanSize(used) + " / " + humanSize(total) : humanSize(total)
}

// Which of the four actions a device's state allows. Mount and Unmount are
// mutually exclusive; Eject needs it unmounted (and removable: an internal
// drive is never powered off) and Open needs a mount point.
function allowed(device, action) {
    if (!device)
        return false
    var mounted = !!device.mounted
    var point = String(device.mountpoint || "")
    if (action === "mount")
        return !mounted && !!device.name
    if (action === "unmount")
        return mounted && point !== ""
    if (action === "eject")
        return !device.internal && !mounted && !!device.name
    if (action === "open")
        return mounted && point !== ""
    return false
}

// Why the actions a card shows are disabled, as translation keys. Mount and
// Unmount swap places, so only Open (unmounted) and Eject (mounted, and only
// on a removable drive, the one that has it) can wait for a state; a running
// action adds its own line.
function reasons(device, busy) {
    var out = []
    if (busy)
        out.push("bar.disks.reason.busy")
    if (!device)
        return out
    if (!device.mounted)
        out.push("bar.disks.reason.open")
    else if (!device.mountpoint)
        out.push("bar.disks.reason.mountpoint")
    else if (!device.internal)
        out.push("bar.disks.reason.eject")
    return out
}

// The names a newly seen drive is mounted by, when automount is on. A drive
// already in `attempted` is never mounted again: the name is recorded before
// the action starts, so a slow mount (or a failed one) does not loop. A drive
// that is gone from the snapshot leaves the list, so plugging it back in is a
// new arrival.
function automountCandidates(attempted, snapshot, ignoreText, enabled) {
    if (enabled !== true)
        return []
    var tried = Array.isArray(attempted) ? attempted : []
    var out = []
    var devices = visibleDevices(snapshot, ignoreText)
    for (var i = 0; i < devices.length; i++) {
        var name = String(devices[i].name || "")
        if (!devices[i].mounted && name !== "" && tried.indexOf(name) < 0 && out.indexOf(name) < 0)
            out.push(name)
    }
    return out
}

// The attempted names that are still connected: the ones that disappeared are
// forgotten, so a re-plug is a new arrival.
function retainAttempted(attempted, snapshot) {
    var present = {}
    if (ready(snapshot)) {
        for (var i = 0; i < snapshot.devices.length; i++)
            present[snapshot.devices[i].name] = true
    }
    return (Array.isArray(attempted) ? attempted : []).filter(function (name) {
        return present[name] === true
    })
}

function translated(strings, key) {
    if (!strings)
        return key
    var value = strings[key]
    return value === undefined ? key : String(value)
}

// Unified drive list for the desktop widget: optional system root `/`
// followed by visible removable/internal drives filtered by mount state.
function combineDisks(rootDisk, disksSnapshot, ignoreText, showRoot, showUnmounted, strings) {
    var out = []
    if (showRoot !== false && rootDisk && Number(rootDisk.total) > 0) {
        out.push({
            name: "/",
            label: translated(strings, "disks.root"),
            uuid: "",
            fstype: "",
            size: Number(rootDisk.total),
            model: "",
            transport: "internal",
            mounted: true,
            mountpoint: "/",
            used: Number(rootDisk.used) || 0,
            free: Number(rootDisk.free) || 0,
            removable: false,
            internal: true,
            isRoot: true
        })
    }
    var list = visibleDevices(disksSnapshot, ignoreText)
    for (var i = 0; i < list.length; i++) {
        var dev = list[i]
        if (showUnmounted !== false || dev.mounted === true)
            out.push(dev)
    }
    return out
}

function driveIcon(device) {
    return (!device || device.isRoot) ? "storage" : "hard_drive"
}

function sampleDisks(strings) {
    return [
        {
            name: "/",
            label: translated(strings, "disks.root"),
            uuid: "",
            fstype: "",
            size: 512000000000,
            model: "",
            transport: "internal",
            mounted: true,
            mountpoint: "/",
            used: 210000000000,
            free: 302000000000,
            removable: false,
            internal: true,
            isRoot: true
        },
        {
            name: "/dev/sdb1",
            label: "Games",
            uuid: "sample-games",
            fstype: "ext4",
            size: 1024000000000,
            model: "",
            transport: "internal",
            mounted: true,
            mountpoint: "/mnt/games",
            used: 716800000000,
            free: 307200000000,
            removable: false,
            internal: true,
            isRoot: false
        },
        {
            name: "/dev/sdc1",
            label: "Backup USB",
            uuid: "sample-usb",
            fstype: "exfat",
            size: 128000000000,
            model: "",
            transport: "usb",
            mounted: false,
            mountpoint: "",
            used: null,
            free: null,
            removable: true,
            internal: false,
            isRoot: false
        }
    ]
}
