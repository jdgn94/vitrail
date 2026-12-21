// The resources element's plain logic, shared by the button, the popup and the
// network element that reads the same sampler: the face choice, the history
// ring, the unit formatting and the two-step kill. vitrail.resources gives
// numbers and codes, never words; the words are translated in QML. No QML type
// is touched, so tests/qml/tst_resources.qml feeds it plain objects.
.pragma library

// How many readings the ring keeps (about two minutes at the default interval).
var CAPACITY = 60
// The seconds between two readings: the range of `resourcesInterval`.
var INTERVAL_MIN = 1
var INTERVAL_MAX = 10
var INTERVAL_DEFAULT = 2
// What `resourcesBar` may hold, in the settings page's order.
var BAR_MODES = ["both", "cpu", "ram", "numbers"]
var BAR_STYLES = ["bars", "arcs"]
var POPUP_STYLES = ["graphs", "arcs"]
var UNITS = ["auto", "binary", "decimal"]
// The history's series: the sampler's snapshot feeds each one.
var SERIES = ["cpu", "cpuTemperature", "memory", "ramTemperature", "gpu", "gpuTemperature", "temperature", "disk", "rx", "tx"]
// Desktop widget metrics & defaults.
var WIDGET_METRICS = ["cpu", "memory", "gpu", "network", "disk"]
var DEFAULT_WIDGET_METRICS = ["cpu", "memory", "gpu", "network"]

function cleanWidgetMetrics(list) {
    var raw = toArray(list)
    var out = []
    for (var i = 0; i < raw.length; i++) {
        var item = typeof raw[i] === "string" ? raw[i].trim() : ""
        if (item !== "" && WIDGET_METRICS.indexOf(item) >= 0 && out.indexOf(item) < 0)
            out.push(item)
    }
    return out.length > 0 ? out : DEFAULT_WIDGET_METRICS.slice()
}

function toggleWidgetMetric(list, key) {
    var current = cleanWidgetMetrics(list)
    if (typeof key !== "string" || WIDGET_METRICS.indexOf(key) < 0)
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

function sampleSnapshot() {
    var memTotal = 16 * 1024 * 1024 * 1024
    var memUsed = Math.round(memTotal * 0.39)
    return {
        cpu: 28,
        temperature: 54,
        cpuTemperature: 54,
        memory: { used: memUsed, total: memTotal, percent: 39 },
        ramTemperature: 38,
        gpu: 34,
        gpuTemperature: 51,
        disk: { used: 295000000000, total: 500000000000, free: 205000000000, percent: 59 },
        network: { rx: 1420000000, tx: 380000000 },
        rate: { rx: 4200000, tx: 850000 },
        at: 1,
        top: [],
        hardware: {
            cpu: { name: "AMD Ryzen 7 7840U", cores: 8, threads: 16, freqGHz: 3.8 },
            memory: {
                total: memTotal,
                available: memTotal - memUsed,
                swapUsed: 0,
                swapTotal: 8 * 1024 * 1024 * 1024
            },
            gpu: {
                name: "Radeon 780M",
                driver: "amdgpu",
                vramUsed: 1503238553,
                vramTotal: 4294967296
            },
            network: { iface: "wlan0", kind: "wifi", speedMbps: 1200, ip: "192.168.1.42" }
        }
    }
}

function sampleHistory() {
    var count = 24
    var cpu = []
    var cpuTemperature = []
    var memory = []
    var ramTemperature = []
    var gpu = []
    var gpuTemperature = []
    var temperature = []
    var disk = []
    var rx = []
    var tx = []
    for (var i = 0; i < count; i++) {
        var t = (i / (count - 1)) * Math.PI * 2
        var c = Math.round(28 + Math.sin(t) * 8 + Math.cos(t * 2) * 3)
        var ct = Math.round(52 + Math.sin(t - 0.3) * 5)
        var m = Math.round(37 + Math.sin(t * 0.5 + 0.4) * 3)
        var rt = Math.round(37 + Math.sin(t * 0.5) * 1.5)
        var g = Math.round(32 + Math.cos(t * 1.5) * 9)
        var gt = Math.round(49 + Math.cos(t * 1.2) * 4)
        cpu.push(i === count - 1 ? 28 : c)
        cpuTemperature.push(i === count - 1 ? 54 : ct)
        memory.push(i === count - 1 ? 39 : m)
        ramTemperature.push(i === count - 1 ? 38 : rt)
        gpu.push(i === count - 1 ? 34 : g)
        gpuTemperature.push(i === count - 1 ? 51 : gt)
        temperature.push(i === count - 1 ? 54 : ct)
        disk.push(41)
        rx.push(i === count - 1 ? 4200000 : Math.round(2800000 + Math.sin(t * 1.4) * 1300000 + Math.cos(t * 2.5) * 400000))
        tx.push(i === count - 1 ? 850000 : Math.round(680000 + Math.cos(t * 1.6) * 260000))
    }
    return {
        cpu: cpu,
        cpuTemperature: cpuTemperature,
        memory: memory,
        ramTemperature: ramTemperature,
        gpu: gpu,
        gpuTemperature: gpuTemperature,
        temperature: temperature,
        disk: disk,
        rx: rx,
        tx: tx
    }
}

function number(value) {
    if (value === null || value === undefined || value === "" || typeof value === "boolean")
        return null
    var found = Number(value)
    return isFinite(found) ? found : null
}

// A list as a real array. A list that crossed a QML property boundary (a
// Repeater's modelData, an initial property) is a sequence wrapper:
// Array.isArray is false and it has no concat, so it is copied before use.
function toArray(value) {
    if (value === null || value === undefined || typeof value !== "object" || typeof value.length !== "number")
        return []
    var out = []
    for (var i = 0; i < value.length; i++)
        out.push(value[i])
    return out
}

// A snapshot the sampler could read: an object with the memory block.
function ready(snapshot) {
    return !!snapshot && !snapshot.error && !!snapshot.memory
}

// The seconds the settings page shows, clamped.
function interval(value) {
    var found = number(value)
    if (found === null)
        return INTERVAL_DEFAULT
    return Math.min(Math.max(Math.round(found), INTERVAL_MIN), INTERVAL_MAX)
}

// The sampler's timer, in milliseconds.
function intervalMs(value) {
    return interval(value) * 1000
}

function barMode(value) {
    return BAR_MODES.indexOf(value) >= 0 ? value : "both"
}

function barStyle(value) {
    return BAR_STYLES.indexOf(value) >= 0 ? value : "bars"
}

function popupStyle(value) {
    return POPUP_STYLES.indexOf(value) >= 0 ? value : "graphs"
}

function unitsMode(value) {
    return UNITS.indexOf(value) >= 0 ? value : "auto"
}

// What the button draws: `bars` (mini bars rather than numbers), and which of
// the two readings it carries.
function face(mode) {
    var chosen = barMode(mode)
    return { bars: chosen !== "numbers", cpu: chosen !== "ram", ram: chosen !== "cpu" }
}

// ---- the readings ----

// One reading of the machine as plain numbers; null is "this metric is
// missing" and is never turned into zero.
function reading(snapshot) {
    if (!ready(snapshot)) {
        return {
            cpu: null, cpuTemperature: null, memory: null, ramTemperature: null,
            gpu: null, gpuTemperature: null, temperature: null, disk: null, rx: null, tx: null
        }
    }
    var memory = snapshot.memory || ({})
    var disk = snapshot.disk || ({})
    var rate = snapshot.rate || ({})
    var cpuTemp = number(snapshot.cpuTemperature)
    if (cpuTemp === null)
        cpuTemp = number(snapshot.temperature)
    return {
        cpu: number(snapshot.cpu),
        cpuTemperature: cpuTemp,
        memory: number(memory.total) > 0 ? number(memory.percent) : null,
        ramTemperature: number(snapshot.ramTemperature),
        gpu: number(snapshot.gpu),
        gpuTemperature: number(snapshot.gpuTemperature),
        temperature: cpuTemp,
        // The graph shows the share that is still free.
        disk: number(disk.total) > 0 ? 100 * number(disk.free) / number(disk.total) : null,
        rx: number(rate.rx),
        tx: number(rate.tx)
    }
}

// ---- the history ring ----

function emptyHistory() {
    var history = {}
    for (var i = 0; i < SERIES.length; i++)
        history[SERIES[i]] = []
    return history
}

// A new history with the snapshot's reading appended and every series cut to
// `capacity`. A snapshot with an error adds nothing; the old history is kept.
// The input is never modified, so a binding on it fires.
function push(history, snapshot, capacity) {
    if (!ready(snapshot))
        return history
    var limit = capacity > 0 ? capacity : CAPACITY
    var now = reading(snapshot)
    var next = {}
    for (var i = 0; i < SERIES.length; i++) {
        var key = SERIES[i]
        var list = history && history[key] ? toArray(history[key]) : []
        list.push(now[key])
        next[key] = list.length > limit ? list.slice(list.length - limit) : list
    }
    return next
}

// The newest value of a series, or null.
function latest(history, key) {
    var list = history && history[key] ? toArray(history[key]) : []
    return list.length > 0 ? list[list.length - 1] : null
}

// Whether a series has at least one real reading.
function hasData(history, key) {
    var list = history && history[key] ? toArray(history[key]) : []
    for (var i = 0; i < list.length; i++) {
        if (list[i] !== null)
            return true
    }
    return false
}

// The axis of the network graph: both directions share it.
function networkCeiling(history) {
    return ceiling(toArray(history && history.rx).concat(toArray(history && history.tx)), 1024)
}

// The top of a graph's axis: a fixed 100 for percentages, and a round number
// above the biggest value for rates, so a quiet line never fills the graph.
function ceiling(values, floor) {
    var list = toArray(values)
    var biggest = 0
    for (var i = 0; i < list.length; i++) {
        if (list[i] !== null && list[i] > biggest)
            biggest = list[i]
    }
    var step = Math.max(floor || 1, 1)
    if (biggest <= step)
        return step
    var power = Math.pow(10, Math.floor(Math.log(biggest) / Math.LN10))
    var scaled = biggest / power
    var round = scaled <= 1 ? 1 : scaled <= 2 ? 2 : scaled <= 5 ? 5 : 10
    return round * power
}

// ---- units ----

var BINARY = ["B", "KiB", "MiB", "GiB", "TiB", "PiB"]
var DECIMAL = ["B", "kB", "MB", "GB", "TB", "PB"]

// Whether `kind` ("memory", "disk" or "network") counts in 1024s under `units`.
// "auto" follows the habit of each: memory in 1024s, disks and networks in 1000s.
function binary(units, kind) {
    var mode = unitsMode(units)
    return mode === "binary" || (mode === "auto" && kind === "memory")
}

// Bytes as a short text: 1536, "binary" -> "1.5 KiB".
function bytes(value, units, kind) {
    var found = number(value)
    if (found === null || found < 0)
        return "--"
    var base = binary(units, kind) ? 1024 : 1000
    var names = binary(units, kind) ? BINARY : DECIMAL
    var index = 0
    while (found >= base && index < names.length - 1) {
        found /= base
        index += 1
    }
    var text = index === 0 || found >= 10 ? String(Math.round(found)) : found.toFixed(1)
    return text + " " + names[index]
}

// A network speed: "1.2 MB/s".
function rate(value, units) {
    var text = bytes(value, units, "network")
    return text === "--" ? text : text + "/s"
}

function percent(value) {
    var found = number(value)
    return found === null ? "--" : Math.round(Math.max(0, Math.min(100, found))) + "%"
}

function temperature(value) {
    var found = number(value)
    return found === null ? "--" : Math.round(found) + " °C"
}

function tempShare(value) {
    var found = number(value)
    return found === null ? -1 : Math.max(0, Math.min(1, found / 100))
}

function percentShare(value) {
    var found = number(value)
    return found === null ? -1 : Math.max(0, Math.min(1, found / 100))
}

// "12 GB free of 500 GB".
function diskFree(disk, units, t) {
    if (!disk || !(number(disk.total) > 0))
        return "--"
    return t("bar.resources.disk.free").replace("%1", bytes(disk.free, units, "disk"))
                                       .replace("%2", bytes(disk.total, units, "disk"))
}

// "4.2 GB of 16 GB".
function memoryUsed(memory, units, t) {
    if (!memory || !(number(memory.total) > 0))
        return "--"
    return t("bar.resources.memory.used").replace("%1", bytes(memory.used, units, "memory"))
                                         .replace("%2", bytes(memory.total, units, "memory"))
}

// "↓ 1.2 MB/s  ↑ 80 kB/s"
function networkLine(snapshot, units) {
    var rates = snapshot && snapshot.rate ? snapshot.rate : null
    if (!rates)
        return "--"
    return "↓ " + rate(rates.rx, units) + "  ↑ " + rate(rates.tx, units)
}

// ---- hardware details ----

function hardware(snapshot) {
    return snapshot && snapshot.hardware ? snapshot.hardware : ({})
}

function cpuName(snapshot) {
    var cpu = hardware(snapshot).cpu
    return cpu && cpu.name ? String(cpu.name) : ""
}

function cpuSpecs(snapshot) {
    var cpu = hardware(snapshot).cpu
    if (!cpu)
        return ""
    var parts = []
    var cores = number(cpu.cores)
    var threads = number(cpu.threads)
    if (cores > 0 && threads > 0)
        parts.push(Math.round(cores) + "C/" + Math.round(threads) + "T")
    else if (cores > 0)
        parts.push(Math.round(cores) + "C")
    else if (threads > 0)
        parts.push(Math.round(threads) + "T")
    var freq = number(cpu.freqGHz)
    if (freq > 0)
        parts.push(freq.toFixed(1) + " GHz")
    return parts.join(" · ")
}

function gpuName(snapshot) {
    var gpu = hardware(snapshot).gpu
    return gpu && gpu.name ? String(gpu.name) : ""
}

function gpuSpecs(snapshot, units) {
    var gpu = hardware(snapshot).gpu
    if (!gpu)
        return ""
    var vramTotal = number(gpu.vramTotal)
    var vramUsed = number(gpu.vramUsed)
    if (vramTotal > 0 && vramUsed !== null && vramUsed >= 0)
        return bytes(vramUsed, units, "memory") + " / " + bytes(vramTotal, units, "memory") + " VRAM"
    if (vramTotal > 0)
        return bytes(vramTotal, units, "memory") + " VRAM"
    return gpu.driver ? String(gpu.driver) : ""
}

function memoryName(snapshot, units) {
    var mem = hardware(snapshot).memory || (snapshot ? snapshot.memory : null)
    var total = mem ? number(mem.total) : null
    return total > 0 ? bytes(total, units, "memory") + " RAM" : ""
}

function memorySpecs(snapshot, units, t) {
    var mem = hardware(snapshot).memory || (snapshot ? snapshot.memory : null)
    if (!mem)
        return ""
    var parts = []
    var available = number(mem.available)
    if (available === null && number(mem.total) > 0 && number(mem.used) !== null)
        available = Math.max(0, number(mem.total) - number(mem.used))
    if (available !== null && available >= 0)
        parts.push(t("bar.resources.memory.free").replace("%1", bytes(available, units, "memory")))
    var swapTotal = number(mem.swapTotal)
    var swapUsed = number(mem.swapUsed)
    if (swapTotal > 0) {
        if (swapUsed !== null && swapUsed > 0)
            parts.push("Swap " + bytes(swapUsed, units, "memory") + "/" + bytes(swapTotal, units, "memory"))
        else
            parts.push("Swap " + bytes(swapTotal, units, "memory"))
    }
    return parts.join(" · ")
}

function networkName(snapshot) {
    var net = hardware(snapshot).network
    if (!net)
        return ""
    var parts = []
    if (net.iface)
        parts.push(String(net.iface))
    if (net.kind === "wifi")
        parts.push("Wi-Fi")
    else if (net.kind === "ethernet")
        parts.push("Ethernet")
    return parts.join(" · ")
}

function networkSpecs(snapshot) {
    var net = hardware(snapshot).network
    if (!net)
        return ""
    var parts = []
    var speed = number(net.speedMbps)
    if (speed > 0) {
        if (speed >= 1000)
            parts.push((speed % 1000 === 0 ? String(speed / 1000) : (speed / 1000).toFixed(1)) + " Gbps")
        else
            parts.push(Math.round(speed) + " Mbps")
    }
    if (net.ip)
        parts.push(String(net.ip))
    return parts.join(" · ")
}

// ---- the top processes ----

// The list as plain objects (a model read through a Repeater is not an array).
function processes(snapshot) {
    var list = snapshot ? toArray(snapshot.top) : []
    return list.map(function (item) {
        return { pid: Number(item.pid), name: String(item.name), cpu: number(item.cpu),
                 memory: number(item.memory), percent: number(item.percent) }
    })
}

// The kill buttons' two steps, per process. idle: "End" sends SIGTERM and the
// row waits ("sent"). If it is still running, "Force quit" asks for a
// confirmation ("confirm"), and only that second click sends SIGKILL ("done").
// click(stage) returns the new stage and the signal to send ("term", "kill" or "").
function click(stage) {
    switch (stage) {
    case "sent": return { stage: "confirm", send: "" }
    case "confirm": return { stage: "done", send: "kill" }
    case "done": return { stage: "done", send: "" }
    default: return { stage: "sent", send: "term" }
    }
}

// Leaving the confirmation without killing: back to "sent".
function cancel(stage) {
    return stage === "confirm" ? "sent" : stage
}

// The stages that survive a new list: a process that is gone starts clean if
// its pid is ever reused.
function prune(stages, list) {
    var next = {}
    for (var i = 0; i < list.length; i++) {
        var key = String(list[i].pid)
        if (stages[key] !== undefined)
            next[key] = stages[key]
    }
    return next
}

// The label's translation key for a stage.
function killKey(stage) {
    return stage === "sent" ? "bar.resources.kill.force"
         : stage === "confirm" ? "bar.resources.kill.confirm"
         : "bar.resources.kill"
}

// The words for a refused kill; unknown codes get the generic line.
function killError(code) {
    var known = ["refused", "gone", "denied", "failed"]
    return "bar.resources.kill.error." + (known.indexOf(code) >= 0 ? code : "failed")
}
