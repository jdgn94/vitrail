import QtQuick
import QtTest
import "../../bar/kit"
import "../../bar/resources"
import "../../bar/widgets"
import "../../bar/resources/resources.js" as Resources

// The resources element: the face choice, the history ring, the unit
// formatting, the two-step kill, the button's states and the popup's calm
// lines for a metric that is missing.
TestCase {
    id: testCase

    name: "Resources"
    when: windowShown
    visible: true
    width: 520
    height: 900

    readonly property var strings: ({
        "bar.widget.resources": "Resources",
        "bar.resources.tooltip": "CPU %1 · RAM %2",
        "bar.resources.tooltip.temperature": "CPU %1 · RAM %2 · %3",
        "bar.resources.unreadable": "Cannot read the system's resources.",
        "bar.resources.disk.free": "%1 free of %2",
        "bar.resources.memory.used": "%1 of %2",
        "bar.resources.memory.free": "%1 free",
        "bar.resources.temperature.missing": "No temperature sensor was found on this machine.",
        "bar.resources.disk.missing": "The disk cannot be read.",
        "bar.resources.kill": "End",
        "bar.resources.kill.force": "Force quit",
        "bar.resources.kill.confirm": "Sure?",
        "bar.resources.kill.error.refused": "That process cannot be ended from here."
    })

    function t(key) {
        return strings[key] === undefined ? key : strings[key]
    }

    function snap(cpu, percent, rx, tx, temperature, cpuTemp, ramTemp, gpu, gpuTemp) {
        var temp = temperature === undefined ? 55 : temperature
        return {
            cpu: cpu, memory: { used: 4000000000, total: 16000000000, percent: percent },
            temperature: temp,
            cpuTemperature: cpuTemp === undefined ? temp : cpuTemp,
            ramTemperature: ramTemp === undefined ? 38 : ramTemp,
            gpu: gpu === undefined ? 40 : gpu,
            gpuTemperature: gpuTemp === undefined ? 52 : gpuTemp,
            disk: { used: 300, total: 1000, free: 700, percent: 30 },
            network: { rx: 1, tx: 1 }, rate: rx === null ? null : { rx: rx, tx: tx }, at: 1, top: []
        }
    }

    function readArcText(panel, arcName) {
        var arc = find(panel, arcName)
        if (!arc)
            return undefined
        if (arc.text !== undefined)
            return arc.text
        if (arc.valueText !== undefined)
            return arc.valueText
        var valueChild = find(arc, "value")
        if (valueChild && valueChild.text !== undefined)
            return valueChild.text
        var namedChild = find(panel, arcName + "Text")
        if (namedChild && namedChild.text !== undefined)
            return namedChild.text
        return undefined
    }

    function find(item, name) {
        if (item.objectName === name)
            return item
        for (var i = 0; i < item.children.length; i++) {
            var found = find(item.children[i], name)
            if (found)
                return found
        }
        return null
    }

    function findAll(item, name, into) {
        if (item.objectName === name)
            into.push(item)
        for (var i = 0; i < item.children.length; i++)
            findAll(item.children[i], name, into)
        return into
    }

    VitrailPalette {
        id: palette
    }

    function initTestCase() {
        VitrailTokens.configure(palette, true, "glass", ({}))
    }

    Component {
        id: buttonComponent

        ResourcesButton {
            strings: testCase.strings
        }
    }

    Component {
        id: panelComponent

        ResourcesPanel {
            width: 380
            strings: testCase.strings
        }
    }

    SignalSpy {
        id: killSpy

        signalName: "killRequested"
    }

    // ---- the face ----

    function test_the_face_follows_the_bar_option() {
        compare(Resources.face("both"), { bars: true, cpu: true, ram: true })
        compare(Resources.face("cpu"), { bars: true, cpu: true, ram: false })
        compare(Resources.face("ram"), { bars: true, cpu: false, ram: true })
        compare(Resources.face("numbers"), { bars: false, cpu: true, ram: true })
        compare(Resources.face("nonsense"), Resources.face("both"))
        compare(Resources.face(undefined), Resources.face("both"))
    }

    function test_the_interval_is_clamped_to_one_to_ten_seconds() {
        compare(Resources.interval(2), 2)
        compare(Resources.interval(0), 1)
        compare(Resources.interval(99), 10)
        compare(Resources.interval("abc"), 2)
        compare(Resources.interval(undefined), 2)
        compare(Resources.intervalMs(3), 3000)
    }

    // ---- the ring ----

    function test_the_history_ring_appends_and_stays_bounded() {
        var history = Resources.emptyHistory()
        for (var i = 0; i < 5; i++)
            history = Resources.push(history, snap(i * 10, 40, 100 * i, 10 * i), 3)
        compare(history.cpu, [20, 30, 40])
        compare(history.rx, [200, 300, 400])
        compare(history.tx.length, 3)
        compare(history.memory, [40, 40, 40])
        compare(history.disk[0], 70)
    }

    function test_the_ring_never_changes_the_history_it_was_given() {
        var before = Resources.emptyHistory()
        var after = Resources.push(before, snap(10, 40, 1, 1), 60)
        compare(before.cpu.length, 0)
        compare(after.cpu.length, 1)
    }

    function test_a_missing_reading_is_a_gap_not_a_zero() {
        var history = Resources.push(Resources.emptyHistory(), snap(null, 40, null, null, null), 60)
        compare(history.cpu, [null])
        compare(history.temperature, [null])
        compare(history.rx, [null])
        verify(!Resources.hasData(history, "temperature"))
        verify(Resources.hasData(history, "memory"))
    }

    function test_a_failed_snapshot_adds_nothing() {
        var history = Resources.push(Resources.emptyHistory(), snap(10, 40, 1, 1), 60)
        compare(Resources.push(history, { error: "unreadable" }, 60), history)
        compare(Resources.push(history, {}, 60), history)
    }

    function test_the_graph_axis_grows_in_round_steps() {
        compare(Resources.ceiling([null, 0], 1024), 1024)
        compare(Resources.ceiling([1500, 300], 1024), 2000)
        compare(Resources.ceiling([4200000], 1024), 5000000)
        compare(Resources.ceiling([9000000], 1024), 10000000)
    }

    // ---- the units ----

    function test_auto_counts_memory_in_binary_and_the_rest_in_decimal() {
        compare(Resources.bytes(1536, "auto", "memory"), "1.5 KiB")
        compare(Resources.bytes(1500, "auto", "disk"), "1.5 kB")
        compare(Resources.bytes(1500000, "auto", "network"), "1.5 MB")
    }

    function test_binary_and_decimal_are_forced_everywhere() {
        compare(Resources.bytes(1048576, "binary", "disk"), "1.0 MiB")
        compare(Resources.bytes(1000000, "decimal", "memory"), "1.0 MB")
        compare(Resources.bytes(512, "decimal", "memory"), "512 B")
        compare(Resources.bytes(25000000000, "decimal", "disk"), "25 GB")
    }

    function test_unreadable_numbers_read_as_absent() {
        compare(Resources.bytes(null, "auto", "memory"), "--")
        compare(Resources.bytes(-1, "auto", "memory"), "--")
        compare(Resources.percent(undefined), "--")
        compare(Resources.temperature(null), "--")
        compare(Resources.rate(null, "auto"), "--")
        compare(Resources.percent(42.6), "43%")
        compare(Resources.percent(140), "100%")
        compare(Resources.temperature(54.6), "55 °C")
        compare(Resources.rate(2000000, "decimal"), "2.0 MB/s")
    }

    function test_the_lines_use_the_translated_frames() {
        compare(Resources.diskFree({ total: 1000000000, free: 250000000 }, "decimal", t), "250 MB free of 1.0 GB")
        compare(Resources.diskFree({ total: 0, free: 0 }, "auto", t), "--")
        compare(Resources.memoryUsed({ used: 1048576, total: 2097152 }, "binary", t), "1.0 MiB of 2.0 MiB")
        compare(Resources.networkLine({ rate: { rx: 1500, tx: 500 } }, "decimal"), "↓ 1.5 kB/s  ↑ 500 B/s")
        compare(Resources.networkLine({ rate: null }, "decimal"), "--")
    }

    // ---- the kill steps ----

    function test_terminate_on_the_first_click_and_kill_only_after_a_confirmation() {
        var step = Resources.click("")
        compare(step, { stage: "sent", send: "term" })
        step = Resources.click(step.stage)
        compare(step, { stage: "confirm", send: "" })
        step = Resources.click(step.stage)
        compare(step, { stage: "done", send: "kill" })
        compare(Resources.click("done"), { stage: "done", send: "" })
    }

    function test_cancelling_the_confirmation_goes_back_without_a_signal() {
        compare(Resources.cancel("confirm"), "sent")
        compare(Resources.cancel("sent"), "sent")
    }

    function test_stages_of_vanished_processes_are_dropped() {
        var kept = Resources.prune({ "10": "sent", "11": "done" }, [{ pid: 11 }, { pid: 12 }])
        compare(kept, { "11": "done" })
    }

    // ---- the button ----

    function test_the_button_shows_two_bars_by_default() {
        var button = createTemporaryObject(buttonComponent, testCase, { snapshot: snap(30, 50, 10, 10) })
        verify(button.active)
        tryVerify(function () { return find(button, "cpuBar") !== null })
        verify(find(button, "cpuBar").visible)
        verify(find(button, "ramBar").visible)
        verify(!find(button, "cpuNumber").visible)
        compare(find(button, "cpuBar").value, 0.3)
        compare(find(button, "ramBar").value, 0.5)
    }

    function test_cpu_only_hides_the_ram_bar() {
        var button = createTemporaryObject(buttonComponent, testCase, { snapshot: snap(30, 50, 10, 10), barMode: "cpu" })
        tryVerify(function () { return find(button, "cpuBar") !== null })
        verify(find(button, "cpuBar").visible)
        verify(!find(button, "ramBar").visible)
    }

    function test_numbers_replace_the_bars() {
        var button = createTemporaryObject(buttonComponent, testCase, { snapshot: snap(30, 50, 10, 10), barMode: "numbers" })
        tryVerify(function () { return find(button, "cpuNumber") !== null })
        verify(!find(button, "cpuBar").visible)
        verify(find(button, "cpuNumber").visible)
        compare(find(button, "cpuNumber").text, "30%")
        compare(find(button, "ramNumber").text, "50%")
    }

    function test_the_tooltip_carries_cpu_ram_and_temperature_then_disk_and_network() {
        var button = createTemporaryObject(buttonComponent, testCase, { snapshot: snap(30, 50, 1500000, 500000), units: "decimal" })
        compare(button.tooltip, "CPU 30% · RAM 50% · 55 °C")
        compare(button.tooltipDetail, "700 B free of 1.0 kB · ↓ 1.5 MB/s  ↑ 500 kB/s")
    }

    function test_a_machine_without_a_thermal_zone_drops_the_temperature() {
        var button = createTemporaryObject(buttonComponent, testCase, { snapshot: snap(30, 50, null, null, null) })
        compare(button.tooltip, "CPU 30% · RAM 50%")
        compare(button.tooltipDetail, "700 B free of 1.0 kB")
    }

    function test_the_first_tick_shows_an_empty_cpu_track_not_zero() {
        var button = createTemporaryObject(buttonComponent, testCase, { snapshot: snap(null, 50, null, null) })
        tryVerify(function () { return find(button, "cpuBar") !== null })
        compare(find(button, "cpuBar").value, -1)
        compare(button.cpuText, "--")
    }

    function test_an_unread_snapshot_says_so_and_stays_in_the_bar() {
        var button = createTemporaryObject(buttonComponent, testCase, { snapshot: { error: "unreadable" } })
        verify(button.active)
        compare(button.tooltip, "Resources")
        compare(button.tooltipDetail, "Cannot read the system's resources.")
    }

    function test_bar_style_switches_between_bars_and_arcs_with_percentage() {
        compare(Resources.barStyle("bars"), "bars")
        compare(Resources.barStyle("arcs"), "arcs")
        compare(Resources.barStyle("bogus"), "bars")
        compare(Resources.popupStyle("graphs"), "graphs")
        compare(Resources.popupStyle("arcs"), "arcs")
        compare(Resources.popupStyle("bogus"), "graphs")

        var button = createTemporaryObject(buttonComponent, testCase, {
            barStyle: "arcs",
            barMode: "both",
            snapshot: snap(30, 50, 10, 10)
        })
        verify(button !== null)
        tryVerify(function () { return find(button, "cpuArc") !== null })
        verify(find(button, "cpuArc").visible)
        verify(find(button, "ramArc").visible)
        verify(!find(button, "cpuBar").visible)
        compare(find(button, "cpuArcText").text, "30%")
        compare(find(button, "ramArcText").text, "50%")

        button.barMode = "cpu"
        verify(find(button, "cpuArc").visible)
        verify(!find(button, "ramArc").visible)
    }

    // ---- the popup ----

    function test_the_popup_has_a_graph_per_metric_and_a_row_per_process() {
        var data = snap(30, 50, 100, 100)
        data.top = [{ pid: 10, name: "a", cpu: 5, memory: 1000, percent: 1 },
                    { pid: 11, name: "b", cpu: null, memory: 500, percent: 1 }]
        var history = Resources.push(Resources.emptyHistory(), data, 60)
        var panel = createTemporaryObject(panelComponent, testCase, { snapshot: data, history: history })
        compare(findAll(panel, "processRow", []).length, 2)
        verify(find(panel, "diskGraph") === null)

        var cpuGraph = find(panel, "cpuGraph")
        var memoryGraph = find(panel, "memoryGraph")
        var gpuGraph = find(panel, "gpuGraph")
        verify(cpuGraph !== null && cpuGraph.hasData)
        verify(memoryGraph !== null && memoryGraph.hasData)
        verify(gpuGraph !== null && gpuGraph.hasData)
        verify(cpuGraph.second !== null)
        verify(memoryGraph.second !== null)
        verify(gpuGraph.second !== null)
        verify(cpuGraph.tone !== cpuGraph.secondTone)
        verify(memoryGraph.tone !== memoryGraph.secondTone)
        verify(gpuGraph.tone !== gpuGraph.secondTone)
        verify(find(panel, "networkGraph").hasData)
    }

    function test_a_missing_metric_gets_one_calm_line() {
        var data = snap(30, 50, null, null, null, null, null, null, null)
        var history = Resources.push(Resources.emptyHistory(), data, 60)
        var panel = createTemporaryObject(panelComponent, testCase, { snapshot: data, history: history })
        verify(find(panel, "diskGraph") === null)
        var gpu = find(panel, "gpuGraph")
        verify(gpu !== null)
        verify(!gpu.hasData)
        verify(find(gpu, "missing").visible)
        verify(!find(gpu, "graph").visible)
        verify(!find(find(panel, "cpuGraph"), "missing").visible)
    }

    function test_popup_arcs_mode_shows_two_arcs_per_category_without_disk() {
        var data = snap(35, 62, 100, 100, 54, 54, 39, 48, 58)
        var history = Resources.push(Resources.emptyHistory(), data, 60)
        var panel = createTemporaryObject(panelComponent, testCase, {
            popupStyle: "arcs",
            snapshot: data,
            history: history
        })
        verify(panel !== null)
        verify(find(panel, "diskGraph") === null)
        verify(!find(panel, "cpuGraph").visible)

        verify(find(panel, "cpuUsageArc").visible)
        verify(find(panel, "cpuTempArc").visible)
        compare(readArcText(panel, "cpuUsageArc"), "35%")
        compare(readArcText(panel, "cpuTempArc"), "54 °C")

        verify(find(panel, "memoryUsageArc").visible)
        verify(find(panel, "memoryTempArc").visible)
        compare(readArcText(panel, "memoryUsageArc"), "62%")
        compare(readArcText(panel, "memoryTempArc"), "39 °C")

        verify(find(panel, "gpuUsageArc").visible)
        verify(find(panel, "gpuTempArc").visible)
        compare(readArcText(panel, "gpuUsageArc"), "48%")
        compare(readArcText(panel, "gpuTempArc"), "58 °C")
    }

    function test_graphs_mosaic_tiles_have_equal_square_dimensions_and_arcs_fill_space() {
        var data = snap(35, 62, 100, 100, 54, 54, 39, 48, 58)
        var history = Resources.push(Resources.emptyHistory(), data, 60)
        var panel = createTemporaryObject(panelComponent, testCase, {
            popupStyle: "graphs",
            snapshot: data,
            history: history
        })
        verify(panel !== null)
        waitForRendering(panel)

        var grid = find(panel, "resourcesGraphGrid")
        verify(grid !== null)
        compare(grid.columns, 2)

        var tiles = [
            find(panel, "cpuGraph").parent,
            find(panel, "memoryGraph").parent,
            find(panel, "gpuGraph").parent,
            find(panel, "networkGraph").parent
        ]
        var w0 = tiles[0].width
        var h0 = tiles[0].height
        verify(w0 > 0)
        compare(w0, h0)
        for (var i = 1; i < tiles.length; i++) {
            compare(tiles[i].width, w0)
            compare(tiles[i].height, h0)
        }

        panel.popupStyle = "arcs"
        waitForRendering(panel)

        var arcGrid = find(panel, "resourcesArcGrid")
        verify(arcGrid !== null)
        verify(arcGrid.visible)
        compare(arcGrid.columns, 2)

        var arcTiles = [
            find(panel, "cpuUsageArc").parent.parent.parent,
            find(panel, "memoryUsageArc").parent.parent.parent,
            find(panel, "gpuUsageArc").parent.parent.parent,
            find(panel, "networkRxArc").parent.parent.parent
        ]
        for (var j = 0; j < arcTiles.length; j++) {
            compare(arcTiles[j].width, w0)
            compare(arcTiles[j].height, h0)
        }

        verify(find(panel, "networkRxArc").visible)
        verify(find(panel, "networkTxArc").visible)
        compare(readArcText(panel, "networkRxArc"), "↓ 100 B/s")
        compare(readArcText(panel, "networkTxArc"), "↑ 100 B/s")

        var cpuUsageRing = find(find(panel, "cpuUsageArc"), "ring")
        var cpuTempRing = find(find(panel, "cpuTempArc"), "ring")
        verify(cpuUsageRing !== null)
        verify(cpuTempRing !== null)
        verify(cpuUsageRing.width >= 96)
        verify(cpuUsageRing.height >= 96)
        verify(cpuTempRing.width >= 56)
        verify(cpuTempRing.height >= 56)
        verify(cpuTempRing.width < cpuUsageRing.width)

        var cpuUsageValue = find(find(panel, "cpuUsageArc"), "value")
        var cpuTempValue = find(find(panel, "cpuTempArc"), "value")
        verify(cpuUsageValue !== null)
        verify(cpuTempValue !== null)
        verify(!Qt.colorEqual(cpuUsageValue.color, cpuTempValue.color))
        verify(Qt.colorEqual(cpuUsageValue.color, VitrailTokens.color("primary")))
        verify(Qt.colorEqual(cpuTempValue.color, VitrailTokens.color("warning")))

        var usagePos = cpuUsageValue.mapToItem(cpuTempRing, 0, 0)
        var tempPos = cpuTempValue.mapToItem(cpuTempRing, 0, 0)
        verify(usagePos.x >= cpuTempRing.strokeWidth)
        verify(usagePos.x + cpuUsageValue.width <= cpuTempRing.width - cpuTempRing.strokeWidth)
        verify(usagePos.y >= cpuTempRing.strokeWidth)
        verify(usagePos.y + cpuUsageValue.height <= cpuTempRing.height - cpuTempRing.strokeWidth)
        verify(tempPos.x >= cpuTempRing.strokeWidth)
        verify(tempPos.x + cpuTempValue.width <= cpuTempRing.width - cpuTempRing.strokeWidth)
        verify(tempPos.y >= cpuTempRing.strokeWidth)
        verify(tempPos.y + cpuTempValue.height <= cpuTempRing.height - cpuTempRing.strokeWidth)
        verify(usagePos.y + cpuUsageValue.height <= tempPos.y)
    }

    function test_an_unread_snapshot_shows_one_line_instead_of_the_graphs() {
        var panel = createTemporaryObject(panelComponent, testCase, { snapshot: { error: "unreadable" } })
        verify(find(panel, "unavailable").visible)
        verify(!find(panel, "cpuGraph").visible)
    }

    function test_end_sends_terminate_then_force_quit_asks_before_it_kills() {
        var data = snap(30, 50, 1, 1)
        data.top = [{ pid: 10, name: "busy", cpu: 90, memory: 1000, percent: 1 }]
        var panel = createTemporaryObject(panelComponent, testCase, { snapshot: data })
        killSpy.target = panel
        killSpy.clear()
        var row = findAll(panel, "processRow", [])[0]
        var kill = find(row, "kill")
        compare(kill.text, "End")
        kill.clicked()
        compare(killSpy.count, 1)
        compare(killSpy.signalArguments[0][0], 10)
        compare(killSpy.signalArguments[0][1], false)
        tryCompare(kill, "text", "Force quit")
        kill.clicked()
        compare(killSpy.count, 1, "the confirmation sends nothing")
        tryCompare(kill, "text", "Sure?")
        kill.clicked()
        compare(killSpy.count, 2)
        compare(killSpy.signalArguments[1][0], 10)
        compare(killSpy.signalArguments[1][1], true)
    }

    function test_cancel_leaves_the_confirmation_without_a_signal() {
        var data = snap(30, 50, 1, 1)
        data.top = [{ pid: 10, name: "busy", cpu: 90, memory: 1000, percent: 1 }]
        var panel = createTemporaryObject(panelComponent, testCase, { snapshot: data })
        killSpy.target = panel
        killSpy.clear()
        var row = findAll(panel, "processRow", [])[0]
        find(row, "kill").clicked()
        find(row, "kill").clicked()
        tryVerify(function () { return find(row, "cancel").visible })
        find(row, "cancel").clicked()
        tryCompare(find(row, "kill"), "text", "Force quit")
        compare(killSpy.count, 1)
    }

    function test_a_refused_kill_is_said_in_words() {
        var panel = createTemporaryObject(panelComponent, testCase,
                                          { snapshot: snap(30, 50, 1, 1), killResult: { error: "refused", pid: 1 } })
        compare(find(panel, "killError").text, "That process cannot be ended from here.")
        verify(find(panel, "killError").visible)
    }

    function test_the_rows_survive_a_new_tick() {
        var first = snap(30, 50, 1, 1)
        first.top = [{ pid: 10, name: "busy", cpu: 90, memory: 1000, percent: 1 }]
        var panel = createTemporaryObject(panelComponent, testCase, { snapshot: first })
        var row = findAll(panel, "processRow", [])[0]
        var second = snap(31, 50, 1, 1)
        second.top = [{ pid: 10, name: "busy", cpu: 80, memory: 1000, percent: 1 }]
        panel.snapshot = second
        compare(findAll(panel, "processRow", [])[0], row)
        compare(find(row, "cpu").text, "80%")
    }

    function test_hardware_formatters_handle_populated_and_missing_fields() {
        var sample = {
            memory: { used: 8589934592, total: 68719476736, percent: 12.5 },
            hardware: {
                cpu: { name: "AMD Ryzen 7 8700G", cores: 8, threads: 16, freqGHz: 5.2 },
                memory: {
                    total: 68719476736,
                    available: 60129542144,
                    cached: 4294967296,
                    swapUsed: 0,
                    swapTotal: 17179869184
                },
                gpu: {
                    name: "Radeon RX 9050 / 9060 XT",
                    driver: "amdgpu",
                    vramUsed: 1073741824,
                    vramTotal: 17179869184
                },
                network: { iface: "eno1", kind: "ethernet", speedMbps: 1000, ip: "192.168.1.192" }
            }
        }
        compare(Resources.cpuName(sample), "AMD Ryzen 7 8700G")
        compare(Resources.cpuSpecs(sample), "8C/16T · 5.2 GHz")
        compare(Resources.memoryName(sample, "auto"), "64 GiB RAM")
        compare(Resources.memorySpecs(sample, "auto", t), "56 GiB free · Swap 16 GiB")
        compare(Resources.gpuName(sample), "Radeon RX 9050 / 9060 XT")
        compare(Resources.gpuSpecs(sample, "auto"), "1.0 GiB / 16 GiB VRAM")
        compare(Resources.networkName(sample), "eno1 · Ethernet")
        compare(Resources.networkSpecs(sample), "1 Gbps · 192.168.1.192")

        var partial = {
            hardware: {
                cpu: { name: "", cores: 4, threads: null, freqGHz: null },
                memory: { total: 8589934592, available: 4294967296, swapUsed: 1073741824, swapTotal: 2147483648 },
                gpu: { name: null, driver: "xe", vramUsed: null, vramTotal: null },
                network: { iface: "wlan0", kind: "wifi", speedMbps: 866, ip: "10.0.0.5" }
            }
        }
        compare(Resources.cpuName(partial), "")
        compare(Resources.cpuSpecs(partial), "4C")
        compare(Resources.memorySpecs(partial, "binary", t), "4.0 GiB free · Swap 1.0 GiB/2.0 GiB")
        compare(Resources.gpuName(partial), "")
        compare(Resources.gpuSpecs(partial, "auto"), "xe")
        compare(Resources.networkName(partial), "wlan0 · Wi-Fi")
        compare(Resources.networkSpecs(partial), "866 Mbps · 10.0.0.5")

        compare(Resources.hardware(null), ({}))
        compare(Resources.cpuName({}), "")
        compare(Resources.cpuSpecs({}), "")
        compare(Resources.gpuName({}), "")
        compare(Resources.gpuSpecs({}, "auto"), "")
        compare(Resources.memoryName({}, "auto"), "")
        compare(Resources.memorySpecs({}, "auto", t), "")
        compare(Resources.networkName({}), "")
        compare(Resources.networkSpecs({}), "")
    }

    function test_hardware_name_and_specs_render_without_overlap_in_graphs_and_arcs() {
        var data = snap(35, 62, 1000, 500, 54, 54, 39, 48, 58)
        data.hardware = {
            cpu: { name: "AMD Ryzen 7 8700G", cores: 8, threads: 16, freqGHz: 5.2 },
            memory: {
                total: 68719476736,
                available: 60129542144,
                cached: 4294967296,
                swapUsed: 0,
                swapTotal: 17179869184
            },
            gpu: {
                name: "Radeon RX 9050 / 9060 XT",
                driver: "amdgpu",
                vramUsed: 1073741824,
                vramTotal: 17179869184
            },
            network: { iface: "eno1", kind: "ethernet", speedMbps: 1000, ip: "192.168.1.192" }
        }
        var history = Resources.push(Resources.emptyHistory(), data, 60)
        var panel = createTemporaryObject(panelComponent, testCase, {
            popupStyle: "graphs",
            snapshot: data,
            history: history
        })
        verify(panel !== null)
        waitForRendering(panel)

        var graphs = [
            { id: "cpuGraph", name: "AMD Ryzen 7 8700G", specs: "8C/16T · 5.2 GHz" },
            { id: "memoryGraph", name: "64 GiB RAM", specs: "56 GiB free · Swap 16 GiB" },
            { id: "gpuGraph", name: "Radeon RX 9050 / 9060 XT", specs: "1.0 GiB / 16 GiB VRAM" },
            { id: "networkGraph", name: "eno1 · Ethernet", specs: "1 Gbps · 192.168.1.192" }
        ]
        var w0 = find(panel, "cpuGraph").parent.width
        var h0 = find(panel, "cpuGraph").parent.height
        compare(w0, h0)
        for (var i = 0; i < graphs.length; i++) {
            var g = find(panel, graphs[i].id)
            verify(g !== null)
            compare(g.parent.width, w0)
            compare(g.parent.height, h0)
            var nameItem = find(g, "hardwareName")
            var specsItem = find(g, "hardwareSpecs")
            var valueItem = find(g, "value")
            var sparkItem = find(g, "graph")
            verify(nameItem !== null && nameItem.visible)
            verify(specsItem !== null && specsItem.visible)
            compare(nameItem.text, graphs[i].name)
            compare(specsItem.text, graphs[i].specs)
            var specsBottom = specsItem.mapToItem(g, 0, specsItem.height).y
            var valueTop = valueItem.mapToItem(g, 0, 0).y
            var sparkBottom = sparkItem.mapToItem(g, 0, sparkItem.height).y
            verify(specsBottom <= valueTop)
            verify(sparkBottom <= g.height + 1)
        }

        panel.popupStyle = "arcs"
        waitForRendering(panel)

        var arcGrid = find(panel, "resourcesArcGrid")
        var names = findAll(arcGrid, "hardwareName", [])
        var specs = findAll(arcGrid, "hardwareSpecs", [])
        compare(names.length, 4)
        compare(specs.length, 4)
        for (var j = 0; j < 4; j++) {
            verify(names[j].visible)
            verify(specs[j].visible)
            compare(names[j].text, graphs[j].name)
            compare(specs[j].text, graphs[j].specs)
        }

        var cpuTile = find(panel, "cpuUsageArc").parent.parent.parent
        compare(cpuTile.width, w0)
        compare(cpuTile.height, h0)
        var cpuUsageRing = find(find(panel, "cpuUsageArc"), "ring")
        var cpuStage = find(panel, "cpuUsageArc").parent
        verify(cpuUsageRing.width >= 96)
        verify(cpuUsageRing.height <= cpuStage.height + 1)
        var stageBottom = cpuStage.mapToItem(cpuTile, 0, cpuStage.height).y
        var nameTop = names[0].mapToItem(cpuTile, 0, 0).y
        verify(stageBottom <= nameTop)
    }

    Component {
        id: dashboardResourcesComponent

        DashboardResources {
            strings: testCase.strings
        }
    }

    function test_widget_metrics_and_samples() {
        compare(Resources.WIDGET_METRICS, ["cpu", "memory", "gpu", "network", "disk"])
        compare(Resources.DEFAULT_WIDGET_METRICS, ["cpu", "memory", "gpu", "network"])
        compare(Resources.cleanWidgetMetrics(null), ["cpu", "memory", "gpu", "network"])
        compare(Resources.cleanWidgetMetrics([]), ["cpu", "memory", "gpu", "network"])
        compare(Resources.cleanWidgetMetrics(["bogus"]), ["cpu", "memory", "gpu", "network"])
        compare(Resources.cleanWidgetMetrics(["gpu", "cpu", "gpu", "disk", "nope"]), ["gpu", "cpu", "disk"])

        var sample = Resources.sampleSnapshot()
        verify(Resources.ready(sample))
        verify(sample.cpu > 0)
        verify(sample.cpuTemperature > 0)
        verify(sample.memory && sample.memory.total > 0 && sample.memory.percent > 0)
        verify(sample.ramTemperature > 0)
        verify(sample.gpu > 0)
        verify(sample.gpuTemperature > 0)
        verify(sample.disk && sample.disk.total > 0 && sample.disk.free > 0)
        verify(sample.network && sample.rate && sample.rate.rx > 0 && sample.rate.tx > 0)
        verify(sample.hardware && sample.hardware.cpu && sample.hardware.cpu.name !== "")
        verify(sample.hardware.memory && sample.hardware.memory.total > 0)
        verify(sample.hardware.gpu && sample.hardware.gpu.name !== "")
        verify(sample.hardware.network && sample.hardware.network.iface !== "")

        var hist = Resources.sampleHistory()
        for (var i = 0; i < Resources.SERIES.length; i++) {
            var key = Resources.SERIES[i]
            verify(Array.isArray(hist[key]), key)
            compare(hist[key].length, 24, key)
            verify(Resources.hasData(hist, key), key)
        }
    }

    function test_dashboard_resources_four_styles_and_options() {
        var widget = createTemporaryObject(dashboardResourcesComponent, testCase, {
            previewSample: true,
            framed: true
        })
        verify(widget !== null)
        waitForRendering(widget)

        // Default desktop style is mosaic with sample preview
        compare(widget.effectiveStyle, "mosaic")
        verify(widget.usingSample)
        verify(widget.hasResources)
        compare(widget.implicitWidth, 360)
        verify(find(widget, "resourcesMosaicStyle").visible)
        verify(!find(widget, "resourcesArcsStyle").visible)
        verify(!find(widget, "resourcesBarsStyle").visible)
        verify(!find(widget, "resourcesPillsStyle").visible)

        var mosaicCpu = find(widget, "mosaicGraph_cpu")
        verify(mosaicCpu !== null && mosaicCpu.hasData)
        verify(find(mosaicCpu, "hardwareName").visible)
        verify(find(widget, "mosaicGraph_disk") === null)

        // Filtering metrics updates mosaic tiles and toggles disk in
        widget.metricsFilter = ["cpu", "disk"]
        waitForRendering(widget)
        verify(find(widget, "mosaicGraph_cpu") !== null)
        verify(find(widget, "mosaicGraph_disk") !== null)
        verify(find(widget, "mosaicGraph_memory") === null)

        // Toggle showHardware off hides hardware lines
        widget.showHardware = false
        waitForRendering(widget)
        verify(!find(find(widget, "mosaicGraph_cpu"), "hardwareName").visible)

        // Switch to arcs style (dual rings for cpu, single ring for disk)
        widget.showHardware = true
        widget.variant = "arcs"
        waitForRendering(widget)
        compare(widget.effectiveStyle, "arcs")
        verify(find(widget, "resourcesArcsStyle").visible)
        verify(find(widget, "arcsOuter_cpu").visible)
        verify(find(widget, "arcsInner_cpu").visible)
        verify(find(widget, "arcsOuter_disk").visible)
        verify(!find(widget, "arcsInner_disk").visible)

        // Switch to bars style (legacy "full" also maps to bars when framed)
        widget.variant = "full"
        waitForRendering(widget)
        compare(widget.effectiveStyle, "bars")
        verify(find(widget, "resourcesBarsStyle").visible)
        compare(widget.implicitWidth, 320)
        verify(find(widget, "dashboardValue_cpu").visible)
        verify(find(widget, "dashboardValue_disk").visible)

        // Switch to pills style (legacy "compact" also maps to pills when framed)
        widget.variant = "compact"
        waitForRendering(widget)
        compare(widget.effectiveStyle, "pills")
        verify(find(widget, "resourcesPillsStyle").visible)
        compare(widget.implicitWidth, 340)

        // Legacy dashboard mode when framed is false
        widget.framed = false
        widget.variant = ""
        widget.previewSample = false
        widget.readings = ({})
        waitForRendering(widget)
        compare(widget.effectiveStyle, "legacy")
        verify(find(widget, "dashboardPerformanceEmpty").visible)
    }
}
