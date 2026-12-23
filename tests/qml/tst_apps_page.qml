import QtQuick
import QtTest
import "../../kit"
import "../../shell/pages"
import "../../shell/appsview.js" as View

// The Applications page: state adoption, search, the request channel, the
// inline confirmations, startup list edits, hidden restore, defaults and the
// Flatpak switches.
TestCase {
    id: testCase

    name: "AppsPage"
    when: windowShown
    visible: true
    width: 1000
    height: 720

    readonly property var state: ({
        updated: 1000,
        apps: [
            { id: "7zip.desktop", name: "7-Zip", comment: "Archiver", icon: "7zip", iconPath: "",
              exec: ["/usr/bin/7z"], terminal: false, desktopPath: "/usr/share/applications/7zip.desktop",
              source: "pacman", package: "7zip", version: "26.06-1", size: 1048576, description: "Archiver",
              removable: true, reason: "", background: false, hidden: false, installation: "" },
            { id: "com.x.Flat.desktop", name: "Flat", comment: "", icon: "", iconPath: "/tmp/flat.png",
              exec: ["flatpak", "run", "com.x.Flat"], terminal: false,
              desktopPath: "/var/lib/flatpak/exports/share/applications/com.x.Flat.desktop",
              source: "flatpak", package: "com.x.Flat", version: "1.0", size: 0, description: "",
              removable: true, reason: "", background: false, hidden: false, installation: "system" },
            { id: "org.telegram.desktop.desktop", name: "Telegram", comment: "Chat", icon: "", iconPath: "",
              exec: ["Telegram"], terminal: false, desktopPath: "/usr/share/applications/org.telegram.desktop.desktop",
              source: "pacman", package: "telegram-desktop", version: "5.0", size: 0, description: "Chat",
              removable: true, reason: "", background: true, hidden: false, installation: "" },
            { id: "protected.desktop", name: "Protected", comment: "", icon: "", iconPath: "",
              exec: ["systemd"], terminal: false, desktopPath: "/usr/share/applications/protected.desktop",
              source: "pacman", package: "systemd", version: "1", size: 0, description: "",
              removable: false, reason: "protected", background: false, hidden: false, installation: "" }
        ],
        packages: [
            { name: "7zip", version: "26.06-1", description: "Archiver", size: 1048576, source: "native",
              explicit: true, requiredBy: [], removable: true, reason: "" },
            { name: "base", version: "3-1", description: "Base", size: 0, source: "native",
              explicit: true, requiredBy: [], removable: false, reason: "protected" }
        ],
        hidden: ["7zip.desktop"],
        startup: [
            { id: "org.telegram.desktop.desktop", name: "Telegram", icon: "", iconPath: "",
              workspace: 2, monitor: "", mode: "background", delay: 1, background: true, missing: false }
        ],
        systemAutostart: [
            { id: "com.x.Flat.desktop", name: "Flat", exec: ["flatpak", "run", "com.x.Flat"],
              source: "user", enabled: true, overridden: false },
            { id: "daemon.desktop", name: "Daemon", exec: ["daemon"], source: "system",
              enabled: true, overridden: false }
        ],
        defaults: [
            { key: "browser", current: "com.x.Flat.desktop", options: [{ id: "com.x.Flat.desktop", name: "Flat" }] },
            { key: "mail", current: "", options: [] },
            { key: "images", current: "com.x.Flat.desktop", options: [{ id: "com.x.Flat.desktop", name: "Flat" }] }
        ],
        fileDefaults: [
            { mime: "application/json", current: "code.desktop", globs: ["*.json"],
              options: [{ id: "code.desktop", name: "Visual Studio Code" },
                        { id: "firefox.desktop", name: "Firefox" }] }
        ],
        flatpaks: [
            { id: "com.x.Flat", name: "Flat", version: "1.0", installation: "system",
              permissions: { network: true, home: false, host: false, wayland: true, x11: true, audio: false, usb: false } }
        ],
        orphans: ["orphan-a", "orphan-b"],
        monitors: ["DP-1", "HDMI-A-1"],
        result: null
    })

    VitrailPalette {
        id: theme
    }

    QtObject {
        id: mockPrefs

        property string appsRequest: ""
        property int appsSeq: 0
        property string startupApps: "[]"
        property string launcherClear: ""
    }

    Component {
        id: pageComponent

        AppsPage {
            palette: theme
            prefs: mockPrefs
            strings: ({})
            configDir: ""
        }
    }

    function initTestCase() {
        VitrailTokens.configure(theme, true, "glass", ({}))
    }

    function init() {
        mockPrefs.appsRequest = ""
        mockPrefs.appsSeq = 0
        mockPrefs.startupApps = "[]"
        mockPrefs.launcherClear = ""
    }

    function make(options) {
        var page = createTemporaryObject(pageComponent, testCase, Object.assign({ width: 900, height: 640, visible: true }, options || {}))
        verify(page)
        verify(page.adopt(JSON.stringify(testCase.state)))
        return page
    }

    function test_the_state_is_adopted_and_filtered() {
        var page = make()
        compare(page.apps.length, 4)
        compare(page.packages.length, 2)
        compare(page.filteredApps.length, 4)
        page.search = "telegram"
        compare(page.filteredApps.length, 1)
        compare(page.filteredApps[0].id, "org.telegram.desktop.desktop")
        page.search = "7zip"
        compare(page.filteredPackages.length, 1)
        compare(page.hiddenApps.length, 1)
        page.search = ""
        compare(page.filteredApps.length, 4)
    }

    function test_an_older_or_same_state_is_ignored() {
        var page = make()
        verify(!page.adopt(JSON.stringify(testCase.state)), "same updated is ignored")
        var newer = Object.assign({}, testCase.state, { updated: 2000 })
        verify(page.adopt(JSON.stringify(newer)))
        verify(!page.adopt("not json"))
    }

    function test_a_result_sets_the_message() {
        var page = make()
        var failed = Object.assign({}, testCase.state, {
            updated: 3000, result: { verb: "remove-app", code: 1, detail: "boom" }
        })
        verify(page.adopt(JSON.stringify(failed)))
        compare(page.messageError, true)
        verify(page.message.indexOf("boom") >= 0)
        var done = Object.assign({}, testCase.state, {
            updated: 4000, result: { verb: "refresh", code: 0, detail: "" }
        })
        verify(page.adopt(JSON.stringify(done)))
        compare(page.messageError, false)
        compare(page.message, "apps.result.done")
    }

    function test_refresh_writes_the_request_and_counter() {
        var page = make()
        page.refresh()
        compare(mockPrefs.appsRequest, "refresh")
        compare(mockPrefs.appsSeq, 1)
        compare(page.busy, "refresh")
        compare(page.idle, false)
        page.settle()
        compare(page.busy, "")
        compare(page.idle, true)
    }

    function test_a_second_request_while_busy_is_ignored() {
        var page = make()
        page.refresh()
        page.runApp("7zip.desktop")
        compare(mockPrefs.appsRequest, "refresh")
        compare(mockPrefs.appsSeq, 1)
    }

    function test_run_copy_open_encode_their_requests() {
        var page = make()
        page.runApp("7zip.desktop")
        compare(mockPrefs.appsRequest, "run:7zip.desktop")
        page.settle()
        page.copyCommand("7zip.desktop")
        compare(mockPrefs.appsRequest, "copy:7zip.desktop")
        page.settle()
        page.openApp("7zip.desktop")
        compare(mockPrefs.appsRequest, "open-app:7zip.desktop")
        page.settle()
        page.openPackage("7 zip")
        compare(mockPrefs.appsRequest, "open-package:7%20zip")
    }

    function test_remove_needs_confirmation_first() {
        var page = make()
        page.askRemove("app", "7zip.desktop")
        compare(page.confirm, "app:7zip.desktop")
        compare(mockPrefs.appsSeq, 0)
        page.confirmRemove()
        compare(page.confirm, "")
        compare(mockPrefs.appsRequest, "remove-app:7zip.desktop")
        page.settle()
        page.askRemove("package", "7zip")
        compare(page.confirm, "package:7zip")
        page.cancelConfirm()
        compare(page.confirm, "")
        compare(mockPrefs.appsRequest, "remove-app:7zip.desktop")
        page.askRemove("package", "7zip")
        page.confirmRemove()
        compare(mockPrefs.appsRequest, "remove-package:7zip")
    }

    function test_cleanup_and_reset_need_confirmation() {
        var page = make()
        page.confirm = "orphans"
        page.confirmRemove()
        compare(mockPrefs.appsRequest, "clean-orphans")
        page.settle()
        page.confirm = "flatpak-clean"
        page.confirmRemove()
        compare(mockPrefs.appsRequest, "clean-flatpak")
        page.settle()
        page.askResetFlatpak("com.x.Flat")
        compare(page.confirm, "reset:com.x.Flat")
        page.confirmRemove()
        compare(mockPrefs.appsRequest, "flatpak-reset:com.x.Flat")
    }

    function test_startup_rows_resolve_saved_specs() {
        mockPrefs.startupApps = JSON.stringify([
            { id: "org.telegram.desktop.desktop", workspace: 2, monitor: "DP-1", mode: "background", delay: 4 }
        ])
        var page = make()
        compare(page.startupRows.length, 1)
        var row = page.startupRows[0]
        compare(row.name, "Telegram")
        compare(row.background, true)
        compare(row.mode, "background")
        compare(row.workspace, 2)
        compare(row.delay, 4)
        compare(row.monitor, "DP-1")
        compare(page.modeOptions(row).length, 2)
        compare(page.modeOptions(page.startupRows.find(function () { return false }) || ({ background: false })).length, 1)
    }

    function test_startup_add_move_update_remove_write_the_preference() {
        var page = make()
        page.addStartup("org.telegram.desktop.desktop")
        var saved = JSON.parse(mockPrefs.startupApps)
        compare(saved.length, 1)
        compare(saved[0].id, "org.telegram.desktop.desktop")
        page.addStartup("7zip.desktop")
        saved = JSON.parse(mockPrefs.startupApps)
        compare(saved.map(function (one) { return one.id }), ["org.telegram.desktop.desktop", "7zip.desktop"])
        page.moveStartup("7zip.desktop", -1)
        saved = JSON.parse(mockPrefs.startupApps)
        compare(saved.map(function (one) { return one.id }), ["7zip.desktop", "org.telegram.desktop.desktop"])
        page.updateStartup("7zip.desktop", { workspace: 3, mode: "background", delay: 5 })
        saved = JSON.parse(mockPrefs.startupApps)
        compare(saved[0].workspace, 3)
        compare(saved[0].mode, "background")
        compare(saved[0].delay, 5)
        page.removeStartup("7zip.desktop")
        saved = JSON.parse(mockPrefs.startupApps)
        compare(saved.length, 1)
        compare(saved[0].id, "org.telegram.desktop.desktop")
    }

    function test_the_startup_picker_filters_and_adds_an_app() {
        var page = make()
        page.tab = "startup"
        page.pickerOpen = true
        page.pickerQuery = "tele"
        compare(page.pickerApps.length, 1)
        compare(page.pickerApps[0].id, "org.telegram.desktop.desktop")
        page.pickerQuery = "chat"
        compare(page.pickerApps.length, 1, "the description is searchable too")
        page.pickerQuery = "zzz"
        compare(page.pickerApps.length, 0)
        page.pickerQuery = "tele"
        page.pickStartupApp(page.pickerApps[0])
        compare(page.pickerOpen, false)
        compare(page.pickerQuery, "")
        var saved = JSON.parse(mockPrefs.startupApps)
        compare(saved.length, 1)
        compare(saved[0].id, "org.telegram.desktop.desktop")
        page.pickerOpen = true
        page.pickerQuery = "tele"
        compare(page.pickerApps.length, 0, "an app already in the list leaves the picker")
        page.tab = "installed"
        compare(page.pickerOpen, false)
    }

    function test_the_picker_opens_as_a_modal_and_closes_when_picking() {
        var page = make()
        page.tab = "startup"
        compare(page.pickerModalOpen, false)
        page.pickerOpen = true
        tryCompare(page, "pickerModalOpen", true)
        compare(page.pickerOpen, true)
        var popup = findChild(page, "startupAppPicker")
        verify(popup)
        compare(popup.modal, true)
        var search = findChild(page, "startupAppSearch")
        verify(search)
        tryVerify(function () { return search.width > 0 })
        page.pickerQuery = "tele"
        compare(page.pickerApps.length, 1)
        page.pickStartupApp(page.pickerApps[0])
        tryCompare(page, "pickerModalOpen", false)
        compare(page.pickerOpen, false)
        compare(JSON.parse(mockPrefs.startupApps).length, 1)
    }

    function test_default_select_sends_the_request() {
        var page = make()
        page.tab = "defaults"
        var select = findChild(page, "defaultSelect:browser")
        verify(select)
        verify(select.modelData)
        compare(select.modelData.key, "browser")
        compare(select.current, "com.x.Flat.desktop")
        select.pick(0)
        compare(mockPrefs.appsSeq, 0, "None sends nothing")
        select.pick(1)
        compare(mockPrefs.appsRequest, "defaults:browser:com.x.Flat.desktop")
        compare(mockPrefs.appsSeq, 1)
    }

    function test_installed_rows_share_fixed_action_cells_with_tooltips() {
        var page = make()
        var app = page.apps.find(function (one) { return one.id === "7zip.desktop" })
        var actions = page.appActions(app)
        compare(actions.length, 4)
        compare(actions.map(function (one) { return one.key }), ["run", "copy", "open", "remove"])
        actions.forEach(function (one) { verify(one.tooltip !== "") })
        var protectedApp = page.apps.find(function (one) { return one.id === "protected.desktop" })
        var locked = page.appActions(protectedApp)
        compare(locked[3].key, "protected")
        compare(locked[3].info, true)
        verify(locked[3].tooltip !== "")
        verify(locked[3].detail !== "")
        var pkg = page.packages.find(function (one) { return one.name === "7zip" })
        compare(page.packageActions(pkg).map(function (one) { return one.key }), ["open", "remove"])
        var base = page.packages.find(function (one) { return one.name === "base" })
        var baseActions = page.packageActions(base)
        compare(baseActions[1].key, "protected")
        compare(baseActions[1].info, true)
        verify(baseActions[1].tooltip !== "")
    }

    function test_installed_action_cells_are_the_same_size_and_the_tooltip_follows_hover() {
        var page = make()
        var runCell = findChild(page, "appAction:run:7zip.desktop")
        verify(runCell)
        compare(runCell.width, 32)
        compare(runCell.height, 32)
        var removeCell = findChild(page, "appAction:remove:7zip.desktop")
        verify(removeCell)
        var lockCell = findChild(page, "appAction:protected:protected.desktop")
        verify(lockCell)
        compare(lockCell.x, removeCell.x, "the last column lines up across rows")
        compare(lockCell.width, removeCell.width)
        compare(lockCell.height, removeCell.height)
        var otherRun = findChild(page, "appAction:run:protected.desktop")
        verify(otherRun)
        compare(otherRun.x, runCell.x, "the first column lines up across rows")
        var pkgCell = findChild(page, "pkgAction:open:7zip")
        verify(pkgCell)
        compare(pkgCell.width, 32)
        compare(pkgCell.height, 32)
        page.showTooltip(runCell, "Run", "detail")
        compare(page.tipText, "Run")
        compare(page.tipDetail, "detail")
        page.hideTooltip(runCell)
        compare(page.tipText, "")
        page.showTooltip(runCell, "One", "")
        page.hideTooltip(removeCell)
        compare(page.tipText, "One", "another row's exit does not hide it")
        page.hideTooltip(runCell)
        var point = runCell.mapToItem(page, 16, 16)
        mouseMove(page, point.x, point.y)
        tryVerify(function () { return page.tipText.indexOf("apps.actions.") === 0 })
        verify(page.tipOwner !== null)
        page.hideTooltip(page.tipOwner)
        compare(page.tipText, "")
    }

    function test_file_type_defaults_show_globs_and_send_the_chosen_app() {
        var page = make()
        page.tab = "defaults"
        compare(page.fileDefaults.length, 1)
        var row = page.fileDefaults[0]
        compare(page.mimeLabel(row), "*.json")
        compare(page.mimeLabel({ mime: "text/plain", globs: [] }), "text/plain")
        compare(page.mimeLabel({ mime: "image/png", globs: ["*.png", "*.apng", "*.x"] }), "*.png, *.apng")
        var options = page.defaultOptions(row)
        compare(options.length, 3)
        compare(options[0].key, "")
        compare(options[1].key, "code.desktop")
        var select = findChild(page, "fileDefaultSelect:application/json")
        verify(select)
        compare(select.current, "code.desktop")
        select.pick(0)
        compare(mockPrefs.appsSeq, 0, "None sends nothing")
        select.pick(2)
        compare(mockPrefs.appsRequest, "file-default:application%2Fjson:firefox.desktop")
        compare(mockPrefs.appsSeq, 1)
    }

    function test_default_options_carry_the_app_icon() {
        var page = make()
        var options = page.defaultOptions(page.defaults[0])
        compare(options.length, 2)
        compare(options[0].key, "")
        compare(options[1].key, "com.x.Flat.desktop")
        compare(options[1].iconPath, "/tmp/flat.png")
    }

    function test_adding_an_app_that_is_a_system_entry_turns_it_off() {
        var page = make()
        page.addStartup("com.x.Flat.desktop")
        compare(JSON.parse(mockPrefs.startupApps).length, 1)
        compare(mockPrefs.appsRequest, "autostart-toggle:com.x.Flat.desktop:off")
        compare(mockPrefs.appsSeq, 1)
        page.settle()
        page.adoptSystem({ id: "daemon.desktop", name: "Daemon", enabled: true })
        compare(JSON.parse(mockPrefs.startupApps).length, 1, "no launcher app, not adopted")
    }

    function test_system_toggle_and_test_startup_requests() {
        var page = make()
        page.toggleSystem("daemon.desktop", false)
        compare(mockPrefs.appsRequest, "autostart-toggle:daemon.desktop:off")
        page.settle()
        page.testStartup("org.telegram.desktop.desktop")
        compare(mockPrefs.appsRequest, "test-startup:org.telegram.desktop.desktop")
    }

    function test_show_hidden_writes_the_unhide_request_with_a_new_nonce() {
        var page = make()
        page.showHidden("7zip.desktop")
        verify(mockPrefs.launcherClear.indexOf(":unhide:7zip.desktop") > 0)
        var nonce = Number(String(mockPrefs.launcherClear).split(":")[0])
        verify(nonce > 1000000000000, "microsecond-scale nonce: " + nonce)
        compare(page.hiddenApps.length, 0)
        var first = mockPrefs.launcherClear
        page.showHidden("another app.desktop")
        verify(mockPrefs.launcherClear.indexOf(":unhide:another%20app.desktop") > 0)
        verify(Number(String(mockPrefs.launcherClear).split(":")[0]) > nonce)
        verify(first !== mockPrefs.launcherClear)
    }

    function test_defaults_and_flatpak_requests() {
        var page = make()
        page.setDefault("browser", "com.x.Flat.desktop")
        compare(mockPrefs.appsRequest, "defaults:browser:com.x.Flat.desktop")
        page.settle()
        page.setDefault("mail", "")
        compare(mockPrefs.appsRequest, "defaults:browser:com.x.Flat.desktop", "None sends nothing")
        page.togglePermission("com.x.Flat", "network", false)
        compare(mockPrefs.appsRequest, "flatpak-permission:com.x.Flat:network:off")
        page.settle()
        page.togglePermission("com.x.Flat", "usb", true)
        compare(mockPrefs.appsRequest, "flatpak-permission:com.x.Flat:usb:on")
    }

    function test_labels_and_helpers() {
        var page = make()
        compare(page.defaultOptions(page.defaults[0]).length, 2)
        compare(page.defaultOptions(page.defaults[1]).length, 1)
        compare(page.defaultLabel("browser"), "apps.defaults.browser")
        compare(page.defaultLabel("images"), "apps.defaults.images")
        verify(page.appMeta(page.apps[0]).indexOf("7zip") >= 0)
        verify(page.packageMeta({ name: "dep", version: "1", size: 0, source: "native", explicit: false }).indexOf("apps.dependency") > 0)
        compare(page.reasonLabel("protected"), "apps.reason.protected")
        compare(page.sourceLabel({ source: "flatpak" }), "apps.source.flatpak")
    }

    function test_the_page_renders_each_tab() {
        var page = make()
        verify(findChild(page, "appsSearch") !== null)
        for (var i = 0; i < 4; i++) {
            page.tab = ["installed", "startup", "defaults", "flatpak"][i]
            wait(10)
            verify(page.visible)
        }
    }
}
