import QtQuick
import QtTest
import "../../bar/layouts.js" as Layouts

// The bar's layout document (bar.ini `barLayout`): which elements its groups
// draw, in which order, per monitor, the density and fullscreen switches, the
// chips that share one pill and the dividers. An empty document is today's
// bar.
TestCase {
    name: "Layouts"

    readonly property var startIds: ["launcher", "workspaces", "notifications"]
    // Today's bar after the connection elements were folded into their chip.
    readonly property var endIds: ["capture", "recording", "tray", "@connections",
                                   "battery", "volume", "updates", "disks", "containers", "peripherals", "brightness", "resources", "netusage", "health", "privacy", "weather", "market", "downloads", "pomodoro", "notes", "dnd", "caffeine", "clipboardbar", "colorpicker", "modes",
                                   "keyboard", "power"]
    readonly property var connectionIds: ["network", "bluetooth", "vpn", "profile"]

    function test_the_empty_document_is_todays_bar() {
        var doc = Layouts.sanitize("")
        compare(doc.order.start, startIds)
        compare(doc.order.center, ["title", "media", "clock"])
        compare(doc.order.end, endIds)
        compare(doc.hidden, ["capture", "volume", "updates", "disks", "containers", "peripherals", "brightness", "resources", "netusage", "health", "privacy", "weather", "market", "downloads", "pomodoro", "notes", "dnd", "caffeine", "clipboardbar", "colorpicker", "modes"])
        compare(doc.chips.connections.members, connectionIds)
        compare(doc.density, "comfortable")
        compare(doc.hideFullscreen, true)
        compare(doc.monitors, {})
    }

    function test_the_workspace_pills_and_the_title_are_visible_by_default() {
        var doc = Layouts.sanitize("")
        verify(doc.order.start.indexOf("workspaces") >= 0)
        verify(doc.order.center.indexOf("title") >= 0)
        compare(doc.hidden.indexOf("workspaces"), -1)
        compare(doc.hidden.indexOf("title"), -1)
    }

    function test_defaults_cover_every_element_once() {
        var doc = Layouts.defaults("bar")
        var seen = []
        var inChip = []
        for (var group in doc.order) {
            for (var i = 0; i < doc.order[group].length; i++) {
                var entry = doc.order[group][i]
                if (Layouts.isChipToken(entry))
                    inChip = inChip.concat(Layouts.chipEntry(doc.chips,
                                                             Layouts.chipName(entry)).members)
                else
                    seen.push(entry)
            }
        }
        var expected = Layouts.widgets("bar").filter(function (widget) {
            return !widget.optional && doc.chips.connections.members.indexOf(widget.id) < 0
        }).map(function (widget) { return widget.id })
        compare(seen.length, expected.length)
        compare(seen.sort(), expected.sort())
        compare(inChip.sort(), connectionIds.slice().sort())
    }

    function test_the_divider_is_registered_but_never_shown_by_default() {
        var divider = Layouts.find("divider")
        verify(divider !== null)
        verify(divider.optional)
        verify(Layouts.isDivider("divider"))
        verify(Layouts.isDivider("divider-2"))
        verify(!Layouts.isDivider("divider-2x"))
        var doc = Layouts.defaults("bar")
        for (var group in doc.order)
            compare(doc.order[group].indexOf("divider"), -1)
    }

    function test_the_launcher_the_tray_and_the_power_button_are_fixed() {
        compare(Layouts.isFixed("launcher"), true)
        compare(Layouts.isFixed("tray"), true)
        compare(Layouts.isFixed("power"), true)
        compare(Layouts.isFixed("clock"), false)
        compare(Layouts.isFixed("network"), false)
    }

    function test_invalid_json_is_the_default_document() {
        var bad = ["not json", "[]", "null", "1", '{"order":1}', '{"hidden":{}}']
        for (var i = 0; i < bad.length; i++)
            compare(JSON.stringify(Layouts.sanitize(bad[i])), JSON.stringify(Layouts.defaults("bar")))
    }

    function test_unknown_and_duplicate_ids_are_dropped() {
        var doc = Layouts.sanitize(JSON.stringify({
            order: { start: ["ghost", "notifications", "notifications"], center: [], end: [] },
            hidden: ["ghost", "tray", "tray"]
        }))
        compare(doc.order.start, ["notifications", "launcher", "workspaces"])
        compare(doc.order.center, ["title", "media", "clock"])
        compare(doc.order.end, endIds)
        compare(doc.hidden, ["tray"])
    }

    function test_a_missing_element_returns_to_its_group() {
        var doc = Layouts.sanitize(JSON.stringify({
            order: { start: [], center: ["clock"], end: ["power"] }
        }))
        compare(doc.order.start, startIds)
        compare(doc.order.center, ["clock", "title", "media"])
        compare(doc.order.end.length, endIds.length)
        compare(doc.order.end[0], "power")
        compare(doc.order.end[doc.order.end.length - 1], "keyboard")
    }

    function test_an_element_moved_by_hand_follows_its_new_group() {
        var doc = Layouts.sanitize(JSON.stringify({
            order: { start: ["launcher", "notifications", "clock"],
                     center: ["media"], end: endIds }
        }))
        compare(doc.order.start[2], "clock")
        compare(doc.order.center, ["media", "title"])
    }

    function test_a_fixed_element_hand_moved_returns_to_its_group() {
        var doc = Layouts.sanitize(JSON.stringify({
            order: { start: ["launcher", "tray"], center: ["power"], end: [] }
        }))
        compare(doc.order.start.indexOf("launcher"), 0)
        compare(doc.order.start.indexOf("tray"), -1)
        compare(doc.order.center.indexOf("power"), -1)
        verify(doc.order.end.indexOf("tray") >= 0)
        verify(doc.order.end.indexOf("power") >= 0)
    }

    function test_effective_without_an_override_follows_the_globals() {
        var global = Layouts.sanitize(JSON.stringify({ hidden: ["tray"], density: "compact" }))
        var result = Layouts.effective(JSON.stringify(global), "DP-1")
        compare(result.order, global.order)
        compare(result.hidden, ["tray"])
        compare(result.chips, global.chips)
        compare(result.density, "compact")
        compare(result.hideFullscreen, true)
    }

    function test_a_monitor_override_replaces_hidden_and_order() {
        var text = JSON.stringify({
            hidden: [],
            monitors: {
                "DP-1": {
                    hidden: ["tray"],
                    order: { start: ["notifications", "launcher"],
                             center: ["clock", "media"],
                             end: endIds }
                }
            }
        })
        var one = Layouts.effective(text, "DP-1")
        compare(one.hidden, ["tray"])
        compare(one.order.start, ["notifications", "launcher", "workspaces"])
        compare(one.order.center, ["clock", "media", "title"])
        var other = Layouts.effective(text, "HDMI-A-1")
        compare(other.hidden, [])
        compare(other.order.start, startIds)
    }

    function test_the_effective_document_is_never_the_documents_own_arrays() {
        var doc = Layouts.sanitize("")
        var result = Layouts.effective(JSON.stringify(doc), "")
        result.order.start.push("ghost")
        result.hidden.push("ghost")
        result.chips.connections.members.push("ghost")
        compare(doc.order.start, startIds)
        compare(doc.hidden, ["capture", "volume", "updates", "disks", "containers", "peripherals", "brightness", "resources", "netusage", "health", "privacy", "weather", "market", "downloads", "pomodoro", "notes", "dnd", "caffeine", "clipboardbar", "colorpicker", "modes"])
        compare(doc.chips.connections.members, connectionIds)
    }

    function test_effective_falls_back_to_the_defaults_given() {
        var base = Layouts.sanitize(JSON.stringify({ hidden: ["tray"] }))
        compare(Layouts.effective("", "DP-1", base).hidden, ["tray"])
    }

    function test_move_swaps_within_the_group_only() {
        var order = Layouts.defaults("bar").order
        var moved = Layouts.move(order, "clock", -1)
        compare(moved.center, ["title", "clock", "media"])
        compare(moved.start, startIds)
        compare(order.center, ["title", "media", "clock"])
        compare(Layouts.move(order, "launcher", -1).start, startIds)
        compare(Layouts.move(order, "launcher", 1).start, ["workspaces", "launcher", "notifications"])
        compare(Layouts.move(order, "launcher", 1).center, ["title", "media", "clock"])
    }

    function test_moveTo_moves_an_element_across_groups() {
        var order = Layouts.defaults("bar").order
        var moved = Layouts.moveTo(order, "clock", "start", 1)
        compare(moved.start, ["launcher", "clock", "workspaces", "notifications"])
        compare(moved.center, ["title", "media"])
        compare(order.center, ["title", "media", "clock"])
        moved = Layouts.moveTo(order, "workspaces", "center", 2)
        compare(moved.start, ["launcher", "notifications"])
        compare(moved.center, ["title", "media", "workspaces", "clock"])
    }

    function test_moveTo_keeps_the_chip_whole_and_moves_its_token() {
        var doc = Layouts.sanitize("")
        var moved = Layouts.moveTo(doc.order, "@connections", "start", 0)
        compare(moved.start[0], "@connections")
        compare(moved.end.indexOf("@connections"), -1)
        verify(moved.end.indexOf("network") < 0)
        compare(doc.order.end, endIds)
    }

    function test_moveTo_never_moves_a_fixed_element_out_of_its_group() {
        var order = Layouts.defaults("bar").order
        compare(Layouts.moveTo(order, "power", "start", 0), order)
        compare(Layouts.moveTo(order, "launcher", "end", 0), order)
        var moved = Layouts.moveTo(order, "power", "end", 0)
        compare(moved.end[0], "power")
        compare(moved.start, startIds)
    }

    function test_moveTo_clamps_and_never_changes_the_input() {
        var order = Layouts.defaults("bar").order
        var moved = Layouts.moveTo(order, "notifications", "start", 0)
        compare(moved.start, ["notifications", "launcher", "workspaces"])
        compare(Layouts.moveTo(order, "notifications", "start", 99).start,
                ["launcher", "workspaces", "notifications"])
        compare(Layouts.moveTo(order, "ghost", "start", 0), order)
        compare(Layouts.moveTo(order, "clock", "nowhere", 0), order)
        compare(order.start, startIds)
    }

    function test_toggle_shows_and_hides_one_element() {
        var hidden = Layouts.toggle(["capture"], "tray")
        compare(hidden, ["capture", "tray"])
        compare(Layouts.toggle(hidden, "capture"), ["tray"])
        var original = ["capture"]
        Layouts.toggle(original, "tray")
        compare(original, ["capture"])
    }

    function test_visible_removes_the_hidden_ids_in_order() {
        compare(Layouts.visible(["a", "b", "c"], ["b"]), ["a", "c"])
        compare(Layouts.visible(undefined, []), [])
    }

    // --- chips ---------------------------------------------------------------

    function test_chipOf_finds_the_chip_that_owns_an_element() {
        var chips = Layouts.defaults("bar").chips
        compare(Layouts.chipOf(chips, "network"), "connections")
        compare(Layouts.chipOf(chips, "profile"), "connections")
        compare(Layouts.chipOf(chips, "clock"), null)
        compare(Layouts.chipOf(chips, "ghost"), null)
        compare(Layouts.chipEntry(chips, "connections").members, connectionIds)
        compare(Layouts.chipEntry(chips, "nope"), null)
    }

    function test_entries_draw_a_chip_inside_one_pill() {
        var doc = Layouts.sanitize("")
        var entries = Layouts.entries(doc.order.end, doc.hidden, "bar", doc.chips)
        compare(entries.length, 6)
        compare(entries[0].id, "recording")
        compare(entries[1].id, "tray")
        compare(entries[2].chip, "connections")
        compare(entries[2].ids, connectionIds)
        compare(entries[3].id, "battery")
        compare(entries[4].id, "keyboard")
        compare(entries[5].id, "power")
    }

    function test_entries_leave_hidden_chip_members_out() {
        var chips = Layouts.defaults("bar").chips
        var entries = Layouts.entries(["@connections", "divider", "tray"],
                                      ["bluetooth", "capture"], "bar", chips)
        compare(entries[0].chip, "connections")
        compare(entries[0].ids, ["network", "vpn", "profile"])
        compare(entries[1].id, "divider")
        compare(entries[1].divider, true)
        compare(entries[2].id, "tray")
    }

    function test_a_chip_with_every_member_hidden_draws_nothing() {
        var chips = Layouts.defaults("bar").chips
        var entries = Layouts.entries(["@connections", "tray"], connectionIds, "bar", chips)
        compare(entries.length, 1)
        compare(entries[0].id, "tray")
    }

    function test_an_old_document_keeps_the_default_chip() {
        var text = JSON.stringify({
            order: { start: startIds, center: ["title", "media", "clock"],
                     end: ["capture", "recording", "tray", "network", "bluetooth",
                           "vpn", "profile", "battery", "keyboard", "power"] },
            hidden: ["capture"]
        })
        var doc = Layouts.sanitize(text)
        compare(doc.chips.connections.members, connectionIds)
        // "volume" was absent from the old document, so cleanOrder appends it last
        compare(doc.order.end, ["capture", "recording", "tray", "@connections",
                                "battery", "keyboard", "power", "volume", "updates", "disks", "containers", "peripherals", "brightness", "resources", "netusage", "health", "privacy", "weather", "market", "downloads", "pomodoro", "notes", "dnd", "caffeine", "clipboardbar", "colorpicker", "modes"])
        var entries = Layouts.entries(doc.order.end, doc.hidden, "bar", doc.chips)
        compare(entries[2].ids, connectionIds)
    }

    function test_an_old_document_that_split_the_connection_elements_still_folds_them() {
        var doc = Layouts.sanitize(JSON.stringify({
            order: { start: [], center: [],
                     end: ["network", "tray", "vpn", "profile", "bluetooth"] }
        }))
        compare(doc.order.end[0], "@connections")
        compare(doc.order.end.indexOf("network"), -1)
        var entries = Layouts.entries(doc.order.end, [], "bar", doc.chips)
        compare(entries[0].chip, "connections")
        compare(entries[0].ids, connectionIds)
        compare(entries[1].id, "tray")
    }

    function test_a_declared_chip_replaces_the_built_in_one() {
        var text = JSON.stringify({
            chips: { work: { members: ["network", "vpn"] } },
            order: { start: ["launcher", "@work"], center: [], end: [] }
        })
        var doc = Layouts.sanitize(text)
        compare(doc.chips, { work: { members: ["network", "vpn"] } })
        compare(doc.order.start, ["launcher", "@work", "workspaces", "notifications"])
        verify(doc.order.end.indexOf("bluetooth") >= 0)
        verify(doc.order.end.indexOf("profile") >= 0)
        verify(doc.order.end.indexOf("network") < 0)
    }

    function test_an_unknown_or_duplicated_chip_member_drops() {
        var doc = Layouts.sanitize(JSON.stringify({
            chips: {
                one: { members: ["network", "ghost", "network", "launcher", "clock"] },
                two: { members: ["clock", "battery"] }
            },
            order: { start: ["@one"], center: ["@two"], end: [] }
        }))
        compare(doc.chips.one.members, ["network", "clock"])
        compare(doc.chips.two.members, ["battery"])
    }

    function test_the_fixed_elements_cannot_join_a_chip_or_a_divider() {
        var doc = Layouts.sanitize(JSON.stringify({
            chips: { mixed: { members: ["launcher", "tray", "power", "divider", "clock"] } },
            order: { start: ["launcher", "@mixed"], center: [], end: [] }
        }))
        compare(doc.chips.mixed.members, ["clock"])
    }

    function test_a_repeated_chip_token_places_the_chip_once() {
        var doc = Layouts.sanitize(JSON.stringify({
            order: { start: ["launcher", "@connections", "@connections"], center: [], end: [] }
        }))
        compare(doc.order.start, ["launcher", "@connections", "workspaces", "notifications"])
    }

    function test_a_declared_empty_chip_survives_and_draws_nothing() {
        var doc = Layouts.sanitize(JSON.stringify({
            chips: { empty: { members: [] } },
            order: { start: ["launcher", "@empty"], center: [], end: [] }
        }))
        compare(doc.chips.empty.members, [])
        compare(doc.order.start.indexOf("@empty"), 1)
        var entries = Layouts.entries(doc.order.start, [], "bar", doc.chips)
        compare(entries.length, 3)
        compare(entries[1].id, "workspaces")
        compare(entries[2].id, "notifications")
    }

    function test_new_chip_members_and_removal() {
        var doc = Layouts.defaults("bar")
        var made = Layouts.newChip(doc.order, doc.chips, "center")
        compare(made.id, "chip-1")
        compare(made.chips["chip-1"].members, [])
        compare(made.order.center[made.order.center.length - 1], "@chip-1")
        compare(doc.order.center, ["title", "media", "clock"])

        var result = Layouts.setChipMembers(made.order, made.chips, made.id, ["clock", "battery"])
        compare(result.chips["chip-1"].members, ["clock", "battery"])
        compare(result.order.center.indexOf("clock"), -1)
        compare(result.order.end.indexOf("battery"), -1)

        var removed = Layouts.removeChip(result.order, result.chips, "chip-1")
        compare(removed.chips["chip-1"], undefined)
        compare(removed.order.center.indexOf("@chip-1"), -1)
        verify(removed.order.center.indexOf("clock") >= 0)
        verify(removed.order.center.indexOf("battery") >= 0)
    }

    function test_a_chip_takes_a_member_from_another_chip() {
        var order = Layouts.defaults("bar").order
        var chips = { one: { members: ["network"] }, two: { members: ["bluetooth"] } }
        var result = Layouts.setChipMembers(order, chips, "one", ["network", "bluetooth"])
        compare(result.chips.one.members, ["network", "bluetooth"])
        compare(result.chips.two.members, [])
    }

    function test_an_element_leaving_a_chip_returns_next_to_it() {
        var doc = Layouts.sanitize("")
        var result = Layouts.setChipMembers(doc.order, doc.chips, "connections",
                                            ["network", "vpn"])
        compare(result.chips.connections.members, ["network", "vpn"])
        var end = result.order.end
        var at = end.indexOf("@connections")
        verify(at >= 0)
        compare(end[at + 1], "bluetooth")
        compare(end[at + 2], "profile")
        compare(end.indexOf("bluetooth", at + 3), -1)
    }

    function test_remove_chip_returns_its_members_where_the_chip_was() {
        var doc = Layouts.sanitize("")
        var result = Layouts.removeChip(doc.order, doc.chips, "connections")
        compare(result.chips.connections, undefined)
        var end = result.order.end
        compare(end, ["capture", "recording", "tray", "network", "bluetooth",
                      "vpn", "profile", "battery", "volume", "updates", "disks", "containers", "peripherals", "brightness", "resources", "netusage", "health", "privacy", "weather", "market", "downloads", "pomodoro", "notes", "dnd", "caffeine", "clipboardbar", "colorpicker", "modes", "keyboard", "power"])
    }

    function test_a_removed_default_chip_does_not_come_back() {
        var doc = Layouts.sanitize("")
        var result = Layouts.removeChip(doc.order, doc.chips, "connections")
        var text = Layouts.write("", "", { order: result.order, chips: result.chips })
        var written = Layouts.sanitize(text)
        compare(written.chips, {})
        compare(written.order.end.indexOf("@connections"), -1)
        compare(written.order.end.indexOf("network"), 3)
    }

    // --- dividers ------------------------------------------------------------

    function test_dividers_can_be_added_moved_and_removed() {
        var order = Layouts.defaults("bar").order
        var first = Layouts.addDivider(order, "center")
        compare(first.center[first.center.length - 1], "divider")
        var second = Layouts.addDivider(first, "center")
        compare(second.center[second.center.length - 1], "divider-2")
        compare(order.center, ["title", "media", "clock"])

        var moved = Layouts.moveTo(second, "divider-2", "start", 1)
        compare(moved.start, ["launcher", "divider-2", "workspaces", "notifications"])
        compare(moved.center[moved.center.length - 1], "divider")

        var removed = Layouts.removeDivider(moved, "divider-2")
        compare(removed.start, startIds)
        verify(removed.center.indexOf("divider") >= 0)
    }

    function test_a_document_keeps_its_dividers_in_every_group() {
        var doc = Layouts.sanitize(JSON.stringify({
            order: { start: ["divider", "launcher"], center: ["divider-2"], end: [] }
        }))
        compare(doc.order.start[0], "divider")
        compare(doc.order.center[0], "divider-2")
        compare(doc.order.start, ["divider", "launcher", "workspaces", "notifications"])
        var entries = Layouts.entries(doc.order.start, [], "bar", doc.chips)
        compare(entries[0].divider, true)
        compare(entries[0].id, "divider")
        compare(entries[1].id, "launcher")
    }

    function test_a_divider_may_be_hidden_and_a_ghost_divider_drops() {
        var doc = Layouts.sanitize(JSON.stringify({
            order: { start: ["divider", "launcher"], center: ["ghost"], end: [] },
            hidden: ["divider"]
        }))
        compare(doc.hidden, ["divider"])
        compare(doc.order.center, ["title", "media", "clock"])
        compare(Layouts.entries(doc.order.start, doc.hidden, "bar", doc.chips)[0].id, "launcher")
    }

    // --- the document --------------------------------------------------------

    function test_write_records_a_global_change_and_nothing_when_equal() {
        var text = Layouts.write("", "", { hidden: Layouts.toggle(["capture"], "tray") })
        compare(Layouts.sanitize(text).hidden, ["capture", "tray"])
        compare(Layouts.write(text, "", { hidden: ["capture", "tray"] }), null)
    }

    function test_write_keeps_the_other_fields() {
        var text = Layouts.write("", "", { density: "compact", hideFullscreen: false })
        var doc = Layouts.sanitize(text)
        compare(doc.density, "compact")
        compare(doc.hideFullscreen, false)
        compare(doc.order.start, startIds)
        compare(doc.chips.connections.members, connectionIds)
    }

    function test_write_records_chips_globally() {
        var doc = Layouts.defaults("bar")
        var result = Layouts.setChipMembers(doc.order, doc.chips, "connections",
                                            ["network", "vpn"])
        var text = Layouts.write("", "", { order: result.order, chips: result.chips })
        var written = Layouts.sanitize(text)
        compare(written.chips.connections.members, ["network", "vpn"])
        var at = written.order.end.indexOf("@connections")
        compare(written.order.end[at + 1], "bluetooth")
        compare(written.order.end[at + 2], "profile")
    }

    function test_write_records_a_monitor_override_and_keeps_the_rest() {
        var text = Layouts.write("", "DP-1", { hidden: ["tray"] })
        var doc = Layouts.sanitize(text)
        compare(doc.hidden, ["capture", "volume", "updates", "disks", "containers", "peripherals", "brightness", "resources", "netusage", "health", "privacy", "weather", "market", "downloads", "pomodoro", "notes", "dnd", "caffeine", "clipboardbar", "colorpicker", "modes"])
        compare(doc.monitors["DP-1"].hidden, ["tray"])
        text = Layouts.write(text, "DP-1", { order: Layouts.move(doc.order, "clock", -1) })
        doc = Layouts.sanitize(text)
        compare(doc.monitors["DP-1"].order.center, ["title", "clock", "media"])
        compare(doc.monitors["DP-1"].hidden, ["tray"])
        compare(Layouts.effective(text, "DP-1").order.center, ["title", "clock", "media"])
        compare(Layouts.effective(text, "HDMI-A-1").order.center, ["title", "media", "clock"])
    }

    function test_a_monitor_override_keeps_its_chip_and_the_global_chips() {
        var doc = Layouts.defaults("bar")
        var result = Layouts.setChipMembers(doc.order, doc.chips, "connections",
                                            ["network", "vpn"])
        var order = Layouts.moveTo(result.order, "@connections", "start", 0)
        var text = Layouts.write("", "DP-1", { order: order, chips: result.chips })
        var doc2 = Layouts.sanitize(text)
        compare(doc2.chips.connections.members, ["network", "vpn"])
        compare(Layouts.effective(text, "DP-1").order.start[0], "@connections")
        compare(Layouts.effective(text, "HDMI-A-1").order.end,
                ["capture", "recording", "tray", "@connections", "battery",
                 "volume", "updates", "disks", "containers", "peripherals", "brightness", "resources", "netusage", "health", "privacy", "weather", "market", "downloads", "pomodoro", "notes", "dnd", "caffeine", "clipboardbar", "colorpicker", "modes", "keyboard", "power", "bluetooth", "profile"])
    }

    function test_a_monitor_only_patch_is_not_a_global_change() {
        var text = Layouts.write("", "DP-1", { density: "compact" })
        compare(text, null)
    }

    function test_media_desktop_overrides_round_trip_and_do_not_clobber_clock() {
        compare(Layouts.MEDIA_SLIDER_STYLES, ["wave", "bar", "bars", "dots", "glow", "oneui"])
        compare(Layouts.MEDIA_IDLE_MODES, ["show", "compact", "hide"])

        var widgets = Layouts.desktopAdd([], "media", 0.2, 0.3)
        compare(widgets.length, 1)
        compare(widgets[0].sliderStyle, "")
        compare(widgets[0].adaptiveColors, null)
        compare(widgets[0].idleMode, "")
        compare(widgets[0].showShuffleLoop, null)
        compare(widgets[0].showTime, null)
        compare(widgets[0].showAppChip, null)
        compare(widgets[0].showArtist, null)
        compare(widgets[0].animateArt, null)
        compare(widgets[0].marquee, null)
        compare(widgets[0].bgOpacity, -1)
        compare(widgets[0].analogBg, undefined)

        widgets = Layouts.desktopConfigure(widgets, "media", {
            style: "backdrop",
            sliderStyle: "oneui",
            adaptiveColors: true,
            idleMode: "compact",
            showShuffleLoop: false,
            showTime: false,
            showAppChip: true,
            showArtist: false,
            animateArt: false,
            marquee: true,
            bgOpacity: 0.75
        })
        compare(widgets[0].style, "backdrop")
        compare(widgets[0].sliderStyle, "oneui")
        compare(widgets[0].adaptiveColors, true)
        compare(widgets[0].idleMode, "compact")
        compare(widgets[0].showShuffleLoop, false)
        compare(widgets[0].showTime, false)
        compare(widgets[0].showAppChip, true)
        compare(widgets[0].showArtist, false)
        compare(widgets[0].animateArt, false)
        compare(widgets[0].marquee, true)
        compare(widgets[0].bgOpacity, 0.75)
        compare(widgets[0].analogBg, undefined)

        // Add clock beside media and verify clock keeps its own bgOpacity without clobbering media
        widgets = Layouts.desktopAdd(widgets, "clock", 0.7, 0.4)
        widgets = Layouts.desktopConfigure(widgets, "clock", { bgOpacity: 0.4, analogBg: "circle" })
        var text = Layouts.write("", "DP-1", { widgets: widgets }, "desktop")
        var loaded = Layouts.effective(text, "DP-1", null, "desktop").widgets
        compare(loaded.length, 2)
        compare(loaded[0].id, "media")
        compare(loaded[0].sliderStyle, "oneui")
        compare(loaded[0].bgOpacity, 0.75)
        compare(loaded[0].analogBg, undefined)
        compare(loaded[1].id, "clock")
        compare(loaded[1].bgOpacity, 0.4)
        compare(loaded[1].analogBg, "circle")
        compare(loaded[1].sliderStyle, undefined)

        // Invalid override values normalize cleanly
        var dirty = JSON.stringify({
            monitors: {
                "DP-1": {
                    widgets: [{ id: "media", sliderStyle: "bogus", idleMode: "bogus", bgOpacity: 2.5, adaptiveColors: "yes" }]
                }
            }
        })
        var cleaned = Layouts.effective(dirty, "DP-1", null, "desktop").widgets[0]
        compare(cleaned.sliderStyle, "")
        compare(cleaned.idleMode, "")
        compare(cleaned.bgOpacity, 1)
        compare(cleaned.adaptiveColors, null)
    }

    function test_notes_desktop_overrides_round_trip_and_do_not_clobber_siblings() {
        compare(Layouts.NOTES_TONES, ["primary", "info", "warning"])

        var widgets = Layouts.desktopAdd([], "notes", 0.2, 0.3)
        compare(widgets.length, 1)
        compare(widgets[0].bgOpacity, -1)
        compare(widgets[0].visibleCount, -1)
        compare(widgets[0].showInput, null)
        compare(widgets[0].showCounter, null)
        compare(widgets[0].stickyTone, "")
        compare(widgets[0].analogBg, undefined)
        compare(widgets[0].sliderStyle, undefined)

        widgets = Layouts.desktopConfigure(widgets, "notes", {
            style: "sticky",
            bgOpacity: 0.85,
            visibleCount: 6,
            showInput: false,
            showCounter: false,
            stickyTone: "info"
        })
        compare(widgets[0].style, "sticky")
        compare(widgets[0].bgOpacity, 0.85)
        compare(widgets[0].visibleCount, 6)
        compare(widgets[0].showInput, false)
        compare(widgets[0].showCounter, false)
        compare(widgets[0].stickyTone, "info")

        // Add clock and media alongside notes and verify no clobbering
        widgets = Layouts.desktopAdd(widgets, "clock", 0.6, 0.2)
        widgets = Layouts.desktopConfigure(widgets, "clock", { bgOpacity: 0.4 })
        widgets = Layouts.desktopAdd(widgets, "media", 0.8, 0.5)
        widgets = Layouts.desktopConfigure(widgets, "media", { bgOpacity: 0.5, sliderStyle: "oneui" })

        var text = Layouts.write("", "DP-1", { widgets: widgets }, "desktop")
        var loaded = Layouts.effective(text, "DP-1", null, "desktop").widgets
        compare(loaded.length, 3)
        compare(loaded[0].id, "notes")
        compare(loaded[0].bgOpacity, 0.85)
        compare(loaded[0].visibleCount, 6)
        compare(loaded[0].showInput, false)
        compare(loaded[0].showCounter, false)
        compare(loaded[0].stickyTone, "info")
        compare(loaded[0].analogBg, undefined)
        compare(loaded[0].sliderStyle, undefined)
        compare(loaded[1].id, "clock")
        compare(loaded[1].bgOpacity, 0.4)
        compare(loaded[1].stickyTone, undefined)
        compare(loaded[2].id, "media")
        compare(loaded[2].bgOpacity, 0.5)
        compare(loaded[2].visibleCount, undefined)

        // Invalid override values normalize cleanly
        var dirty = JSON.stringify({
            monitors: {
                "DP-1": {
                    widgets: [{ id: "notes", bgOpacity: 2.5, visibleCount: 42, showInput: "yes", stickyTone: "bogus" }]
                }
            }
        })
        var cleaned = Layouts.effective(dirty, "DP-1", null, "desktop").widgets[0]
        compare(cleaned.bgOpacity, 1)
        compare(cleaned.visibleCount, 10)
        compare(cleaned.showInput, null)
        compare(cleaned.stickyTone, "")
    }

    function test_focus_desktop_overrides_round_trip_and_do_not_clobber_siblings() {
        var widgets = Layouts.desktopAdd([], "pomodoro", 0.2, 0.3)
        widgets = Layouts.desktopAdd(widgets, "timer", 0.5, 0.3)
        compare(widgets.length, 2)
        compare(widgets[0].bgOpacity, -1)
        compare(widgets[0].showPhase, null)
        compare(widgets[0].showPresets, null)
        compare(widgets[0].analogBg, undefined)
        compare(widgets[0].sliderStyle, undefined)
        compare(widgets[0].visibleCount, undefined)

        widgets = Layouts.desktopConfigure(widgets, "pomodoro", {
            style: "ring",
            bgOpacity: 0.75,
            showPhase: false
        })
        widgets = Layouts.desktopConfigure(widgets, "timer", {
            style: "pill",
            bgOpacity: 0.5,
            showPhase: true,
            showPresets: false
        })
        compare(widgets[0].style, "ring")
        compare(widgets[0].bgOpacity, 0.75)
        compare(widgets[0].showPhase, false)
        compare(widgets[1].style, "pill")
        compare(widgets[1].bgOpacity, 0.5)
        compare(widgets[1].showPhase, true)
        compare(widgets[1].showPresets, false)

        // Add clock, media, and notes alongside focus widgets and verify no clobbering
        widgets = Layouts.desktopAdd(widgets, "clock", 0.7, 0.2)
        widgets = Layouts.desktopConfigure(widgets, "clock", { bgOpacity: 0.4 })
        widgets = Layouts.desktopAdd(widgets, "media", 0.8, 0.5)
        widgets = Layouts.desktopConfigure(widgets, "media", { bgOpacity: 0.6, sliderStyle: "oneui" })
        widgets = Layouts.desktopAdd(widgets, "notes", 0.2, 0.7)
        widgets = Layouts.desktopConfigure(widgets, "notes", { bgOpacity: 0.9, visibleCount: 3 })

        var text = Layouts.write("", "DP-1", { widgets: widgets }, "desktop")
        var loaded = Layouts.effective(text, "DP-1", null, "desktop").widgets
        compare(loaded.length, 5)
        compare(loaded[0].id, "pomodoro")
        compare(loaded[0].style, "ring")
        compare(loaded[0].bgOpacity, 0.75)
        compare(loaded[0].showPhase, false)
        compare(loaded[0].analogBg, undefined)
        compare(loaded[0].sliderStyle, undefined)
        compare(loaded[0].visibleCount, undefined)
        compare(loaded[1].id, "timer")
        compare(loaded[1].style, "pill")
        compare(loaded[1].bgOpacity, 0.5)
        compare(loaded[1].showPresets, false)
        compare(loaded[2].id, "clock")
        compare(loaded[2].bgOpacity, 0.4)
        compare(loaded[2].showPhase, undefined)
        compare(loaded[3].id, "media")
        compare(loaded[3].bgOpacity, 0.6)
        compare(loaded[3].showPresets, undefined)
        compare(loaded[4].id, "notes")
        compare(loaded[4].bgOpacity, 0.9)
        compare(loaded[4].showPhase, undefined)

        // Invalid override values normalize cleanly
        var dirty = JSON.stringify({
            monitors: {
                "DP-1": {
                    widgets: [{ id: "timer", bgOpacity: 2.5, showPhase: "yes", showPresets: 1 }]
                }
            }
        })
        var cleaned = Layouts.effective(dirty, "DP-1", null, "desktop").widgets[0]
        compare(cleaned.bgOpacity, 1)
        compare(cleaned.showPhase, null)
        compare(cleaned.showPresets, null)
    }

    function test_toggles_desktop_overrides_round_trip_and_do_not_clobber_siblings() {
        compare(Layouts.TOGGLE_ITEMS, ["wifi", "bluetooth", "mic", "airplane", "dnd", "caffeine", "dark", "vpn", "modes"])

        var widgets = Layouts.desktopAdd([], "toggles", 0.25, 0.35)
        compare(widgets.length, 1)
        compare(widgets[0].bgOpacity, -1)
        compare(widgets[0].toggleItems, null)
        compare(widgets[0].columns, -1)
        compare(widgets[0].showLabels, null)
        compare(widgets[0].analogBg, undefined)
        compare(widgets[0].sliderStyle, undefined)
        compare(widgets[0].visibleCount, undefined)
        compare(widgets[0].showPhase, undefined)

        widgets = Layouts.desktopConfigure(widgets, "toggles", {
            style: "grid",
            bgOpacity: 0.7,
            toggleItems: ["wifi", "dark", "caffeine", "modes"],
            columns: 2,
            showLabels: false
        })
        compare(widgets[0].style, "grid")
        compare(widgets[0].bgOpacity, 0.7)
        compare(widgets[0].toggleItems, ["wifi", "dark", "caffeine", "modes"])
        compare(widgets[0].columns, 2)
        compare(widgets[0].showLabels, false)

        // Add clock, media, notes, and pomodoro alongside toggles without clobbering
        widgets = Layouts.desktopAdd(widgets, "clock", 0.6, 0.2)
        widgets = Layouts.desktopConfigure(widgets, "clock", { bgOpacity: 0.4 })
        widgets = Layouts.desktopAdd(widgets, "media", 0.8, 0.5)
        widgets = Layouts.desktopConfigure(widgets, "media", { bgOpacity: 0.5, sliderStyle: "oneui" })
        widgets = Layouts.desktopAdd(widgets, "notes", 0.2, 0.7)
        widgets = Layouts.desktopConfigure(widgets, "notes", { bgOpacity: 0.85, visibleCount: 3 })
        widgets = Layouts.desktopAdd(widgets, "pomodoro", 0.5, 0.7)
        widgets = Layouts.desktopConfigure(widgets, "pomodoro", { bgOpacity: 0.6, showPhase: false })

        var text = Layouts.write("", "DP-1", { widgets: widgets }, "desktop")
        var loaded = Layouts.effective(text, "DP-1", null, "desktop").widgets
        compare(loaded.length, 5)
        compare(loaded[0].id, "toggles")
        compare(loaded[0].style, "grid")
        compare(loaded[0].bgOpacity, 0.7)
        compare(loaded[0].toggleItems, ["wifi", "dark", "caffeine", "modes"])
        compare(loaded[0].columns, 2)
        compare(loaded[0].showLabels, false)
        compare(loaded[0].analogBg, undefined)
        compare(loaded[0].sliderStyle, undefined)
        compare(loaded[0].visibleCount, undefined)
        compare(loaded[0].showPhase, undefined)
        compare(loaded[1].id, "clock")
        compare(loaded[1].bgOpacity, 0.4)
        compare(loaded[1].toggleItems, undefined)
        compare(loaded[2].id, "media")
        compare(loaded[2].bgOpacity, 0.5)
        compare(loaded[2].columns, undefined)
        compare(loaded[3].id, "notes")
        compare(loaded[3].bgOpacity, 0.85)
        compare(loaded[3].showLabels, undefined)
        compare(loaded[4].id, "pomodoro")
        compare(loaded[4].bgOpacity, 0.6)
        compare(loaded[4].toggleItems, undefined)

        // Invalid override values normalize cleanly
        var dirty = JSON.stringify({
            monitors: {
                "DP-1": {
                    widgets: [{ id: "toggles", bgOpacity: 2.5, toggleItems: ["bogus"], columns: 9, showLabels: "yes" }]
                }
            }
        })
        var cleaned = Layouts.effective(dirty, "DP-1", null, "desktop").widgets[0]
        compare(cleaned.bgOpacity, 1)
        compare(cleaned.toggleItems, null)
        compare(cleaned.columns, 4)
        compare(cleaned.showLabels, null)
    }

    function test_calendar_desktop_overrides_round_trip_and_do_not_clobber_siblings() {
        compare(Layouts.CALENDAR_FIRST_DAYS, ["monday", "sunday"])

        var widgets = Layouts.desktopAdd([], "calendar", 0.3, 0.4)
        compare(widgets.length, 1)
        compare(widgets[0].bgOpacity, -1)
        compare(widgets[0].firstDay, "")
        compare(widgets[0].showWeekNumbers, null)
        compare(widgets[0].showEvents, null)
        compare(widgets[0].analogBg, undefined)
        compare(widgets[0].sliderStyle, undefined)
        compare(widgets[0].visibleCount, undefined)
        compare(widgets[0].showPhase, undefined)
        compare(widgets[0].toggleItems, undefined)

        widgets = Layouts.desktopConfigure(widgets, "calendar", {
            style: "week",
            bgOpacity: 0.8,
            firstDay: "sunday",
            showWeekNumbers: true,
            showEvents: false
        })
        compare(widgets[0].style, "week")
        compare(widgets[0].bgOpacity, 0.8)
        compare(widgets[0].firstDay, "sunday")
        compare(widgets[0].showWeekNumbers, true)
        compare(widgets[0].showEvents, false)

        // Add clock, media, notes, pomodoro, and toggles alongside calendar without clobbering
        widgets = Layouts.desktopAdd(widgets, "clock", 0.6, 0.2)
        widgets = Layouts.desktopConfigure(widgets, "clock", { bgOpacity: 0.4, analogBg: "circle" })
        widgets = Layouts.desktopAdd(widgets, "media", 0.8, 0.5)
        widgets = Layouts.desktopConfigure(widgets, "media", { bgOpacity: 0.5, sliderStyle: "oneui" })
        widgets = Layouts.desktopAdd(widgets, "notes", 0.2, 0.7)
        widgets = Layouts.desktopConfigure(widgets, "notes", { bgOpacity: 0.85, visibleCount: 3 })
        widgets = Layouts.desktopAdd(widgets, "pomodoro", 0.5, 0.7)
        widgets = Layouts.desktopConfigure(widgets, "pomodoro", { bgOpacity: 0.6, showPhase: false })
        widgets = Layouts.desktopAdd(widgets, "toggles", 0.5, 0.2)
        widgets = Layouts.desktopConfigure(widgets, "toggles", { bgOpacity: 0.7, columns: 2 })

        var text = Layouts.write("", "DP-1", { widgets: widgets }, "desktop")
        var loaded = Layouts.effective(text, "DP-1", null, "desktop").widgets
        compare(loaded.length, 6)
        compare(loaded[0].id, "calendar")
        compare(loaded[0].style, "week")
        compare(loaded[0].bgOpacity, 0.8)
        compare(loaded[0].firstDay, "sunday")
        compare(loaded[0].showWeekNumbers, true)
        compare(loaded[0].showEvents, false)
        compare(loaded[0].analogBg, undefined)
        compare(loaded[0].sliderStyle, undefined)
        compare(loaded[0].visibleCount, undefined)
        compare(loaded[0].showPhase, undefined)
        compare(loaded[0].columns, undefined)
        compare(loaded[1].id, "clock")
        compare(loaded[1].bgOpacity, 0.4)
        compare(loaded[1].firstDay, undefined)
        compare(loaded[2].id, "media")
        compare(loaded[2].bgOpacity, 0.5)
        compare(loaded[2].showWeekNumbers, undefined)
        compare(loaded[3].id, "notes")
        compare(loaded[3].bgOpacity, 0.85)
        compare(loaded[3].showEvents, undefined)
        compare(loaded[4].id, "pomodoro")
        compare(loaded[4].bgOpacity, 0.6)
        compare(loaded[4].firstDay, undefined)
        compare(loaded[5].id, "toggles")
        compare(loaded[5].bgOpacity, 0.7)
        compare(loaded[5].showWeekNumbers, undefined)

        // Invalid override values normalize cleanly
        var dirty = JSON.stringify({
            monitors: {
                "DP-1": {
                    widgets: [{ id: "calendar", bgOpacity: 2.5, firstDay: "tuesday", showWeekNumbers: "yes", showEvents: 1 }]
                }
            }
        })
        var cleaned = Layouts.effective(dirty, "DP-1", null, "desktop").widgets[0]
        compare(cleaned.bgOpacity, 1)
        compare(cleaned.firstDay, "")
        compare(cleaned.showWeekNumbers, null)
        compare(cleaned.showEvents, null)
    }

    function test_modes_desktop_overrides_round_trip_and_do_not_clobber_siblings() {
        var widgets = Layouts.desktopAdd([], "modes", 0.25, 0.35)
        compare(widgets.length, 1)
        compare(widgets[0].bgOpacity, -1)
        compare(widgets[0].columns, -1)
        compare(widgets[0].showReason, null)
        compare(widgets[0].showCaptions, null)
        compare(widgets[0].analogBg, undefined)
        compare(widgets[0].sliderStyle, undefined)
        compare(widgets[0].visibleCount, undefined)
        compare(widgets[0].showPhase, undefined)
        compare(widgets[0].toggleItems, undefined)
        compare(widgets[0].firstDay, undefined)

        widgets = Layouts.desktopConfigure(widgets, "modes", {
            style: "grid",
            bgOpacity: 0.72,
            columns: 3,
            showReason: false,
            showCaptions: false
        })
        compare(widgets[0].style, "grid")
        compare(widgets[0].bgOpacity, 0.72)
        compare(widgets[0].columns, 3)
        compare(widgets[0].showReason, false)
        compare(widgets[0].showCaptions, false)

        // Add clock, media, notes, pomodoro, toggles, and calendar alongside modes without clobbering
        widgets = Layouts.desktopAdd(widgets, "clock", 0.6, 0.2)
        widgets = Layouts.desktopConfigure(widgets, "clock", { bgOpacity: 0.4, analogBg: "circle" })
        widgets = Layouts.desktopAdd(widgets, "media", 0.8, 0.5)
        widgets = Layouts.desktopConfigure(widgets, "media", { bgOpacity: 0.5, sliderStyle: "oneui" })
        widgets = Layouts.desktopAdd(widgets, "notes", 0.2, 0.7)
        widgets = Layouts.desktopConfigure(widgets, "notes", { bgOpacity: 0.85, visibleCount: 3 })
        widgets = Layouts.desktopAdd(widgets, "pomodoro", 0.5, 0.7)
        widgets = Layouts.desktopConfigure(widgets, "pomodoro", { bgOpacity: 0.6, showPhase: false })
        widgets = Layouts.desktopAdd(widgets, "toggles", 0.5, 0.2)
        widgets = Layouts.desktopConfigure(widgets, "toggles", { bgOpacity: 0.7, columns: 4 })
        widgets = Layouts.desktopAdd(widgets, "calendar", 0.7, 0.8)
        widgets = Layouts.desktopConfigure(widgets, "calendar", { bgOpacity: 0.9, firstDay: "sunday" })

        var text = Layouts.write("", "DP-1", { widgets: widgets }, "desktop")
        var loaded = Layouts.effective(text, "DP-1", null, "desktop").widgets
        compare(loaded.length, 7)
        compare(loaded[0].id, "modes")
        compare(loaded[0].style, "grid")
        compare(loaded[0].bgOpacity, 0.72)
        compare(loaded[0].columns, 3)
        compare(loaded[0].showReason, false)
        compare(loaded[0].showCaptions, false)
        compare(loaded[0].analogBg, undefined)
        compare(loaded[0].sliderStyle, undefined)
        compare(loaded[0].visibleCount, undefined)
        compare(loaded[0].showPhase, undefined)
        compare(loaded[0].toggleItems, undefined)
        compare(loaded[0].firstDay, undefined)
        compare(loaded[1].id, "clock")
        compare(loaded[1].bgOpacity, 0.4)
        compare(loaded[1].showReason, undefined)
        compare(loaded[2].id, "media")
        compare(loaded[2].bgOpacity, 0.5)
        compare(loaded[2].showCaptions, undefined)
        compare(loaded[3].id, "notes")
        compare(loaded[3].bgOpacity, 0.85)
        compare(loaded[3].columns, undefined)
        compare(loaded[4].id, "pomodoro")
        compare(loaded[4].bgOpacity, 0.6)
        compare(loaded[4].showReason, undefined)
        compare(loaded[5].id, "toggles")
        compare(loaded[5].bgOpacity, 0.7)
        compare(loaded[5].columns, 4)
        compare(loaded[5].showCaptions, undefined)
        compare(loaded[6].id, "calendar")
        compare(loaded[6].bgOpacity, 0.9)
        compare(loaded[6].showReason, undefined)

        // Invalid override values normalize cleanly
        var dirty = JSON.stringify({
            monitors: {
                "DP-1": {
                    widgets: [{ id: "modes", bgOpacity: 2.5, columns: 9, showReason: "yes", showCaptions: 0 }]
                }
            }
        })
        var cleaned = Layouts.effective(dirty, "DP-1", null, "desktop").widgets[0]
        compare(cleaned.bgOpacity, 1)
        compare(cleaned.columns, 3)
        compare(cleaned.showReason, null)
        compare(cleaned.showCaptions, null)
    }

    function test_greeting_desktop_overrides_round_trip_and_do_not_clobber_siblings() {
        var widgets = Layouts.desktopAdd([], "greeting", 0.2, 0.3)
        compare(widgets.length, 1)
        compare(widgets[0].bgOpacity, -1)
        compare(widgets[0].displayName, "")
        compare(widgets[0].showSummary, null)
        compare(widgets[0].showStreak, null)
        compare(widgets[0].showWeekDots, null)
        compare(widgets[0].analogBg, undefined)
        compare(widgets[0].sliderStyle, undefined)
        compare(widgets[0].visibleCount, undefined)
        compare(widgets[0].showPhase, undefined)
        compare(widgets[0].toggleItems, undefined)
        compare(widgets[0].firstDay, undefined)
        compare(widgets[0].showReason, undefined)

        widgets = Layouts.desktopConfigure(widgets, "greeting", {
            style: "habits",
            bgOpacity: 0.75,
            displayName: "  Juan  ",
            showSummary: false,
            showStreak: true,
            showWeekDots: false
        })
        compare(widgets[0].style, "habits")
        compare(widgets[0].bgOpacity, 0.75)
        compare(widgets[0].displayName, "Juan")
        compare(widgets[0].showSummary, false)
        compare(widgets[0].showStreak, true)
        compare(widgets[0].showWeekDots, false)

        widgets = Layouts.desktopAdd(widgets, "modes", 0.6, 0.4)
        widgets = Layouts.desktopConfigure(widgets, "modes", { bgOpacity: 0.5, showReason: false })
        var text = Layouts.write("", "DP-1", { widgets: widgets }, "desktop")
        var loaded = Layouts.effective(text, "DP-1", null, "desktop").widgets
        compare(loaded.length, 2)
        compare(loaded[0].id, "greeting")
        compare(loaded[0].displayName, "Juan")
        compare(loaded[0].showWeekDots, false)
        compare(loaded[0].showReason, undefined)
        compare(loaded[1].id, "modes")
        compare(loaded[1].showReason, false)
        compare(loaded[1].displayName, undefined)

        var longName = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789123456789"
        var dirty = JSON.stringify({
            monitors: {
                "DP-1": {
                    widgets: [{ id: "greeting", bgOpacity: 2.0, displayName: "  " + longName + "  ",
                                showSummary: "nope", showStreak: 1, showWeekDots: "false" }]
                }
            }
        })
        var cleaned = Layouts.effective(dirty, "DP-1", null, "desktop").widgets[0]
        compare(cleaned.bgOpacity, 1)
        compare(cleaned.displayName.length, 40)
        compare(cleaned.showSummary, null)
        compare(cleaned.showStreak, null)
        compare(cleaned.showWeekDots, null)
    }

    function test_countdown_desktop_overrides_round_trip_and_do_not_clobber_siblings() {
        var widgets = Layouts.desktopAdd([], "countdown", 0.3, 0.4)
        compare(widgets.length, 1)
        compare(widgets[0].bgOpacity, -1)
        compare(widgets[0].showHours, null)
        compare(widgets[0].showProgress, null)
        compare(widgets[0].showDate, null)
        compare(widgets[0].analogBg, undefined)
        compare(widgets[0].displayName, undefined)

        widgets = Layouts.desktopConfigure(widgets, "countdown", {
            style: "ring",
            bgOpacity: 0.65,
            showHours: false,
            showProgress: true,
            showDate: false
        })
        compare(widgets[0].style, "ring")
        compare(widgets[0].bgOpacity, 0.65)
        compare(widgets[0].showHours, false)
        compare(widgets[0].showProgress, true)
        compare(widgets[0].showDate, false)

        widgets = Layouts.desktopAdd(widgets, "clock", 0.6, 0.2)
        widgets = Layouts.desktopConfigure(widgets, "clock", { bgOpacity: 0.5, showDate: true })
        var text = Layouts.write("", "DP-1", { widgets: widgets }, "desktop")
        var loaded = Layouts.effective(text, "DP-1", null, "desktop").widgets
        compare(loaded.length, 2)
        compare(loaded[0].id, "countdown")
        compare(loaded[0].showHours, false)
        compare(loaded[0].showDate, false)
        compare(loaded[0].analogBg, undefined)
        compare(loaded[1].id, "clock")
        compare(loaded[1].showDate, true)
        compare(loaded[1].showHours, undefined)

        var dirty = JSON.stringify({
            monitors: {
                "DP-1": {
                    widgets: [{ id: "countdown", bgOpacity: 2.5, showHours: "bad", showProgress: 1, showDate: "false" }]
                }
            }
        })
        var cleaned = Layouts.effective(dirty, "DP-1", null, "desktop").widgets[0]
        compare(cleaned.bgOpacity, 1)
        compare(cleaned.showHours, null)
        compare(cleaned.showProgress, null)
        compare(cleaned.showDate, null)
    }

    function test_worldclock_desktop_overrides_round_trip_and_do_not_clobber_clock() {
        var widgets = Layouts.desktopAdd([], "worldclock", 0.25, 0.35)
        compare(widgets.length, 1)
        compare(widgets[0].bgOpacity, -1)
        compare(widgets[0].showDifference, null)
        compare(widgets[0].showDayNight, null)
        compare(widgets[0].showSeconds, null)
        compare(widgets[0].analogBg, undefined)
        compare(widgets[0].showHours, undefined)

        widgets = Layouts.desktopConfigure(widgets, "worldclock", {
            style: "dials",
            bgOpacity: 0.75,
            showDifference: false,
            showDayNight: false,
            showSeconds: true
        })
        compare(widgets[0].style, "dials")
        compare(widgets[0].bgOpacity, 0.75)
        compare(widgets[0].showDifference, false)
        compare(widgets[0].showDayNight, false)
        compare(widgets[0].showSeconds, true)

        widgets = Layouts.desktopAdd(widgets, "clock", 0.6, 0.2)
        widgets = Layouts.desktopConfigure(widgets, "clock", { bgOpacity: 0.5, showSeconds: false, showDate: true })
        var text = Layouts.write("", "DP-1", { widgets: widgets }, "desktop")
        var loaded = Layouts.effective(text, "DP-1", null, "desktop").widgets
        compare(loaded.length, 2)
        compare(loaded[0].id, "worldclock")
        compare(loaded[0].showDifference, false)
        compare(loaded[0].showDayNight, false)
        compare(loaded[0].showSeconds, true)
        compare(loaded[0].analogBg, undefined)
        compare(loaded[1].id, "clock")
        compare(loaded[1].showSeconds, false)
        compare(loaded[1].showDifference, undefined)

        var dirty = JSON.stringify({
            monitors: {
                "DP-1": {
                    widgets: [{ id: "worldclock", bgOpacity: 2.5, showDifference: "bad", showDayNight: 1, showSeconds: "true" }]
                }
            }
        })
        var cleaned = Layouts.effective(dirty, "DP-1", null, "desktop").widgets[0]
        compare(cleaned.bgOpacity, 1)
        compare(cleaned.showDifference, null)
        compare(cleaned.showDayNight, null)
        compare(cleaned.showSeconds, null)
    }

    function test_weather_desktop_overrides_round_trip_and_do_not_clobber_siblings() {
        var widgets = Layouts.desktopAdd([], "weather", 0.3, 0.4)
        compare(widgets.length, 1)
        compare(widgets[0].bgOpacity, -1)
        compare(widgets[0].adaptiveBackdrop, null)
        compare(widgets[0].showDetails, null)
        compare(widgets[0].analogBg, undefined)
        compare(widgets[0].sliderStyle, undefined)
        compare(widgets[0].showDifference, undefined)

        widgets = Layouts.desktopConfigure(widgets, "weather", {
            style: "hourly",
            bgOpacity: 0.75,
            adaptiveBackdrop: false,
            showDetails: false
        })
        compare(widgets[0].style, "hourly")
        compare(widgets[0].bgOpacity, 0.75)
        compare(widgets[0].adaptiveBackdrop, false)
        compare(widgets[0].showDetails, false)

        widgets = Layouts.desktopAdd(widgets, "clock", 0.6, 0.2)
        widgets = Layouts.desktopConfigure(widgets, "clock", { bgOpacity: 0.4, showDate: true })
        var text = Layouts.write("", "DP-1", { widgets: widgets }, "desktop")
        var loaded = Layouts.effective(text, "DP-1", null, "desktop").widgets
        compare(loaded.length, 2)
        compare(loaded[0].id, "weather")
        compare(loaded[0].style, "hourly")
        compare(loaded[0].bgOpacity, 0.75)
        compare(loaded[0].adaptiveBackdrop, false)
        compare(loaded[0].showDetails, false)
        compare(loaded[0].showDate, undefined)
        compare(loaded[1].id, "clock")
        compare(loaded[1].showDate, true)
        compare(loaded[1].adaptiveBackdrop, undefined)
        compare(loaded[1].showDetails, undefined)

        // Legacy styles upgrade cleanly; invalid override values normalize cleanly
        var dirty = JSON.stringify({
            monitors: {
                "DP-1": {
                    widgets: [
                        { id: "weather", style: "compact", bgOpacity: 2.5, adaptiveBackdrop: "yes", showDetails: 0 }
                    ]
                }
            }
        })
        var cleaned = Layouts.effective(dirty, "DP-1", null, "desktop").widgets[0]
        compare(cleaned.style, "card")
        compare(cleaned.bgOpacity, 1)
        compare(cleaned.adaptiveBackdrop, null)
        compare(cleaned.showDetails, null)

        var legacyFull = JSON.stringify({
            monitors: { "DP-1": { widgets: [{ id: "weather", style: "full" }] } }
        })
        compare(Layouts.effective(legacyFull, "DP-1", null, "desktop").widgets[0].style, "forecast")
    }

    function test_resources_desktop_overrides_round_trip_and_do_not_clobber_siblings() {
        compare(Layouts.RESOURCE_METRICS, ["cpu", "memory", "gpu", "network", "disk"])

        var widgets = Layouts.desktopAdd([], "resources", 0.3, 0.4)
        compare(widgets.length, 1)
        compare(widgets[0].bgOpacity, -1)
        compare(widgets[0].resourceMetrics, null)
        compare(widgets[0].showHardware, null)
        compare(widgets[0].analogBg, undefined)
        compare(widgets[0].sliderStyle, undefined)
        compare(widgets[0].adaptiveBackdrop, undefined)

        widgets = Layouts.desktopConfigure(widgets, "resources", {
            style: "arcs",
            bgOpacity: 0.72,
            resourceMetrics: ["cpu", "gpu", "disk"],
            showHardware: false
        })
        compare(widgets[0].style, "arcs")
        compare(widgets[0].bgOpacity, 0.72)
        compare(widgets[0].resourceMetrics, ["cpu", "gpu", "disk"])
        compare(widgets[0].showHardware, false)

        widgets = Layouts.desktopAdd(widgets, "clock", 0.6, 0.2)
        widgets = Layouts.desktopConfigure(widgets, "clock", { bgOpacity: 0.4, showDate: true })
        var text = Layouts.write("", "DP-1", { widgets: widgets }, "desktop")
        var loaded = Layouts.effective(text, "DP-1", null, "desktop").widgets
        compare(loaded.length, 2)
        compare(loaded[0].id, "resources")
        compare(loaded[0].style, "arcs")
        compare(loaded[0].bgOpacity, 0.72)
        compare(loaded[0].resourceMetrics, ["cpu", "gpu", "disk"])
        compare(loaded[0].showHardware, false)
        compare(loaded[0].showDate, undefined)
        compare(loaded[1].id, "clock")
        compare(loaded[1].showDate, true)
        compare(loaded[1].resourceMetrics, undefined)
        compare(loaded[1].showHardware, undefined)

        // Legacy styles upgrade cleanly; invalid override values normalize cleanly
        var dirty = JSON.stringify({
            monitors: {
                "DP-1": {
                    widgets: [
                        { id: "resources", style: "compact", bgOpacity: 2.5,
                          resourceMetrics: ["cpu", "bogus", "cpu"], showHardware: "yes" }
                    ]
                }
            }
        })
        var cleaned = Layouts.effective(dirty, "DP-1", null, "desktop").widgets[0]
        compare(cleaned.style, "pills")
        compare(cleaned.bgOpacity, 1)
        compare(cleaned.resourceMetrics, ["cpu"])
        compare(cleaned.showHardware, null)

        var legacyFull = JSON.stringify({
            monitors: { "DP-1": { widgets: [{ id: "resources", style: "full" }] } }
        })
        compare(Layouts.effective(legacyFull, "DP-1", null, "desktop").widgets[0].style, "bars")
    }

    function test_devices_desktop_overrides_round_trip_and_do_not_clobber_siblings() {
        var widgets = Layouts.desktopAdd([], "devices", 0.3, 0.4)
        compare(widgets.length, 1)
        compare(widgets[0].bgOpacity, -1)
        compare(widgets[0].showMain, null)
        compare(widgets[0].showDetails, null)
        compare(widgets[0].analogBg, undefined)
        compare(widgets[0].adaptiveBackdrop, undefined)

        widgets = Layouts.desktopConfigure(widgets, "devices", {
            style: "bars",
            bgOpacity: 0.65,
            showMain: false,
            showDetails: false
        })
        compare(widgets[0].style, "bars")
        compare(widgets[0].bgOpacity, 0.65)
        compare(widgets[0].showMain, false)
        compare(widgets[0].showDetails, false)

        widgets = Layouts.desktopAdd(widgets, "weather", 0.6, 0.2)
        widgets = Layouts.desktopConfigure(widgets, "weather", { bgOpacity: 0.4, showDetails: true })
        var text = Layouts.write("", "DP-1", { widgets: widgets }, "desktop")
        var loaded = Layouts.effective(text, "DP-1", null, "desktop").widgets
        compare(loaded.length, 2)
        compare(loaded[0].id, "devices")
        compare(loaded[0].style, "bars")
        compare(loaded[0].bgOpacity, 0.65)
        compare(loaded[0].showMain, false)
        compare(loaded[0].showDetails, false)
        compare(loaded[0].adaptiveBackdrop, undefined)
        compare(loaded[1].id, "weather")
        compare(loaded[1].showDetails, true)
        compare(loaded[1].showMain, undefined)

        var dirty = JSON.stringify({
            monitors: {
                "DP-1": {
                    widgets: [
                        { id: "devices", style: "bogus", bgOpacity: 2.5, showMain: "yes", showDetails: 0 }
                    ]
                }
            }
        })
        var cleaned = Layouts.effective(dirty, "DP-1", null, "desktop").widgets[0]
        compare(cleaned.style, "")
        compare(cleaned.bgOpacity, 1)
        compare(cleaned.showMain, null)
        compare(cleaned.showDetails, null)
    }

    function test_health_desktop_overrides_round_trip_and_do_not_clobber_siblings() {
        var widgets = Layouts.desktopAdd([], "health", 0.3, 0.4)
        compare(widgets.length, 1)
        compare(widgets[0].bgOpacity, -1)
        compare(widgets[0].showUpdates, null)
        compare(widgets[0].showUptime, null)
        compare(widgets[0].showProblems, null)
        compare(widgets[0].analogBg, undefined)
        compare(widgets[0].showMain, undefined)

        widgets = Layouts.desktopConfigure(widgets, "health", {
            style: "pills",
            bgOpacity: 0.7,
            showUpdates: false,
            showUptime: false,
            showProblems: false
        })
        compare(widgets[0].style, "pills")
        compare(widgets[0].bgOpacity, 0.7)
        compare(widgets[0].showUpdates, false)
        compare(widgets[0].showUptime, false)
        compare(widgets[0].showProblems, false)

        widgets = Layouts.desktopAdd(widgets, "devices", 0.6, 0.2)
        widgets = Layouts.desktopConfigure(widgets, "devices", { bgOpacity: 0.5, showMain: false })
        var text = Layouts.write("", "DP-1", { widgets: widgets }, "desktop")
        var loaded = Layouts.effective(text, "DP-1", null, "desktop").widgets
        compare(loaded.length, 2)
        compare(loaded[0].id, "health")
        compare(loaded[0].style, "pills")
        compare(loaded[0].bgOpacity, 0.7)
        compare(loaded[0].showUpdates, false)
        compare(loaded[0].showUptime, false)
        compare(loaded[0].showProblems, false)
        compare(loaded[0].showMain, undefined)
        compare(loaded[1].id, "devices")
        compare(loaded[1].showMain, false)
        compare(loaded[1].showUpdates, undefined)

        var dirty = JSON.stringify({
            monitors: {
                "DP-1": {
                    widgets: [
                        { id: "health", style: "bogus", bgOpacity: 2.5, showUpdates: "yes", showUptime: 0, showProblems: "no" }
                    ]
                }
            }
        })
        var cleaned = Layouts.effective(dirty, "DP-1", null, "desktop").widgets[0]
        compare(cleaned.style, "")
        compare(cleaned.bgOpacity, 1)
        compare(cleaned.showUpdates, null)
        compare(cleaned.showUptime, null)
        compare(cleaned.showProblems, null)
    }

    function test_netusage_desktop_overrides_round_trip_and_do_not_clobber_siblings() {
        var widgets = Layouts.desktopAdd([], "netusage", 0.3, 0.4)
        compare(widgets.length, 1)
        compare(widgets[0].bgOpacity, -1)
        compare(widgets[0].showInterface, null)
        compare(widgets[0].showToday, null)
        compare(widgets[0].showVpn, null)
        compare(widgets[0].analogBg, undefined)
        compare(widgets[0].showUpdates, undefined)

        widgets = Layouts.desktopConfigure(widgets, "netusage", {
            style: "compact",
            bgOpacity: 0.7,
            showInterface: false,
            showToday: false,
            showVpn: false
        })
        compare(widgets[0].style, "compact")
        compare(widgets[0].bgOpacity, 0.7)
        compare(widgets[0].showInterface, false)
        compare(widgets[0].showToday, false)
        compare(widgets[0].showVpn, false)

        widgets = Layouts.desktopAdd(widgets, "health", 0.6, 0.2)
        widgets = Layouts.desktopConfigure(widgets, "health", { bgOpacity: 0.5, showUpdates: false })
        var text = Layouts.write("", "DP-1", { widgets: widgets }, "desktop")
        var loaded = Layouts.effective(text, "DP-1", null, "desktop").widgets
        compare(loaded.length, 2)
        compare(loaded[0].id, "netusage")
        compare(loaded[0].style, "compact")
        compare(loaded[0].bgOpacity, 0.7)
        compare(loaded[0].showInterface, false)
        compare(loaded[0].showToday, false)
        compare(loaded[0].showVpn, false)
        compare(loaded[0].showUpdates, undefined)
        compare(loaded[1].id, "health")
        compare(loaded[1].showUpdates, false)
        compare(loaded[1].showInterface, undefined)

        var dirty = JSON.stringify({
            monitors: {
                "DP-1": {
                    widgets: [
                        { id: "netusage", style: "bogus", bgOpacity: 2.5, showInterface: "yes", showToday: 0, showVpn: "no" }
                    ]
                }
            }
        })
        var cleaned = Layouts.effective(dirty, "DP-1", null, "desktop").widgets[0]
        compare(cleaned.style, "")
        compare(cleaned.bgOpacity, 1)
        compare(cleaned.showInterface, null)
        compare(cleaned.showToday, null)
        compare(cleaned.showVpn, null)
    }

    function test_disks_desktop_overrides_round_trip_and_do_not_clobber_siblings() {
        var widgets = Layouts.desktopAdd([], "disks", 0.3, 0.4)
        compare(widgets.length, 1)
        compare(widgets[0].bgOpacity, -1)
        compare(widgets[0].showRoot, null)
        compare(widgets[0].showUnmounted, null)
        compare(widgets[0].showActions, null)
        compare(widgets[0].analogBg, undefined)
        compare(widgets[0].showInterface, undefined)

        widgets = Layouts.desktopConfigure(widgets, "disks", {
            style: "rings",
            bgOpacity: 0.65,
            showRoot: false,
            showUnmounted: false,
            showActions: false
        })
        compare(widgets[0].style, "rings")
        compare(widgets[0].bgOpacity, 0.65)
        compare(widgets[0].showRoot, false)
        compare(widgets[0].showUnmounted, false)
        compare(widgets[0].showActions, false)

        widgets = Layouts.desktopAdd(widgets, "netusage", 0.6, 0.2)
        widgets = Layouts.desktopConfigure(widgets, "netusage", { bgOpacity: 0.5, showToday: false })
        var text = Layouts.write("", "DP-1", { widgets: widgets }, "desktop")
        var loaded = Layouts.effective(text, "DP-1", null, "desktop").widgets
        compare(loaded.length, 2)
        compare(loaded[0].id, "disks")
        compare(loaded[0].style, "rings")
        compare(loaded[0].bgOpacity, 0.65)
        compare(loaded[0].showRoot, false)
        compare(loaded[0].showUnmounted, false)
        compare(loaded[0].showActions, false)
        compare(loaded[0].showToday, undefined)
        compare(loaded[1].id, "netusage")
        compare(loaded[1].showToday, false)
        compare(loaded[1].showRoot, undefined)

        var dirty = JSON.stringify({
            monitors: {
                "DP-1": {
                    widgets: [
                        { id: "disks", style: "bogus", bgOpacity: 2.5, showRoot: "yes", showUnmounted: 0, showActions: "no" }
                    ]
                }
            }
        })
        var cleaned = Layouts.effective(dirty, "DP-1", null, "desktop").widgets[0]
        compare(cleaned.style, "")
        compare(cleaned.bgOpacity, 1)
        compare(cleaned.showRoot, null)
        compare(cleaned.showUnmounted, null)
        compare(cleaned.showActions, null)
    }

    function test_market_desktop_overrides_round_trip_and_do_not_clobber_siblings() {
        var widgets = Layouts.desktopAdd([], "market", 0.3, 0.4)
        compare(widgets.length, 1)
        compare(widgets[0].bgOpacity, -1)
        compare(widgets[0].showSparkline, null)
        compare(widgets[0].showChange, null)
        compare(widgets[0].analogBg, undefined)
        compare(widgets[0].showRoot, undefined)

        widgets = Layouts.desktopConfigure(widgets, "market", {
            style: "cards",
            bgOpacity: 0.75,
            showSparkline: false,
            showChange: false
        })
        compare(widgets[0].style, "cards")
        compare(widgets[0].bgOpacity, 0.75)
        compare(widgets[0].showSparkline, false)
        compare(widgets[0].showChange, false)

        widgets = Layouts.desktopAdd(widgets, "disks", 0.6, 0.2)
        widgets = Layouts.desktopConfigure(widgets, "disks", { bgOpacity: 0.5, showRoot: false })
        var text = Layouts.write("", "DP-1", { widgets: widgets }, "desktop")
        var loaded = Layouts.effective(text, "DP-1", null, "desktop").widgets
        compare(loaded.length, 2)
        compare(loaded[0].id, "market")
        compare(loaded[0].style, "cards")
        compare(loaded[0].bgOpacity, 0.75)
        compare(loaded[0].showSparkline, false)
        compare(loaded[0].showChange, false)
        compare(loaded[0].showRoot, undefined)
        compare(loaded[1].id, "disks")
        compare(loaded[1].showRoot, false)
        compare(loaded[1].showSparkline, undefined)

        var dirty = JSON.stringify({
            monitors: {
                "DP-1": {
                    widgets: [
                        { id: "market", style: "bogus", bgOpacity: 2.5, showSparkline: "yes", showChange: 0 }
                    ]
                }
            }
        })
        var cleaned = Layouts.effective(dirty, "DP-1", null, "desktop").widgets[0]
        compare(cleaned.style, "")
        compare(cleaned.bgOpacity, 1)
        compare(cleaned.showSparkline, null)
        compare(cleaned.showChange, null)
    }

    function test_containers_desktop_overrides_round_trip_and_do_not_clobber_siblings() {
        var widgets = Layouts.desktopAdd([], "containers", 0.3, 0.4)
        compare(widgets.length, 1)
        compare(widgets[0].bgOpacity, -1)
        compare(widgets[0].runningOnly, null)
        compare(widgets[0].showActions, null)
        compare(widgets[0].analogBg, undefined)
        compare(widgets[0].showRoot, undefined)
        compare(widgets[0].showSparkline, undefined)

        widgets = Layouts.desktopConfigure(widgets, "containers", {
            style: "compact",
            bgOpacity: 0.7,
            runningOnly: true,
            showActions: false
        })
        compare(widgets[0].style, "compact")
        compare(widgets[0].bgOpacity, 0.7)
        compare(widgets[0].runningOnly, true)
        compare(widgets[0].showActions, false)

        widgets = Layouts.desktopAdd(widgets, "disks", 0.6, 0.2)
        widgets = Layouts.desktopConfigure(widgets, "disks", { bgOpacity: 0.5, showRoot: false, showActions: true })
        var text = Layouts.write("", "DP-1", { widgets: widgets }, "desktop")
        var loaded = Layouts.effective(text, "DP-1", null, "desktop").widgets
        compare(loaded.length, 2)
        compare(loaded[0].id, "containers")
        compare(loaded[0].style, "compact")
        compare(loaded[0].bgOpacity, 0.7)
        compare(loaded[0].runningOnly, true)
        compare(loaded[0].showActions, false)
        compare(loaded[0].showRoot, undefined)
        compare(loaded[1].id, "disks")
        compare(loaded[1].showRoot, false)
        compare(loaded[1].showActions, true)
        compare(loaded[1].runningOnly, undefined)

        var dirty = JSON.stringify({
            monitors: {
                "DP-1": {
                    widgets: [
                        { id: "containers", style: "bogus", bgOpacity: 2.5, runningOnly: "yes", showActions: 0 }
                    ]
                }
            }
        })
        var cleaned = Layouts.effective(dirty, "DP-1", null, "desktop").widgets[0]
        compare(cleaned.style, "")
        compare(cleaned.bgOpacity, 1)
        compare(cleaned.runningOnly, null)
        compare(cleaned.showActions, null)
    }

    function test_image_desktop_overrides_round_trip_and_legacy_styles() {
        var widgets = Layouts.desktopAdd([], "image", 0.3, 0.4)
        compare(widgets.length, 1)
        compare(widgets[0].bgOpacity, -1)
        compare(widgets[0].photoPath, "")
        compare(widgets[0].fitMode, "")
        compare(widgets[0].rotationSeconds, 0)
        compare(widgets[0].caption, "")
        compare(widgets[0].analogBg, undefined)
        compare(widgets[0].runningOnly, undefined)

        widgets = Layouts.desktopConfigure(widgets, "image", {
            style: "polaroid",
            bgOpacity: 0.85,
            photoPath: "~/Pictures",
            fitMode: "contain",
            rotationSeconds: 300,
            caption: "Mountain Sunset"
        })
        compare(widgets[0].style, "polaroid")
        compare(widgets[0].bgOpacity, 0.85)
        compare(widgets[0].photoPath, "~/Pictures")
        compare(widgets[0].fitMode, "contain")
        compare(widgets[0].rotationSeconds, 300)
        compare(widgets[0].caption, "Mountain Sunset")

        widgets = Layouts.desktopAdd(widgets, "clock", 0.6, 0.2)
        widgets = Layouts.desktopConfigure(widgets, "clock", { bgOpacity: 0.5 })
        var text = Layouts.write("", "DP-1", { widgets: widgets }, "desktop")
        var loaded = Layouts.effective(text, "DP-1", null, "desktop").widgets
        compare(loaded.length, 2)
        compare(loaded[0].id, "image")
        compare(loaded[0].style, "polaroid")
        compare(loaded[0].bgOpacity, 0.85)
        compare(loaded[0].photoPath, "~/Pictures")
        compare(loaded[0].fitMode, "contain")
        compare(loaded[0].rotationSeconds, 300)
        compare(loaded[0].caption, "Mountain Sunset")
        compare(loaded[0].analogBg, undefined)
        compare(loaded[1].id, "clock")
        compare(loaded[1].photoPath, undefined)

        var legacy = JSON.stringify({
            monitors: {
                "DP-1": {
                    widgets: [
                        { id: "image", style: "frame" },
                        { id: "clock", x: 0.2, y: 0.2 }
                    ]
                }
            }
        })
        compare(Layouts.effective(legacy, "DP-1", null, "desktop").widgets[0].style, "polaroid")

        var legacyCover = JSON.stringify({
            monitors: { "DP-1": { widgets: [{ id: "image", style: "cover" }] } }
        })
        compare(Layouts.effective(legacyCover, "DP-1", null, "desktop").widgets[0].style, "rounded")

        var legacyContain = JSON.stringify({
            monitors: { "DP-1": { widgets: [{ id: "image", style: "contain" }] } }
        })
        compare(Layouts.effective(legacyContain, "DP-1", null, "desktop").widgets[0].style, "rounded")

        var dirty = JSON.stringify({
            monitors: {
                "DP-1": {
                    widgets: [
                        { id: "image", style: "bogus", bgOpacity: 2.5, fitMode: "stretch", rotationSeconds: -10 }
                    ]
                }
            }
        })
        var cleaned = Layouts.effective(dirty, "DP-1", null, "desktop").widgets[0]
        compare(cleaned.style, "")
        compare(cleaned.bgOpacity, 1)
        compare(cleaned.fitMode, "")
        compare(cleaned.rotationSeconds, -1)
    }

    function test_multi_instance_image_widgets_and_single_instance_others() {
        compare(Layouts.MAX_IMAGE_INSTANCES, 8)
        compare(Layouts.isImageId("image"), true)
        compare(Layouts.isImageId("image-2"), true)
        compare(Layouts.isImageId("image-8"), true)
        compare(Layouts.isImageId("image-foo"), false)
        compare(Layouts.isImageId("clock"), false)

        // Adding multiple image widgets allocates image, image-2, image-3 with offset
        var widgets = Layouts.desktopAdd([], "image", 0.3, 0.4, "desktop")
        compare(widgets.length, 1)
        compare(widgets[0].id, "image")
        compare(widgets[0].x, 0.3)
        compare(widgets[0].y, 0.4)

        widgets = Layouts.desktopAdd(widgets, "image", 0.3, 0.4, "desktop")
        compare(widgets.length, 2)
        compare(widgets[1].id, "image-2")
        verify(widgets[1].x > 0.3)
        verify(widgets[1].y > 0.4)

        widgets = Layouts.desktopAdd(widgets, "image", 0.3, 0.4, "desktop")
        compare(widgets.length, 3)
        compare(widgets[2].id, "image-3")

        // Independent configuration per instance
        widgets = Layouts.desktopConfigure(widgets, "image", {
            photoPath: "/tmp/album-a",
            rotationSeconds: 15,
            style: "polaroid"
        }, "desktop")
        widgets = Layouts.desktopConfigure(widgets, "image-2", {
            photoPath: "/tmp/album-b",
            rotationSeconds: 1800,
            style: "circle",
            caption: "Second"
        }, "desktop")

        var text = Layouts.write("", "DP-1", { widgets: widgets }, "desktop")
        var loaded = Layouts.effective(text, "DP-1", null, "desktop").widgets
        compare(loaded.length, 3)
        compare(loaded[0].id, "image")
        compare(loaded[0].photoPath, "/tmp/album-a")
        compare(loaded[0].rotationSeconds, 15)
        compare(loaded[0].style, "polaroid")
        compare(loaded[1].id, "image-2")
        compare(loaded[1].photoPath, "/tmp/album-b")
        compare(loaded[1].rotationSeconds, 1800)
        compare(loaded[1].style, "circle")
        compare(loaded[1].caption, "Second")
        compare(loaded[2].id, "image-3")
        compare(loaded[2].photoPath, "")

        // Removing image-2 leaves image and image-3; next add reuses image-2
        widgets = Layouts.desktopRemove(loaded, "image-2")
        compare(widgets.map(function (w) { return w.id }), ["image", "image-3"])
        compare(Layouts.nextImageId(widgets), "image-2")
        widgets = Layouts.desktopAdd(widgets, "image", 0.2, 0.2, "desktop")
        compare(widgets[2].id, "image-2")

        // Capped at MAX_IMAGE_INSTANCES
        var many = []
        for (var i = 0; i < Layouts.MAX_IMAGE_INSTANCES + 2; i++)
            many = Layouts.desktopAdd(many, "image", 0.2, 0.2, "desktop")
        compare(many.length, Layouts.MAX_IMAGE_INSTANCES)
        compare(Layouts.nextImageId(many), "")

        // Sanitize caps image* count and rejects duplicate exact ids + non-image duplicates
        var dupRaw = JSON.stringify({
            monitors: {
                "DP-1": {
                    widgets: [
                        { id: "clock", x: 0.1, y: 0.1 },
                        { id: "clock", x: 0.2, y: 0.2 },
                        { id: "image", x: 0.3, y: 0.3 },
                        { id: "image-2", x: 0.4, y: 0.4 },
                        { id: "image-2", x: 0.5, y: 0.5 }
                    ]
                }
            }
        })
        var cleanedDup = Layouts.effective(dupRaw, "DP-1", null, "desktop").widgets
        compare(cleanedDup.map(function (w) { return w.id }), ["clock", "image", "image-2"])

        // Non-image widgets remain single-instance on desktopAdd
        var clocks = Layouts.desktopAdd([], "clock", 0.2, 0.2, "desktop")
        clocks = Layouts.desktopAdd(clocks, "clock", 0.4, 0.4, "desktop")
        compare(clocks.length, 1)
    }

    function test_visualizer_exclusive_rotation_and_unrestricted_free_dimensions() {
        compare(Layouts.VISUALIZER_MIN_W, 80)
        compare(Layouts.VISUALIZER_MAX_W, 3840)
        compare(Layouts.VISUALIZER_MIN_H, 36)
        compare(Layouts.VISUALIZER_MAX_H, 2160)
        compare(Layouts.VISUALIZER_PLACEMENTS, ["free", "bottom", "top", "left", "right", "topBottom", "leftRight", "allEdges"])
        compare(Layouts.VISUALIZER_COLOR_MODES, ["frame", "theme", "gradient"])

        var widgets = Layouts.desktopAdd([], "visualizer", 0.1, 0.8, "desktop")
        compare(widgets.length, 1)
        compare(widgets[0].id, "visualizer")
        compare(widgets[0].w, 520)
        compare(widgets[0].h, 140)
        compare(widgets[0].rotation, 0)
        compare(widgets[0].bgOpacity, -1)
        compare(widgets[0].adaptiveTint, null)
        compare(widgets[0].hideOnSilence, null)
        compare(widgets[0].placement, "free")
        compare(widgets[0].colorMode, "theme")
        compare(widgets[0].analogBg, undefined)

        // Unrestricted free W/H, exclusive rotation (0..359), horizon style, edge placement, gradient colorMode
        widgets = Layouts.desktopConfigure(widgets, "visualizer", {
            style: "horizon",
            w: 1920,
            h: 400,
            rotation: 90,
            bgOpacity: 0.75,
            adaptiveTint: false,
            hideOnSilence: false,
            placement: "topBottom",
            colorMode: "gradient"
        }, "desktop")
        compare(widgets[0].style, "horizon")
        compare(widgets[0].w, 1920)
        compare(widgets[0].h, 400)
        compare(widgets[0].rotation, 90)
        compare(widgets[0].bgOpacity, 0.75)
        compare(widgets[0].adaptiveTint, false)
        compare(widgets[0].hideOnSilence, false)
        compare(widgets[0].placement, "topBottom")
        compare(widgets[0].colorMode, "gradient")

        widgets = Layouts.desktopConfigure(widgets, "visualizer", {
            w: 2560,
            h: 1200,
            rotation: -90
        }, "desktop")
        compare(widgets[0].w, 2560)
        compare(widgets[0].h, 1200)
        compare(widgets[0].rotation, 270)

        // Add sibling clock with huge w/h/rotation/placement/colorMode -> clock stays capped and NEVER stores visualizer fields
        widgets = Layouts.desktopAdd(widgets, "clock", 0.5, 0.2, "desktop")
        widgets = Layouts.desktopConfigure(widgets, "clock", {
            w: 2560,
            h: 1200,
            rotation: 45,
            placement: "allEdges",
            colorMode: "gradient"
        }, "desktop")
        compare(widgets[1].w, Layouts.WIDGET_MAX_W)
        compare(widgets[1].h, Layouts.WIDGET_MAX_H)
        compare(widgets[1].rotation, undefined)
        compare(widgets[1].placement, undefined)
        compare(widgets[1].colorMode, undefined)

        var text = Layouts.write("", "DP-1", { widgets: widgets }, "desktop")
        var loaded = Layouts.effective(text, "DP-1", null, "desktop").widgets
        compare(loaded.length, 2)
        compare(loaded[0].id, "visualizer")
        compare(loaded[0].style, "horizon")
        compare(loaded[0].w, 2560)
        compare(loaded[0].h, 1200)
        compare(loaded[0].rotation, 270)
        compare(loaded[0].adaptiveTint, false)
        compare(loaded[0].hideOnSilence, false)
        compare(loaded[0].placement, "topBottom")
        compare(loaded[0].colorMode, "gradient")
        widgets = Layouts.desktopConfigure(widgets, "visualizer", { colorMode: "frame" }, "desktop")
        compare(widgets[0].colorMode, "frame")
        var frameDoc = Layouts.write("", "DP-1", { widgets: widgets }, "desktop")
        var reloadedFrame = Layouts.effective(frameDoc, "DP-1", null, "desktop").widgets
        compare(reloadedFrame[0].colorMode, "frame")
        compare(loaded[1].id, "clock")
        compare(loaded[1].w, Layouts.WIDGET_MAX_W)
        compare(loaded[1].h, Layouts.WIDGET_MAX_H)
        compare(loaded[1].rotation, undefined)
        compare(loaded[1].placement, undefined)
        compare(loaded[1].colorMode, undefined)

        // Dirty input sanitization
        var dirty = JSON.stringify({
            monitors: {
                "DP-1": {
                    widgets: [
                        { id: "visualizer", style: "bogus", w: 9999, h: 10, rotation: 360, bgOpacity: 3.0, adaptiveTint: "yes", hideOnSilence: 1, placement: "diagonal", colorMode: "neon" },
                        { id: "image", w: 2000, h: 1000, rotation: 180, placement: "bottom", colorMode: "gradient" }
                    ]
                }
            }
        })
        var cleaned = Layouts.effective(dirty, "DP-1", null, "desktop").widgets
        compare(cleaned[0].style, "")
        compare(cleaned[0].w, 3840)
        compare(cleaned[0].h, 36)
        compare(cleaned[0].rotation, 0)
        compare(cleaned[0].bgOpacity, 1)
        compare(cleaned[0].adaptiveTint, null)
        compare(cleaned[0].hideOnSilence, null)
        compare(cleaned[0].placement, "")
        compare(cleaned[0].colorMode, "")
        compare(cleaned[1].w, Layouts.WIDGET_MAX_W)
        compare(cleaned[1].h, Layouts.WIDGET_MAX_H)
        compare(cleaned[1].rotation, undefined)
        compare(cleaned[1].placement, undefined)
        compare(cleaned[1].colorMode, undefined)
    }
}
