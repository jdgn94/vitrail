import QtQuick
import QtTest
import "../../kit/color.js" as Color
import "../../kit/shapes.js" as Shapes
import "../../kit/themes.js" as Themes

TestCase {
    name: "Themes"

    function numbers(path) {
        return (path.match(/-?\d+(\.\d+)?/g) || []).map(Number)
    }

    function test_pie_paths_guard_non_positive_sizes() {
        compare(Shapes.pieTopPath(0), "")
        compare(Shapes.pieBottomLeftPath(0), "")
        compare(Shapes.pieBottomRightPath(-10), "")
    }

    function test_pie_paths_stay_inside_box() {
        var fns = [Shapes.pieTopPath, Shapes.pieBottomLeftPath, Shapes.pieBottomRightPath]
        for (var i = 0; i < fns.length; i++) {
            var path = fns[i](52)
            verify(/^M .+ A .+ Z$/.test(path), path)
            var values = numbers(path)
            verify(values.length >= 6)
            for (var j = 0; j < values.length; j++)
                verify(values[j] >= 0 && values[j] <= 52, path + " -> " + values[j])
        }
        compare(Shapes.pieTopPath(52), "M 0 26 A 26 26 0 0 1 52 26 Z")
        compare(Shapes.pieBottomLeftPath(52), "M 26 26 L 26 52 A 26 26 0 0 1 0 26 Z")
        compare(Shapes.pieBottomRightPath(52), "M 26 26 L 52 26 A 26 26 0 0 1 26 52 Z")
    }

    function test_wallpaper_schemes_has_all_ten_schemes() {
        compare(Themes.WALLPAPER_SCHEMES.length, 10)
        var expected = [
            "tonal", "content", "expressive", "fidelity", "vibrant",
            "neutral", "monochrome", "rainbow", "fruit-salad", "smart"
        ]
        for (var i = 0; i < expected.length; i++)
            verify(Themes.WALLPAPER_SCHEMES.indexOf(expected[i]) >= 0, expected[i])
    }

    function test_preset_themes_are_32_unique_valid_entries() {
        compare(Themes.PRESET_THEMES.length, 32)
        var seen = {}
        for (var i = 0; i < Themes.PRESET_THEMES.length; i++) {
            var entry = Themes.PRESET_THEMES[i]
            verify(entry.id && !seen[entry.id], "duplicate or empty id: " + entry.id)
            seen[entry.id] = true
            verify(entry.name && entry.name.length > 0, entry.id)
            verify(Color.isHex(entry.seed), entry.id + " seed: " + entry.seed)
            verify(Themes.WALLPAPER_SCHEMES.indexOf(entry.scheme) >= 0, entry.id + " scheme: " + entry.scheme)
            compare(entry.dark.length, 3, entry.id + " dark")
            compare(entry.light.length, 3, entry.id + " light")
            for (var c = 0; c < 3; c++) {
                verify(Color.isHex(entry.dark[c]), entry.id + " dark[" + c + "]")
                verify(Color.isHex(entry.light[c]), entry.id + " light[" + c + "]")
            }
        }
    }

    function test_preview_for_seed_produces_valid_triplets() {
        for (var i = 0; i < Themes.WALLPAPER_SCHEMES.length; i++) {
            var scheme = Themes.WALLPAPER_SCHEMES[i]
            var dark = Themes.previewForSeed("#336699", scheme, true)
            var light = Themes.previewForSeed("#336699", scheme, false)
            compare(dark.length, 3)
            compare(light.length, 3)
            for (var c = 0; c < 3; c++) {
                verify(Color.isHex(dark[c]))
                verify(Color.isHex(light[c]))
            }
            verify(dark[0] !== light[0], scheme)
        }
        var mono = Themes.previewForSeed("#ff3366", "monochrome", true)
        compare(Color.hexToHsl(mono[0]).s, 0)
    }

    function test_wallpaper_previews_prefers_schemes_doc_and_falls_back() {
        var doc = {
            tonal: {
                dark: ["#112233", "#445566", "#778899"],
                light: ["#aabbcc", "#ddeeff", "#123456"]
            },
            vibrant: {
                dark: ["not-a-hex", "#111111", "#222222"],
                light: ["#333333", "#444444", "#555555"]
            }
        }
        var darkList = Themes.wallpaperPreviews(doc, { source_color: "#336699" }, true)
        compare(darkList.length, 10)
        compare(darkList[0].key, "tonal")
        compare(darkList[0].colors, ["#112233", "#445566", "#778899"])
        verify(Color.isHex(darkList[4].colors[0]))
        verify(darkList[4].colors[0] !== "not-a-hex")

        var lightList = Themes.wallpaperPreviews(doc, { primary: "#55aa88" }, false)
        compare(lightList[0].colors, ["#aabbcc", "#ddeeff", "#123456"])
        compare(lightList[4].key, "vibrant")
        compare(lightList[4].colors, ["#333333", "#444444", "#555555"])

        var fallbackList = Themes.wallpaperPreviews(null, null, true)
        compare(fallbackList.length, 10)
        for (var i = 0; i < fallbackList.length; i++) {
            compare(fallbackList[i].colors.length, 3)
            verify(Color.isHex(fallbackList[i].colors[0]))
        }
    }

    function test_custom_themes_decode_add_update_remove_and_roundtrip() {
        compare(Themes.decodeCustom("not json").length, 0)
        compare(Themes.decodeCustom("{}").length, 0)
        compare(Themes.decodeCustom('[{"id":"","name":"x"},{"id":"a","name":""}]').length, 0)

        var decoded = Themes.decodeCustom(JSON.stringify([
            { id: "c1", name: "  Ocean  ", seed: "ABC", scheme: "bogus", contrast: 4 }
        ]))
        compare(decoded.length, 1)
        compare(decoded[0].name, "Ocean")
        compare(decoded[0].seed, "#aabbcc")
        compare(decoded[0].scheme, "tonal")
        compare(decoded[0].contrast, 1)

        var list = Themes.addCustom([], "  ", "#112233", "vibrant", 0)
        compare(list.length, 0)

        list = Themes.addCustom(list, "  Sunset  ", "#ff6633", "expressive", -0.5)
        compare(list.length, 1)
        var id = list[0].id
        compare(list[0].name, "Sunset")
        compare(list[0].seed, "#ff6633")
        compare(list[0].scheme, "expressive")
        compare(list[0].contrast, -0.5)

        list = Themes.updateCustom(list, id, "Dawn", "#3399ff", "vibrant", 0.4)
        compare(list.length, 1)
        compare(list[0].id, id)
        compare(list[0].name, "Dawn")
        compare(list[0].seed, "#3399ff")
        compare(list[0].scheme, "vibrant")
        compare(list[0].contrast, 0.4)

        var roundtrip = Themes.decodeCustom(Themes.encodeCustom(list))
        compare(roundtrip.length, 1)
        compare(roundtrip[0].id, id)
        compare(roundtrip[0].name, "Dawn")
        compare(roundtrip[0].seed, "#3399ff")

        verify(Themes.findPreset("catppuccin-mocha") !== null)
        compare(Themes.findPreset("missing"), null)
        verify(Themes.findCustom(list, id) !== null)
        compare(Themes.findCustom(list, "missing"), null)

        compare(Themes.removeCustom(list, id).length, 0)
    }

    function test_active_summary_covers_all_modes() {
        var tr = function (key) { return "tr:" + key }
        var custom = [{ id: "c1", name: "My Theme", seed: "#112233", scheme: "vibrant", contrast: 0 }]

        var wall = Themes.activeSummary({ colorTheme: "", colorScheme: "expressive", systemColor: "" }, custom, tr)
        compare(wall.kind, "wallpaper")
        compare(wall.name, "tr:palette.scheme.expressive")
        compare(wall.source, "tr:palette.source")

        var manual = Themes.activeSummary({ colorTheme: "", colorScheme: "tonal", systemColor: "#ff5500" }, custom, tr)
        compare(manual.kind, "wallpaper")
        compare(manual.name, "tr:palette.scheme.tonal")
        verify(manual.source.indexOf("#ff5500") >= 0)
        verify(manual.source !== wall.source)

        var preset = Themes.activeSummary({ colorTheme: "nord", colorScheme: "tonal", systemColor: "" }, custom, tr)
        compare(preset.kind, "theme")
        compare(preset.name, "Nord")
        compare(preset.source, "tr:palette.scheme.neutral")

        var customSum = Themes.activeSummary({ colorTheme: "c1", colorScheme: "tonal", systemColor: "" }, custom, tr)
        compare(customSum.kind, "custom")
        compare(customSum.name, "My Theme")
        compare(customSum.source, "tr:palette.scheme.vibrant")

        var unknown = Themes.activeSummary({ colorTheme: "deleted-id", colorScheme: "content", systemColor: "" }, custom, tr)
        compare(unknown.kind, "wallpaper")
        compare(unknown.name, "tr:palette.scheme.content")
    }
}
