import QtQuick
import QtTest
import "../../kit/presets.js" as Presets

// Look presets: the pure document shared by the desktop menu and the settings
// page. A preset keeps the look and the picture on screen, never the rotation
// queue.
TestCase {
    name: "Presets"

    function test_capture_reads_the_look_with_typed_numbers() {
        var values = Presets.capture({
            appearance: "dark",
            surfaceStyle: "solid",
            surfaceOpacity: "0.85",
            radius: "18",
            blurStrength: "8",
            spacing: "12",
            fontBase: "13",
            colorScheme: "vivid",
            colorContrast: "1",
            systemColor: "",
            wallpaperEffect: "none",
            wallpaper: "/tmp/picture.png",
            wallpaperType: "image",
            unrelated: "kept"
        })
        compare(values.appearance, "dark")
        compare(values.surfaceStyle, "solid")
        compare(values.surfaceOpacity, 0.85)
        compare(values.radius, 18)
        compare(values.colorContrast, 1)
        compare(values.wallpaper, "/tmp/picture.png")
        compare(values.wallpaperType, "image")
        compare(values.unrelated, undefined)
    }

    function test_capture_without_a_picture_does_not_clear_one() {
        var values = Presets.capture({ appearance: "auto", wallpaper: "", wallpaperType: "" })
        compare(values.wallpaper, undefined)
        compare(values.wallpaperType, undefined)
    }

    function test_factory_looks_have_no_wallpaper() {
        var all = Presets.factory()
        compare(all.length, 3)
        compare(all[0].id, "glass")
        compare(all[1].id, "charcoal")
        compare(all[2].id, "vivid")
        for (var i = 0; i < all.length; i++)
            compare(all[i].values.wallpaper, undefined)
    }

    function test_decode_drops_unknown_fields_and_bad_documents() {
        compare(Presets.decode("not json").length, 0)
        compare(Presets.decode("{}").length, 0)
        var list = Presets.decode(JSON.stringify([
            { id: "u1", name: "Mine", values: { radius: "20", bogus: "x" } }
        ]))
        compare(list.length, 1)
        compare(list[0].values.radius, 20)
        compare(list[0].values.bogus, undefined)
    }

    function test_encode_round_trips() {
        var text = Presets.encode([{ id: "u1", name: "Mine", values: { radius: 20, appearance: "dark" } }])
        var list = Presets.decode(text)
        compare(list.length, 1)
        compare(list[0].name, "Mine")
        compare(list[0].values.radius, 20)
        compare(list[0].values.appearance, "dark")
    }

    function test_add_rename_and_remove() {
        var list = Presets.add([], "  Night glass  ", { radius: 20 })
        compare(list.length, 1)
        compare(list[0].name, "Night glass")
        var id = list[0].id
        compare(Presets.add(list, "   ", { radius: 4 }).length, 1)
        list = Presets.rename(list, id, "Day glass")
        compare(list[0].name, "Day glass")
        compare(Presets.remove(list, id).length, 0)
    }

    function test_matches_compares_only_the_stored_fields() {
        var preset = { values: { appearance: "dark", radius: 18 } }
        verify(Presets.matches(preset, { appearance: "dark", radius: "18", spacing: "4" }))
        verify(!Presets.matches(preset, { appearance: "light", radius: "18" }))
    }

    function test_capture_keeps_theme_transition_and_optional_wallpapers() {
        var values = Presets.capture({
            appearance: "dark",
            colorTheme: "nord",
            wallpaperTransition: "stained",
            wallpaperTransitionTime: "2400",
            lockscreenWallpaper: "/tmp/lock.png",
            wallpaperLight: "/tmp/light.png"
        })
        compare(values.colorTheme, "nord")
        compare(values.wallpaperTransition, "stained")
        compare(values.wallpaperTransitionTime, 2400)
        compare(typeof values.wallpaperTransitionTime, "number")
        compare(values.lockscreenWallpaper, "/tmp/lock.png")
        compare(values.wallpaperLight, "/tmp/light.png")

        var emptyOptional = Presets.capture({
            appearance: "dark",
            colorTheme: "",
            wallpaperTransition: "random",
            wallpaperTransitionTime: 1600,
            lockscreenWallpaper: "",
            wallpaperLight: ""
        })
        compare(emptyOptional.colorTheme, "")
        compare(emptyOptional.wallpaperTransition, "random")
        compare(emptyOptional.wallpaperTransitionTime, 1600)
        compare(emptyOptional.lockscreenWallpaper, undefined)
        compare(emptyOptional.wallpaperLight, undefined)
    }

    function test_factory_looks_clear_color_theme() {
        var all = Presets.factory()
        compare(all.length, 3)
        for (var i = 0; i < all.length; i++)
            compare(all[i].values.colorTheme, "")

        var prefsWithoutColorTheme = {
            appearance: "auto",
            surfaceStyle: "glass",
            surfaceOpacity: 0.9,
            radius: 18,
            blurStrength: 8,
            spacing: 12,
            fontBase: 13,
            colorScheme: "tonal",
            colorContrast: 0,
            systemColor: "",
            wallpaperEffect: "none"
        }
        verify(Presets.matches(all[0], prefsWithoutColorTheme))
        prefsWithoutColorTheme.colorTheme = ""
        verify(Presets.matches(all[0], prefsWithoutColorTheme))
        prefsWithoutColorTheme.colorTheme = "nord"
        verify(!Presets.matches(all[0], prefsWithoutColorTheme))
    }

    function test_sections_capture_desktop_bar_and_dock_keys() {
        compare(Presets.SECTION_NAMES, ["appearance", "wallpaper", "desktop", "bar", "dock", "lockscreen", "aod"])
        compare(Presets.SECTIONS.desktop.desktopLayout, "string")
        compare(Presets.SECTIONS.desktop.desktopSync, "boolean")
        compare(Presets.SECTIONS.bar.barEdge, "string")
        compare(Presets.SECTIONS.bar.barSize, "number")
        compare(Presets.SECTIONS.dock.dockEnabled, "boolean")
        compare(Presets.SECTIONS.lockscreen.lockscreenBlur, "number")
        compare(Presets.SECTIONS.lockscreen.lockscreenPrivacy, "boolean")
        compare(Presets.SECTIONS.aod.aodEnabled, "boolean")
        compare(Presets.SECTIONS.aod.aodBrightness, "number")

        var full = Presets.capture({
            appearance: "dark",
            wallpaper: "/tmp/pic.png",
            desktopLayout: "{\"shared\":[]}",
            desktopSync: "true",
            barEdge: "top",
            barStyle: "pill",
            barSize: "38",
            barLayout: "{}",
            panelLayout: "{}",
            dockEnabled: "true",
            dockEdge: "bottom",
            dockAutohide: "false",
            dockAttached: "true",
            dockMagnify: "planet"
        })
        compare(full.desktopLayout, "{\"shared\":[]}")
        compare(full.desktopSync, true)
        compare(full.barEdge, "top")
        compare(full.barStyle, "pill")
        compare(full.barSize, 38)
        compare(full.barLayout, "{}")
        compare(full.panelLayout, "{}")
        compare(full.dockEnabled, true)
        compare(full.dockEdge, "bottom")
        compare(full.dockAutohide, false)
        compare(full.dockAttached, true)
        compare(full.dockMagnify, "planet")
    }

    function test_capture_filters_to_requested_sections() {
        var partial = Presets.capture({
            appearance: "dark",
            wallpaper: "/tmp/pic.png",
            desktopLayout: "{\"shared\":[]}",
            barEdge: "left",
            barSize: "36",
            dockEnabled: "true",
            dockEdge: "bottom"
        }, ["bar", "dock"])
        compare(partial.appearance, undefined)
        compare(partial.wallpaper, undefined)
        compare(partial.desktopLayout, undefined)
        compare(partial.barEdge, "left")
        compare(partial.barSize, 36)
        compare(partial.dockEnabled, true)
        compare(partial.dockEdge, "bottom")
    }

    function test_sections_of_and_by_id() {
        compare(Presets.sectionsOf({ appearance: "dark", barEdge: "top", dockEnabled: false }),
                ["appearance", "bar", "dock"])
        compare(Presets.sectionsOf({}), [])

        var saved = [{ id: "u1", name: "Custom", values: { radius: 12 } }]
        compare(Presets.byId(saved, "glass").id, "glass")
        compare(Presets.byId(saved, "u1").name, "Custom")
        compare(Presets.byId(saved, "missing"), null)
    }
}
