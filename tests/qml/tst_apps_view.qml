import QtQuick
import QtTest
import "../../shell/appsview.js" as View

// Pure helpers of the Applications page.
TestCase {
    name: "AppsView"

    function test_requests_percent_encode_their_payloads() {
        compare(View.request("run", ["spotify.desktop"]), "run:spotify.desktop")
        compare(View.request("remove-app", ["my app:1.desktop"]), "remove-app:my%20app%3A1.desktop")
        compare(View.request("defaults", ["browser", "firefox.desktop"]), "defaults:browser:firefox.desktop")
        compare(View.request("autostart-toggle", ["a b.desktop", "off"]), "autostart-toggle:a%20b.desktop:off")
    }

    function test_sizes_are_formatted() {
        compare(View.formatSize(0), "")
        compare(View.formatSize(512), "512 B")
        compare(View.formatSize(1536), "1.5 KiB")
        compare(View.formatSize(6.45 * 1024 * 1024), "6.5 MiB")
        compare(View.formatSize(2 * 1024 * 1024 * 1024), "2 GiB")
    }

    function test_search_matches_every_word_and_ignores_case() {
        var apps = [
            { id: "firefox.desktop", name: "Firefox", comment: "Web browser", package: "firefox", description: "" },
            { id: "spotify.desktop", name: "Spotify", comment: "Music player", package: "spotify", description: "" }
        ]
        compare(View.filterApps(apps, "").length, 2)
        compare(View.filterApps(apps, "web").map(function (one) { return one.id }), ["firefox.desktop"])
        compare(View.filterApps(apps, "MUSIC player").map(function (one) { return one.id }), ["spotify.desktop"])
        compare(View.filterApps(apps, "zzz"), [])
        var packages = [
            { name: "7zip", version: "26.06-1", description: "File archiver" },
            { name: "firefox", version: "135.0", description: "Web browser" }
        ]
        compare(View.filterPackages(packages, "web").map(function (one) { return one.name }), ["firefox"])
        compare(View.filterPackages(packages, "7zip").length, 1)
    }

    function test_parse_state_rejects_garbage() {
        compare(View.parseState(""), null)
        compare(View.parseState("[]"), null)
        compare(View.parseState("{bad"), null)
        compare(View.parseState("{\"updated\":1}").updated, 1)
    }

    function test_startup_list_round_trips_and_clamps() {
        var parsed = View.parseStartup(JSON.stringify([
            { id: "a.desktop", workspace: 99, delay: 99, mode: "background", monitor: "DP-1" },
            { id: "b.desktop", workspace: -1, delay: -2, mode: "nope" },
            { nope: true }
        ]))
        compare(parsed.length, 2)
        compare(parsed[0].workspace, 10)
        compare(parsed[0].delay, 60)
        compare(parsed[0].mode, "background")
        compare(parsed[1].workspace, 0)
        compare(parsed[1].delay, 0)
        compare(parsed[1].mode, "window")
        var text = View.stringifyStartup(parsed)
        compare(JSON.parse(text).length, 2)
        compare(View.parseStartup("not json"), [])
        compare(View.parseStartup("{}"), [])
    }

    function test_startup_edits() {
        var list = View.addStartup([], "a.desktop")
        compare(list.length, 1)
        compare(list[0].workspace, 0)
        compare(View.addStartup(list, "a.desktop").length, 1, "an app is added once")
        list = View.addStartup(list, "b.desktop")
        list = View.addStartup(list, "c.desktop")
        compare(list.map(function (one) { return one.id }), ["a.desktop", "b.desktop", "c.desktop"])
        compare(View.move(list, 0, 1).map(function (one) { return one.id }), ["b.desktop", "a.desktop", "c.desktop"])
        compare(View.move(list, 0, -1).map(function (one) { return one.id }), ["a.desktop", "b.desktop", "c.desktop"])
        compare(View.move(list, 2, 1).map(function (one) { return one.id }), ["a.desktop", "b.desktop", "c.desktop"])
        var changed = View.updateStartup(list, "b.desktop", { workspace: 3, mode: "background", delay: 5 })
        compare(changed[1].workspace, 3)
        compare(changed[1].mode, "background")
        compare(changed[1].delay, 5)
        compare(View.removeStartup(list, "b.desktop").map(function (one) { return one.id }), ["a.desktop", "c.desktop"])
    }

    function test_search_apps_ranks_prefix_matches_and_caps() {
        var apps = [
            { id: "org.telegram.desktop.desktop", name: "Telegram", comment: "Chat app" },
            { id: "telegram-foo.desktop", name: "Telegram Beta", comment: "Other" },
            { id: "firefox.desktop", name: "Firefox", comment: "Web browser" },
            { id: "notes.desktop", name: "Notes", comment: "Has telegram in the description" }
        ]
        compare(View.searchApps(apps, "").length, 4)
        var tele = View.searchApps(apps, "tele")
        compare(tele.length, 3)
        compare(tele[0].name, "Telegram", "prefix matches first")
        compare(tele[1].name, "Telegram Beta")
        compare(tele[2].name, "Notes", "subtitle matches after prefix")
        compare(View.searchApps(apps, "FIRE").map(function (one) { return one.id }), ["firefox.desktop"])
        compare(View.searchApps(apps, "zzz"), [])
        compare(View.searchApps(apps, "", 2).length, 2)
    }

    function test_system_entry_matches_by_desktop_id_only() {
        var entries = [{ id: "spotify.desktop", enabled: true }, { id: "daemon.desktop", enabled: true }]
        compare(View.systemMatch(entries, "spotify.desktop").id, "spotify.desktop")
        compare(View.systemMatch(entries, "spotify"), null)
        compare(View.systemMatch(entries, "daemon.desktop").enabled, true)
    }

    function test_command_text_quotes_words_that_need_it() {
        compare(View.commandText(["/usr/bin/7z"]), "/usr/bin/7z")
        compare(View.commandText(["app", "one two"]), "app 'one two'")
        compare(View.commandText(["sh", "-c", "echo 'hi'"]), "sh -c 'echo '\\''hi'\\'''")
    }
}
