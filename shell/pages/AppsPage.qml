import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../kit"
import "../../kit/base"
import "../appsview.js" as View
import "../vpnqueue.js" as Queue

// Applications category: installed apps and packages, login startup, default
// apps, Flatpak permissions and cleanup.
//
// The window cannot run commands. It reads apps-state.json (written by
// bin/vitrail-settings and every `vitrail.software apply`) and asks through
// apps.ini (appsRequest + appsSeq); apply-settings.sh runs the request and
// rewrites the state file, which this page polls while it waits.
Item {
    id: page

    property var palette
    property var prefs
    property var strings
    property string configDir: ""
    property string tab: "installed"

    // The newest state document adopted from apps-state.json.
    property var live: ({})
    property string search: ""
    // The request pending or in flight ("" when none); the queue holds one.
    property string busy: ""
    property bool queued: false
    property real sent: 0
    // The result line of the last action.
    property string message: ""
    property bool messageError: false
    // Which inline confirmation is open: "app:<id>", "package:<name>",
    // "orphans", "flatpak-clean" or "reset:<app-id>".
    property string confirm: ""
    // The startup app picker: whether its modal is open and what it searches.
    property bool pickerOpen: false
    property string pickerQuery: ""
    property int nonceCounter: 0
    readonly property bool pickerModalOpen: appPickerPopup.opened

    readonly property bool idle: page.busy === ""
    readonly property var apps: page.live.apps || []
    readonly property var packages: page.live.packages || []
    readonly property var hiddenIds: page.live.hidden || []
    readonly property var startup: page.live.startup || []
    readonly property var systemAutostart: page.live.systemAutostart || []
    readonly property var defaults: page.live.defaults || []
    readonly property var fileDefaults: page.live.fileDefaults || []
    readonly property var flatpaks: page.live.flatpaks || []
    readonly property var monitors: page.live.monitors || []
    readonly property var orphans: page.live.orphans || []
    readonly property var permissionKeys: ["network", "home", "host", "wayland", "x11", "audio", "usb"]

    readonly property var filteredApps: View.filterApps(page.apps, page.search)
    readonly property var filteredPackages: View.filterPackages(page.packages, page.search)
    readonly property var startupSaved: View.parseStartup(page.prefs ? page.prefs.startupApps : "[]")

    // The saved startup order with the live app data resolved, so edits show
    // at once and the resolved names follow the state file.
    readonly property var startupRows: {
        var resolved = {}
        ;(page.startup || []).forEach(function (one) { resolved[one.id] = one })
        var appsById = {}
        ;(page.apps || []).forEach(function (one) { appsById[one.id] = one })
        return page.startupSaved.map(function (spec) {
            var base = resolved[spec.id] || ({})
            var app = appsById[spec.id] || ({})
            var background = base.background === true || app.background === true
            return {
                id: spec.id,
                name: base.name || app.name || spec.id,
                icon: base.icon || app.icon || "",
                iconPath: base.iconPath || app.iconPath || "",
                workspace: Number(spec.workspace) || 0,
                monitor: String(spec.monitor || ""),
                mode: spec.mode === "background" && background ? "background" : "window",
                delay: Number(spec.delay) || 0,
                background: background,
                missing: base.missing === true
            }
        })
    }

    readonly property var availableApps: {
        var used = {}
        page.startupSaved.forEach(function (one) { used[one.id] = true })
        return (page.apps || []).filter(function (one) { return !used[one.id] })
    }

    readonly property var pickerApps: View.searchApps(page.availableApps, page.pickerQuery, 24)

    readonly property var hiddenApps: {
        var byId = {}
        ;(page.apps || []).forEach(function (one) { byId[one.id] = one })
        return (page.hiddenIds || []).map(function (id) {
            var app = byId[id] || ({})
            return { id: id, name: app.name || id, icon: app.icon || "", iconPath: app.iconPath || "" }
        })
    }

    readonly property var workspaceOptions: {
        var out = [{ key: "0", label: page.t("apps.startup.workspace.none") }]
        var number = 1
        while (number <= 10) {
            out.push({ key: String(number), label: String(number) })
            number += 1
        }
        return out
    }

    readonly property var monitorOptions: {
        var out = [{ key: "", label: page.t("apps.startup.monitor.auto") }]
        ;(page.monitors || []).forEach(function (name) { out.push({ key: name, label: name }) })
        return out
    }

    onTabChanged: {
        scroller.contentY = 0
        page.pickerOpen = false
        page.pickerQuery = ""
    }
    onPickerOpenChanged: {
        if (page.pickerOpen)
            appPickerPopup.open()
        else
            appPickerPopup.close()
    }

    function t(key) {
        var value = page.strings ? page.strings[key] : undefined
        return value === undefined ? key : value
    }

    // Tooltip of the installed rows' option buttons.
    property var tipOwner: null
    property string tipText: ""
    property string tipDetail: ""
    readonly property point tipPoint: page.tipOwner
                                         ? page.tipOwner.mapToItem(page, page.tipOwner.width / 2, 0)
                                         : Qt.point(0, 0)
    readonly property bool tipAbove: page.tipOwner
                                     ? page.tipPoint.y - tipHost.height - VitrailTokens.gap("sm") >= 0
                                     : true

    // --- the state file ------------------------------------------------------

    function adopt(text) {
        var data = View.parseState(text)
        if (!data)
            return false
        if ((data.updated || 0) <= (page.live.updated || 0))
            return false
        page.live = data
        if (data.result)
            page.report(data.result)
        return true
    }

    function report(result) {
        if (!result || typeof result !== "object")
            return
        page.messageError = result.code !== 0
        var detail = result.detail ? ": " + result.detail : ""
        if (result.code === 0)
            page.message = page.t("apps.result.done")
        else if (result.code === 2)
            page.message = page.t("apps.result.refused") + detail
        else
            page.message = page.t("apps.result.failed") + detail
    }

    function readState() {
        if (page.configDir === "")
            return
        var request = new XMLHttpRequest()
        request.onreadystatechange = function () {
            if (request.readyState !== XMLHttpRequest.DONE)
                return
            var data = View.parseState(request.responseText)
            if (!data)
                return
            if ((data.updated || 0) >= (page.sent || 0) && page.busy !== "")
                page.settle()
            page.adopt(request.responseText)
        }
        request.open("GET", "file://" + page.configDir + "/apps-state.json?_=" + Date.now())
        request.send()
    }

    // --- the request channel -------------------------------------------------

    function queueState() {
        return { probing: false, busy: page.busy, queued: page.queued }
    }

    function adoptQueue(state) {
        page.busy = state.busy
        page.queued = state.queued
    }

    function ask(request) {
        if (page.busy !== "")
            return
        page.message = ""
        page.sent = Date.now()
        page.busy = request
        page.prefs.appsRequest = request
        page.prefs.appsSeq = Number(page.prefs.appsSeq || 0) + 1
        poller.restart()
        patience.start()
    }

    function settle() {
        var step = Queue.answered(page.queueState())
        page.adoptQueue(step.state)
        if (step.send !== "")
            page.ask(step.send)
    }

    function refresh() {
        page.ask("refresh")
    }

    // --- actions -------------------------------------------------------------

    function runApp(id) {
        page.ask(View.request("run", [id]))
    }

    function copyCommand(id) {
        page.ask(View.request("copy", [id]))
    }

    function openApp(id) {
        page.ask(View.request("open-app", [id]))
    }

    function openPackage(name) {
        page.ask(View.request("open-package", [name]))
    }

    function askRemove(kind, id) {
        page.confirm = kind + ":" + id
    }

    function cancelConfirm() {
        page.confirm = ""
    }

    function removeApp(id) {
        page.confirm = ""
        page.ask(View.request("remove-app", [id]))
    }

    function removePackage(name) {
        page.confirm = ""
        page.ask(View.request("remove-package", [name]))
    }

    function confirmRemove() {
        var text = page.confirm
        page.confirm = ""
        if (text.indexOf("app:") === 0)
            page.removeApp(text.slice(4))
        else if (text.indexOf("package:") === 0)
            page.removePackage(text.slice(8))
        else if (text === "orphans")
            page.ask("clean-orphans")
        else if (text === "flatpak-clean")
            page.ask("clean-flatpak")
        else if (text.indexOf("reset:") === 0)
            page.ask(View.request("flatpak-reset", [text.slice(6)]))
    }

    function testStartup(id) {
        page.ask(View.request("test-startup", [id]))
    }

    function toggleSystem(id, on) {
        page.ask(View.request("autostart-toggle", [id, on ? "on" : "off"]))
    }

    function saveStartup(list) {
        page.prefs.startupApps = View.stringifyStartup(list)
    }

    function addStartup(appId) {
        if (!appId || page.startupSaved.some(function (one) { return one.id === appId }))
            return
        page.saveStartup(View.addStartup(page.startupSaved, appId))
        var match = View.systemMatch(page.systemAutostart, appId)
        if (match && match.enabled)
            page.toggleSystem(match.id, false)
    }

    function pickStartupApp(app) {
        if (!app)
            return
        page.pickerOpen = false
        page.pickerQuery = ""
        page.addStartup(app.id)
    }

    function adoptSystem(entry) {
        if (!entry || !View.systemMatch(page.apps, entry.id))
            return
        page.addStartup(entry.id)
    }

    function removeStartup(id) {
        page.saveStartup(View.removeStartup(page.startupSaved, id))
    }

    function moveStartup(id, delta) {
        var index = page.startupSaved.findIndex(function (one) { return one.id === id })
        if (index < 0)
            return
        page.saveStartup(View.move(page.startupSaved, index, delta))
    }

    function updateStartup(id, patch) {
        page.saveStartup(View.updateStartup(page.startupSaved, id, patch))
    }

    function showHidden(id) {
        page.nonceCounter += 1
        var nonce = Date.now() * 1000 + page.nonceCounter
        page.prefs.launcherClear = String(nonce) + ":unhide:" + encodeURIComponent(id)
        page.live = Object.assign({}, page.live, {
            hidden: (page.hiddenIds || []).filter(function (one) { return one !== id })
        })
    }

    function setDefault(key, id) {
        if (!key || !id)
            return
        page.ask(View.request("defaults", [key, id]))
    }

    function togglePermission(appId, key, on) {
        page.ask(View.request("flatpak-permission", [appId, key, on ? "on" : "off"]))
    }

    function mimeLabel(row) {
        var globs = (row && row.globs) || []
        if (globs.length > 0)
            return globs.slice(0, 2).join(", ")
        return row ? String(row.mime || "") : ""
    }

    function setFileDefault(mime, id) {
        if (!mime || !id)
            return
        page.ask(View.request("file-default", [mime, id]))
    }

    function askResetFlatpak(appId) {
        page.confirm = "reset:" + appId
    }

    function showTooltip(owner, text, detail) {
        if (!owner || !text)
            return
        page.tipOwner = owner
        page.tipText = text
        page.tipDetail = detail || ""
    }

    function hideTooltip(owner) {
        if (page.tipOwner !== owner)
            return
        page.tipOwner = null
        page.tipText = ""
        page.tipDetail = ""
    }

    // The option buttons of an installed app row, in the same fixed cells for
    // every row (a protected app ends with the locked cell).
    function appActions(app) {
        var actions = [
            { key: "run", icon: "play_arrow", variant: "plain", tone: "secondary",
              tooltip: page.t("apps.actions.run"), detail: "", info: false },
            { key: "copy", icon: "content_copy", variant: "plain", tone: "secondary",
              tooltip: page.t("apps.actions.copy"), detail: "", info: false },
            { key: "open", icon: "folder_open", variant: "plain", tone: "secondary",
              tooltip: page.t("apps.actions.open"), detail: "", info: false }
        ]
        if (app && app.removable === true)
            actions.push({ key: "remove", icon: "delete", variant: "tonal", tone: "error",
                           tooltip: page.t("apps.actions.remove"), detail: "", info: false })
        else
            actions.push({ key: "protected", icon: "lock", variant: "plain", tone: "secondary",
                           tooltip: page.t("apps.protected.help"),
                           detail: page.reasonLabel(app ? app.reason : ""), info: true })
        return actions
    }

    function packageActions(pkg) {
        var actions = [
            { key: "open", icon: "folder_open", variant: "plain", tone: "secondary",
              tooltip: page.t("apps.actions.open"), detail: "", info: false }
        ]
        if (pkg && pkg.removable === true)
            actions.push({ key: "remove", icon: "delete", variant: "tonal", tone: "error",
                           tooltip: page.t("apps.actions.remove"), detail: "", info: false })
        else
            actions.push({ key: "protected", icon: "lock", variant: "plain", tone: "secondary",
                           tooltip: page.t("apps.protected.help"),
                           detail: page.reasonLabel(pkg ? pkg.reason : ""), info: true })
        return actions
    }

    function runAppAction(key, id) {
        if (key === "run")
            page.runApp(id)
        else if (key === "copy")
            page.copyCommand(id)
        else if (key === "open")
            page.openApp(id)
        else if (key === "remove")
            page.askRemove("app", id)
    }

    function runPackageAction(key, name) {
        if (key === "open")
            page.openPackage(name)
        else if (key === "remove")
            page.askRemove("package", name)
    }

    // --- helpers for the delegates -------------------------------------------

    function defaultLabel(key) {
        return page.t("apps.defaults." + key)
    }

    function defaultOptions(row) {
        var byId = {}
        ;(page.apps || []).forEach(function (one) { byId[one.id] = one })
        var out = [{ key: "", label: page.t("apps.defaults.none"), icon: "", iconPath: "" }]
        ;((row && row.options) || []).forEach(function (option) {
            var app = byId[option.id] || ({})
            out.push({
                key: option.id,
                label: option.name,
                icon: app.icon || "",
                iconPath: app.iconPath || ""
            })
        })
        return out
    }

    function modeOptions(row) {
        var out = [{ key: "window", label: page.t("apps.startup.mode.window") }]
        if (row && row.background)
            out.push({ key: "background", label: page.t("apps.startup.mode.background") })
        return out
    }

    function sourceLabel(app) {
        if (app.source === "flatpak")
            return page.t("apps.source.flatpak")
        if (app.source === "pacman")
            return app.source === "aur" ? page.t("apps.source.aur") : page.t("apps.source.pacman")
        return page.t("apps.source.local")
    }

    function appMeta(app) {
        var parts = []
        if (app.version)
            parts.push(app.version)
        if (app.size > 0)
            parts.push(View.formatSize(app.size))
        if (app.package)
            parts.push(app.package)
        parts.push(page.sourceLabel(app))
        return parts.join(" · ")
    }

    function packageMeta(pkg) {
        var parts = [pkg.version || ""]
        if (pkg.size > 0)
            parts.push(View.formatSize(pkg.size))
        parts.push(pkg.source === "aur" ? page.t("apps.source.aur") : page.t("apps.source.pacman"))
        if (!pkg.explicit)
            parts.push(page.t("apps.dependency"))
        return parts.filter(function (one) { return one !== "" }).join(" · ")
    }

    function reasonLabel(reason) {
        var key = "apps.reason." + (reason || "unowned")
        return page.t(key)
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: VitrailTokens.gap("lg")

        VitrailTabs {
            Layout.fillWidth: true
            variant: "pills"
            tabs: [
                { key: "installed", icon: "apps", label: page.t("apps.tab.installed") },
                { key: "startup", icon: "speed", label: page.t("apps.tab.startup") },
                { key: "defaults", icon: "star", label: page.t("apps.tab.defaults") },
                { key: "flatpak", icon: "widgets", label: page.t("apps.tab.flatpak") }
            ]
            current: page.tab
            foreground: page.palette.foreground
            accent: page.palette.primary
            onSelected: page.tab = key
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: VitrailTokens.gap("sm")
            visible: page.tab === "installed"

            VitrailField {
                id: searchField

                objectName: "appsSearch"
                Layout.fillWidth: true
                placeholder: page.t("apps.search")
                leadingIcon: "search"
                onTextChanged: page.search = text
            }

            VitrailButton {
                objectName: "appsRefresh"
                variant: "plain"
                tone: "secondary"
                icon: "refresh"
                busy: page.busy === "refresh"
                enabled: page.idle
                onClicked: page.refresh()
            }
        }

        VitrailText {
            Layout.fillWidth: true
            visible: page.message !== ""
            text: page.message
            color: page.messageError ? page.palette.error : page.palette.muted
            variant: "content"
            wrapMode: Text.WordWrap
        }

        Flickable {
            id: scroller

            Layout.fillWidth: true
            Layout.fillHeight: true
            contentHeight: column.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            ColumnLayout {
                id: column

                width: parent.width
                spacing: VitrailTokens.gap("xl")

                // ================================================= Installed ==
                ColumnLayout {
                    Layout.fillWidth: true
                    visible: page.tab === "installed"
                    spacing: VitrailTokens.gap("lg")

                    Section {
                        Layout.fillWidth: true
                        icon: "apps"
                        title: page.t("apps.installed.apps")
                        foreground: page.palette.foreground
                        accent: page.palette.primary

                        VitrailText {
                            Layout.fillWidth: true
                            visible: page.filteredApps.length === 0
                            text: page.t("apps.installed.empty")
                            color: page.palette.muted
                            variant: "content"
                        }

                        Repeater {
                            model: page.filteredApps

                            delegate: ColumnLayout {
                                id: appRow

                                required property var modelData

                                Layout.fillWidth: true
                                spacing: VitrailTokens.gap("sm")

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: VitrailTokens.gap("sm")

                                    Item {
                                        Layout.preferredWidth: 32
                                        Layout.preferredHeight: 32
                                        Layout.alignment: Qt.AlignVCenter

                                        Image {
                                            id: appIcon

                                            anchors.fill: parent
                                            source: appRow.modelData.iconPath ? "file://" + appRow.modelData.iconPath : ""
                                            fillMode: Image.PreserveAspectFit
                                            asynchronous: true
                                            visible: status === Image.Ready
                                        }

                                        VitrailIcon {
                                            anchors.centerIn: parent
                                            visible: appIcon.status !== Image.Ready || !appRow.modelData.iconPath
                                            icon: "apps"
                                            color: page.palette.muted
                                            pixelSize: 20
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        Layout.alignment: Qt.AlignVCenter
                                        spacing: 2

                                        VitrailText {
                                            Layout.fillWidth: true
                                            text: appRow.modelData.name
                                            color: page.palette.foreground
                                            variant: "content"
                                            elide: Text.ElideRight
                                        }

                                        VitrailText {
                                            Layout.fillWidth: true
                                            text: appRow.modelData.comment || appRow.modelData.description || ""
                                            color: page.palette.muted
                                            variant: "label"
                                            elide: Text.ElideRight
                                            visible: text !== ""
                                        }

                                        VitrailText {
                                            Layout.fillWidth: true
                                            text: page.appMeta(appRow.modelData)
                                            color: page.palette.muted
                                            variant: "label"
                                            elide: Text.ElideRight
                                        }
                                    }

                                    RowLayout {
                                        Layout.alignment: Qt.AlignVCenter
                                        spacing: VitrailTokens.gap("xs")

                                        Repeater {
                                            model: page.appActions(appRow.modelData)

                                            delegate: Item {
                                                id: appAction

                                                required property var modelData

                                                objectName: "appAction:" + appAction.modelData.key + ":" + appRow.modelData.id
                                                Layout.preferredWidth: 32
                                                Layout.preferredHeight: 32
                                                Layout.alignment: Qt.AlignVCenter

                                                VitrailButton {
                                                    anchors.fill: parent
                                                    visible: appAction.modelData.info !== true
                                                    variant: appAction.modelData.variant
                                                    tone: appAction.modelData.tone
                                                    icon: appAction.modelData.icon
                                                    enabled: page.idle
                                                    onClicked: page.runAppAction(appAction.modelData.key, appRow.modelData.id)
                                                    onHoveredChanged: {
                                                        if (hovered)
                                                            page.showTooltip(appAction, appAction.modelData.tooltip,
                                                                             appAction.modelData.detail)
                                                        else
                                                            page.hideTooltip(appAction)
                                                    }
                                                }

                                                VitrailIcon {
                                                    anchors.centerIn: parent
                                                    visible: appAction.modelData.info === true
                                                    icon: appAction.modelData.icon
                                                    color: page.palette.muted
                                                    pixelSize: VitrailTokens.size("subtitle")
                                                }

                                                MouseArea {
                                                    anchors.fill: parent
                                                    visible: appAction.modelData.info === true
                                                    hoverEnabled: appAction.modelData.info === true
                                                    enabled: appAction.modelData.info === true
                                                    cursorShape: Qt.ArrowCursor
                                                    onContainsMouseChanged: {
                                                        if (containsMouse)
                                                            page.showTooltip(appAction, appAction.modelData.tooltip,
                                                                             appAction.modelData.detail)
                                                        else
                                                            page.hideTooltip(appAction)
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                ConfirmRow {
                                    visible: page.confirm === "app:" + appRow.modelData.id
                                    message: page.t("apps.remove.confirm").replace("%1", appRow.modelData.name)
                                    confirmText: page.t("apps.actions.remove")
                                    cancelText: page.t("dialog.cancel")
                                    onConfirmed: page.confirmRemove()
                                    onCancelled: page.cancelConfirm()
                                }

                                VitrailText {
                                    Layout.fillWidth: true
                                    visible: appRow.modelData.removable !== true
                                    text: page.reasonLabel(appRow.modelData.reason)
                                    color: page.palette.muted
                                    variant: "label"
                                }
                            }
                        }
                    }

                    Section {
                        Layout.fillWidth: true
                        icon: "widgets"
                        title: page.t("apps.installed.packages")
                        foreground: page.palette.foreground
                        accent: page.palette.primary

                        VitrailText {
                            Layout.fillWidth: true
                            visible: page.filteredPackages.length === 0
                            text: page.t("apps.installed.empty")
                            color: page.palette.muted
                            variant: "content"
                        }

                        ListView {
                            id: packagesList

                            Layout.fillWidth: true
                            Layout.preferredHeight: Math.min(420, contentHeight)
                            clip: true
                            interactive: contentHeight > height
                            boundsBehavior: Flickable.StopAtBounds
                            spacing: VitrailTokens.gap("sm")
                            model: page.filteredPackages

                            delegate: ColumnLayout {
                                id: pkgRow

                                required property var modelData

                                width: packagesList.width
                                spacing: VitrailTokens.gap("sm")

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: VitrailTokens.gap("sm")

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        Layout.alignment: Qt.AlignVCenter
                                        spacing: 2

                                        VitrailText {
                                            Layout.fillWidth: true
                                            text: pkgRow.modelData.name
                                            color: page.palette.foreground
                                            variant: "content"
                                            elide: Text.ElideRight
                                        }

                                        VitrailText {
                                            Layout.fillWidth: true
                                            text: pkgRow.modelData.description || ""
                                            color: page.palette.muted
                                            variant: "label"
                                            elide: Text.ElideRight
                                            visible: text !== ""
                                        }

                                        VitrailText {
                                            Layout.fillWidth: true
                                            text: page.packageMeta(pkgRow.modelData)
                                            color: page.palette.muted
                                            variant: "label"
                                            elide: Text.ElideRight
                                        }

                                        VitrailText {
                                            Layout.fillWidth: true
                                            visible: pkgRow.modelData.removable !== true
                                            text: page.reasonLabel(pkgRow.modelData.reason)
                                            color: page.palette.muted
                                            variant: "label"
                                        }
                                    }

                                    RowLayout {
                                        Layout.alignment: Qt.AlignVCenter
                                        spacing: VitrailTokens.gap("xs")

                                        Repeater {
                                            model: page.packageActions(pkgRow.modelData)

                                            delegate: Item {
                                                id: packageAction

                                                required property var modelData

                                                objectName: "pkgAction:" + packageAction.modelData.key + ":" + pkgRow.modelData.name
                                                Layout.preferredWidth: 32
                                                Layout.preferredHeight: 32
                                                Layout.alignment: Qt.AlignVCenter

                                                VitrailButton {
                                                    anchors.fill: parent
                                                    visible: packageAction.modelData.info !== true
                                                    variant: packageAction.modelData.variant
                                                    tone: packageAction.modelData.tone
                                                    icon: packageAction.modelData.icon
                                                    enabled: page.idle
                                                    onClicked: page.runPackageAction(packageAction.modelData.key,
                                                                                     pkgRow.modelData.name)
                                                    onHoveredChanged: {
                                                        if (hovered)
                                                            page.showTooltip(packageAction, packageAction.modelData.tooltip,
                                                                             packageAction.modelData.detail)
                                                        else
                                                            page.hideTooltip(packageAction)
                                                    }
                                                }

                                                VitrailIcon {
                                                    anchors.centerIn: parent
                                                    visible: packageAction.modelData.info === true
                                                    icon: packageAction.modelData.icon
                                                    color: page.palette.muted
                                                    pixelSize: VitrailTokens.size("subtitle")
                                                }

                                                MouseArea {
                                                    anchors.fill: parent
                                                    visible: packageAction.modelData.info === true
                                                    hoverEnabled: packageAction.modelData.info === true
                                                    enabled: packageAction.modelData.info === true
                                                    cursorShape: Qt.ArrowCursor
                                                    onContainsMouseChanged: {
                                                        if (containsMouse)
                                                            page.showTooltip(packageAction,
                                                                             packageAction.modelData.tooltip,
                                                                             packageAction.modelData.detail)
                                                        else
                                                            page.hideTooltip(packageAction)
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                ConfirmRow {
                                    visible: page.confirm === "package:" + pkgRow.modelData.name
                                    message: page.t("apps.remove.confirm").replace("%1", pkgRow.modelData.name)
                                    confirmText: page.t("apps.actions.remove")
                                    cancelText: page.t("dialog.cancel")
                                    onConfirmed: page.confirmRemove()
                                    onCancelled: page.cancelConfirm()
                                }
                            }
                        }
                    }

                    Section {
                        Layout.fillWidth: true
                        visible: page.hiddenApps.length > 0
                        icon: "visibility_off"
                        title: page.t("apps.installed.hidden")
                        badge: String(page.hiddenApps.length)
                        foreground: page.palette.foreground
                        accent: page.palette.primary

                        VitrailSettingRow {
                            label: page.t("apps.installed.hidden.help")
                            foreground: page.palette.foreground
                            muted: page.palette.muted
                        }

                        Repeater {
                            model: page.hiddenApps

                            delegate: RowLayout {
                                id: hiddenRow

                                required property var modelData

                                Layout.fillWidth: true
                                spacing: VitrailTokens.gap("sm")

                                VitrailIcon {
                                    icon: "apps"
                                    color: page.palette.muted
                                    pixelSize: 18
                                }

                                VitrailText {
                                    Layout.fillWidth: true
                                    text: hiddenRow.modelData.name
                                    color: page.palette.foreground
                                    variant: "content"
                                    elide: Text.ElideRight
                                }

                                VitrailButton {
                                    variant: "tonal"
                                    tone: "secondary"
                                    text: page.t("apps.actions.show")
                                    onClicked: page.showHidden(hiddenRow.modelData.id)
                                }
                            }
                        }
                    }

                    Section {
                        Layout.fillWidth: true
                        icon: "delete_sweep"
                        title: page.t("apps.cleanup")
                        foreground: page.palette.foreground
                        accent: page.palette.primary

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                VitrailText {
                                    text: page.t("apps.cleanup.orphans")
                                    color: page.palette.foreground
                                    variant: "content"
                                }

                                VitrailText {
                                    text: page.orphans.length > 0
                                          ? page.t("apps.cleanup.orphans.count").replace("%1", String(page.orphans.length))
                                          : page.t("apps.result.done")
                                    color: page.palette.muted
                                    variant: "label"
                                }
                            }

                            VitrailButton {
                                objectName: "cleanOrphans"
                                visible: page.orphans.length > 0
                                variant: "tonal"
                                tone: "secondary"
                                text: page.t("apps.actions.remove")
                                enabled: page.idle
                                onClicked: page.confirm = "orphans"
                            }
                        }

                        ConfirmRow {
                            visible: page.confirm === "orphans"
                            message: page.t("apps.cleanup.orphans.confirm").replace("%1", page.orphans.join(", "))
                            confirmText: page.t("apps.actions.remove")
                            cancelText: page.t("dialog.cancel")
                            onConfirmed: page.confirmRemove()
                            onCancelled: page.cancelConfirm()
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("sm")

                            VitrailText {
                                Layout.fillWidth: true
                                text: page.t("apps.cleanup.flatpak")
                                color: page.palette.foreground
                                variant: "content"
                            }

                            VitrailButton {
                                objectName: "cleanFlatpak"
                                variant: "tonal"
                                tone: "secondary"
                                text: page.t("apps.actions.remove")
                                enabled: page.idle
                                onClicked: page.confirm = "flatpak-clean"
                            }
                        }

                        ConfirmRow {
                            visible: page.confirm === "flatpak-clean"
                            message: page.t("apps.cleanup.flatpak.confirm")
                            confirmText: page.t("apps.actions.remove")
                            cancelText: page.t("dialog.cancel")
                            onConfirmed: page.confirmRemove()
                            onCancelled: page.cancelConfirm()
                        }
                    }
                }

                // =================================================== Startup ==
                ColumnLayout {
                    Layout.fillWidth: true
                    visible: page.tab === "startup"
                    spacing: VitrailTokens.gap("lg")

                    Section {
                        Layout.fillWidth: true
                        icon: "speed"
                        title: page.t("apps.startup.title")
                        foreground: page.palette.foreground
                        accent: page.palette.primary

                        VitrailField {
                            id: startupAppField

                            objectName: "startupAppField"
                            Layout.fillWidth: true
                            readOnly: true
                            leadingIcon: "apps"
                            label: page.t("apps.startup.add")
                            placeholder: page.t("apps.startup.add.placeholder")
                            text: ""

                            MouseArea {
                                objectName: "startupAppFieldClick"
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: page.pickerOpen = !page.pickerOpen
                            }
                        }

                        VitrailText {
                            Layout.fillWidth: true
                            visible: page.startupRows.length === 0
                            text: page.t("apps.startup.empty")
                            color: page.palette.muted
                            variant: "content"
                        }

                        Repeater {
                            model: page.startupRows

                            delegate: ColumnLayout {
                                id: startupRow

                                required property var modelData
                                required property int index

                                Layout.fillWidth: true
                                spacing: VitrailTokens.gap("sm")

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: VitrailTokens.gap("sm")

                                    VitrailIcon {
                                        icon: "apps"
                                        color: page.palette.muted
                                        pixelSize: 18
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 2

                                        VitrailText {
                                            Layout.fillWidth: true
                                            text: startupRow.modelData.name
                                            color: page.palette.foreground
                                            variant: "content"
                                            elide: Text.ElideRight
                                        }

                                        VitrailText {
                                            Layout.fillWidth: true
                                            visible: startupRow.modelData.missing
                                            text: page.t("apps.startup.missing")
                                            color: page.palette.error
                                            variant: "label"
                                        }
                                    }

                                    VitrailButton {
                                        variant: "plain"
                                        tone: "secondary"
                                        icon: "arrow_upward"
                                        enabled: page.idle && startupRow.index > 0
                                        onClicked: page.moveStartup(startupRow.modelData.id, -1)
                                    }

                                    VitrailButton {
                                        variant: "plain"
                                        tone: "secondary"
                                        icon: "arrow_downward"
                                        enabled: page.idle && startupRow.index < page.startupRows.length - 1
                                        onClicked: page.moveStartup(startupRow.modelData.id, 1)
                                    }

                                    VitrailButton {
                                        objectName: "startupTest:" + startupRow.modelData.id
                                        variant: "tonal"
                                        tone: "secondary"
                                        icon: "play_arrow"
                                        text: page.t("apps.actions.test")
                                        enabled: page.idle && !startupRow.modelData.missing
                                        onClicked: page.testStartup(startupRow.modelData.id)
                                    }

                                    VitrailButton {
                                        objectName: "startupRemove:" + startupRow.modelData.id
                                        variant: "outlined"
                                        tone: "error"
                                        icon: "delete"
                                        text: page.t("apps.startup.remove")
                                        enabled: page.idle
                                        onClicked: page.removeStartup(startupRow.modelData.id)
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: VitrailTokens.gap("sm")

                                    VitrailSelect {
                                        Layout.preferredWidth: VitrailTokens.size("display") * 3
                                        label: page.t("apps.startup.workspace")
                                        options: page.workspaceOptions
                                        current: String(startupRow.modelData.workspace)
                                        foreground: page.palette.foreground
                                        accent: page.palette.primary
                                        panel: page.palette.surfaceHigh
                                        onSelected: function (key) {
                                            page.updateStartup(startupRow.modelData.id, { workspace: Number(key) })
                                        }
                                    }

                                    VitrailSelect {
                                        Layout.preferredWidth: VitrailTokens.size("display") * 4
                                        label: page.t("apps.startup.monitor")
                                        options: page.monitorOptions
                                        current: startupRow.modelData.monitor
                                        foreground: page.palette.foreground
                                        accent: page.palette.primary
                                        panel: page.palette.surfaceHigh
                                        onSelected: function (key) {
                                            page.updateStartup(startupRow.modelData.id, { monitor: key })
                                        }
                                    }

                                    VitrailSelect {
                                        Layout.preferredWidth: VitrailTokens.size("display") * 4
                                        label: page.t("apps.startup.mode")
                                        options: page.modeOptions(startupRow.modelData)
                                        current: startupRow.modelData.mode
                                        foreground: page.palette.foreground
                                        accent: page.palette.primary
                                        panel: page.palette.surfaceHigh
                                        onSelected: function (key) {
                                            page.updateStartup(startupRow.modelData.id, { mode: key })
                                        }
                                    }

                                    VitrailField {
                                        Layout.preferredWidth: 92
                                        label: page.t("apps.startup.delay")
                                        text: String(startupRow.modelData.delay)
                                        onAccepted: {
                                            var value = parseInt(text, 10)
                                            if (!isNaN(value))
                                                page.updateStartup(startupRow.modelData.id, { delay: value })
                                        }
                                    }
                                }
                            }
                        }

                        VitrailText {
                            Layout.fillWidth: true
                            text: page.t("apps.startup.mode.help")
                            color: page.palette.muted
                            variant: "label"
                            wrapMode: Text.WordWrap
                        }
                    }

                    Section {
                        Layout.fillWidth: true
                        icon: "power_settings_new"
                        title: page.t("apps.startup.system")
                        foreground: page.palette.foreground
                        accent: page.palette.primary

                        VitrailText {
                            Layout.fillWidth: true
                            text: page.t("apps.startup.system.help")
                            color: page.palette.muted
                            variant: "label"
                            wrapMode: Text.WordWrap
                        }

                        Repeater {
                            model: page.systemAutostart

                            delegate: RowLayout {
                                id: systemRow

                                required property var modelData

                                Layout.fillWidth: true
                                spacing: VitrailTokens.gap("sm")

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2

                                    VitrailText {
                                        Layout.fillWidth: true
                                        text: systemRow.modelData.name
                                        color: page.palette.foreground
                                        variant: "content"
                                        elide: Text.ElideRight
                                    }

                                    VitrailText {
                                        Layout.fillWidth: true
                                        text: systemRow.modelData.source === "user"
                                              ? page.t("apps.startup.title")
                                              : page.t("apps.startup.system")
                                        color: page.palette.muted
                                        variant: "label"
                                    }
                                }

                                VitrailButton {
                                    visible: page.apps.some(function (one) { return one.id === systemRow.modelData.id })
                                    variant: "plain"
                                    tone: "secondary"
                                    icon: "add"
                                    enabled: page.idle
                                    onClicked: page.adoptSystem(systemRow.modelData)
                                }

                                VitrailSwitch {
                                    checked: systemRow.modelData.enabled === true
                                    enabled: page.idle
                                    foreground: page.palette.foreground
                                    accent: page.palette.primary
                                    onToggled: function (value) {
                                        page.toggleSystem(systemRow.modelData.id, value)
                                    }
                                }
                            }
                        }
                    }
                }

                // ================================================== Defaults ==
                ColumnLayout {
                    Layout.fillWidth: true
                    visible: page.tab === "defaults"
                    spacing: VitrailTokens.gap("lg")

                    Section {
                        Layout.fillWidth: true
                        icon: "star"
                        title: page.t("apps.tab.defaults")
                        foreground: page.palette.foreground
                        accent: page.palette.primary

                        VitrailText {
                            Layout.fillWidth: true
                            text: page.t("apps.defaults.help")
                            color: page.palette.muted
                            variant: "label"
                            wrapMode: Text.WordWrap
                        }

                        Repeater {
                            model: page.defaults

                            delegate: VitrailSelect {
                                id: defaultRow

                                required property var modelData

                                objectName: "defaultSelect:" + defaultRow.modelData.key
                                Layout.fillWidth: true
                                label: page.defaultLabel(defaultRow.modelData.key)
                                options: page.defaultOptions(defaultRow.modelData)
                                current: defaultRow.modelData.current || ""
                                foreground: page.palette.foreground
                                accent: page.palette.primary
                                panel: page.palette.surfaceHigh
                                onSelected: function (key) {
                                    if (key !== "")
                                        page.setDefault(defaultRow.modelData.key, key)
                                }
                            }
                        }
                    }

                    Section {
                        Layout.fillWidth: true
                        icon: "description"
                        title: page.t("apps.defaults.fileTypes")
                        foreground: page.palette.foreground
                        accent: page.palette.primary

                        VitrailText {
                            Layout.fillWidth: true
                            text: page.t("apps.defaults.fileTypes.help")
                            color: page.palette.muted
                            variant: "label"
                            wrapMode: Text.WordWrap
                        }

                        Repeater {
                            model: page.fileDefaults

                            delegate: RowLayout {
                                id: fileRow

                                required property var modelData

                                Layout.fillWidth: true
                                spacing: VitrailTokens.gap("sm")

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignVCenter
                                    spacing: 2

                                    VitrailText {
                                        Layout.fillWidth: true
                                        text: page.mimeLabel(fileRow.modelData)
                                        color: page.palette.foreground
                                        variant: "content"
                                        elide: Text.ElideRight
                                    }

                                    VitrailText {
                                        Layout.fillWidth: true
                                        text: fileRow.modelData.mime || ""
                                        color: page.palette.muted
                                        variant: "label"
                                        elide: Text.ElideRight
                                    }
                                }

                                VitrailSelect {
                                    objectName: "fileDefaultSelect:" + fileRow.modelData.mime
                                    Layout.preferredWidth: VitrailTokens.size("display") * 6
                                    Layout.alignment: Qt.AlignVCenter
                                    options: page.defaultOptions(fileRow.modelData)
                                    current: fileRow.modelData.current || ""
                                    foreground: page.palette.foreground
                                    accent: page.palette.primary
                                    panel: page.palette.surfaceHigh
                                    onSelected: function (key) {
                                        if (key !== "")
                                            page.setFileDefault(fileRow.modelData.mime, key)
                                    }
                                }
                            }
                        }
                    }
                }

                // =================================================== Flatpak ==
                ColumnLayout {
                    Layout.fillWidth: true
                    visible: page.tab === "flatpak"
                    spacing: VitrailTokens.gap("lg")

                    VitrailText {
                        Layout.fillWidth: true
                        text: page.t("apps.flatpak.help")
                        color: page.palette.muted
                        variant: "label"
                        wrapMode: Text.WordWrap
                    }

                    VitrailText {
                        Layout.fillWidth: true
                        visible: page.flatpaks.length === 0
                        text: page.t("apps.flatpak.empty")
                        color: page.palette.muted
                        variant: "content"
                    }

                    Repeater {
                        model: page.flatpaks

                        delegate: Section {
                            id: flatpakCard

                            required property var modelData

                            Layout.fillWidth: true
                            icon: "widgets"
                            title: flatpakCard.modelData.name
                            badge: flatpakCard.modelData.version || ""
                            foreground: page.palette.foreground
                            accent: page.palette.primary

                            GridLayout {
                                Layout.fillWidth: true
                                columns: 2
                                columnSpacing: VitrailTokens.gap("lg")
                                rowSpacing: VitrailTokens.gap("xs")

                                Repeater {
                                    model: page.permissionKeys

                                    delegate: RowLayout {
                                        id: permissionRow

                                        required property string modelData

                                        Layout.fillWidth: true
                                        spacing: VitrailTokens.gap("sm")

                                        VitrailText {
                                            Layout.fillWidth: true
                                            text: page.t("apps.flatpak.permission." + permissionRow.modelData)
                                            color: page.palette.foreground
                                            variant: "content"
                                        }

                                        VitrailSwitch {
                                            checked: flatpakCard.modelData.permissions
                                                     && flatpakCard.modelData.permissions[permissionRow.modelData] === true
                                            enabled: page.idle
                                            foreground: page.palette.foreground
                                            accent: page.palette.primary
                                            onToggled: function (value) {
                                                page.togglePermission(flatpakCard.modelData.id, permissionRow.modelData, value)
                                            }
                                        }
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true

                                Item { Layout.fillWidth: true }

                                VitrailButton {
                                    variant: "outlined"
                                    tone: "secondary"
                                    icon: "restart_alt"
                                    text: page.t("apps.flatpak.reset")
                                    enabled: page.idle
                                    onClicked: page.askResetFlatpak(flatpakCard.modelData.id)
                                }
                            }

                            ConfirmRow {
                                visible: page.confirm === "reset:" + flatpakCard.modelData.id
                                message: page.t("apps.flatpak.reset.confirm").replace("%1", flatpakCard.modelData.name)
                                confirmText: page.t("apps.flatpak.reset")
                                cancelText: page.t("dialog.cancel")
                                onConfirmed: page.confirmRemove()
                                onCancelled: page.cancelConfirm()
                            }
                        }
                    }
                }
            }
        }
    }

    // One tooltip host for the installed rows' option buttons; clamped inside
    // the page so it never leaves the window.
    VitrailTooltip {
        id: tipHost

        objectName: "appsTooltip"
        z: 100
        text: page.tipText
        detail: page.tipDetail
        active: page.tipOwner !== null && page.tipText !== ""
        edge: page.tipAbove ? "bottom" : "top"
        x: Math.max(VitrailTokens.gap("xs"),
                    Math.min(page.width - width - VitrailTokens.gap("xs"),
                             page.tipPoint.x - width / 2))
        y: page.tipAbove
           ? page.tipPoint.y - height - VitrailTokens.gap("sm")
           : page.tipPoint.y + (page.tipOwner ? page.tipOwner.height : 0) + VitrailTokens.gap("sm")
    }

    // The searchable app picker, deployed in a modal with its own search field
    // and the icon/name/description rows of the Shortcuts widget.
    Popup {
        id: appPickerPopup

        objectName: "startupAppPicker"
        parent: Overlay.overlay
        anchors.centerIn: parent
        modal: true
        // No scrim: the platform style's dim washes a dark window white.
        dim: false
        padding: 0
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        width: Math.min(480, (page.Window.window ? page.Window.window.width : 1000) - 2 * VitrailTokens.gap("xl"))
        height: contentItem.implicitHeight

        onOpened: Qt.callLater(function () { pickerSearch.forceActiveFocus() })
        onClosed: {
            if (page.pickerOpen)
                page.pickerOpen = false
            page.pickerQuery = ""
        }

        enter: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
            NumberAnimation { property: "scale"; from: VitrailTokens.motion.smooth.scale; to: 1; duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
        }

        exit: Transition {
            NumberAnimation { property: "opacity"; to: 0; duration: VitrailTokens.duration("fast") }
        }

        background: Rectangle {
            radius: VitrailTokens.radius
            color: VitrailTokens.solid("surfaceHigh", 0.98)
            border.width: 1
            border.color: VitrailTokens.solid("foreground", 0.14)
        }

        contentItem: Item {
            implicitWidth: 480
            implicitHeight: pickerColumn.implicitHeight + 2 * VitrailTokens.gap("lg")

            ColumnLayout {
                id: pickerColumn

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: VitrailTokens.gap("lg")
                spacing: VitrailTokens.gap("sm")

                RowLayout {
                    Layout.fillWidth: true
                    spacing: VitrailTokens.gap("sm")

                    VitrailText {
                        Layout.fillWidth: true
                        variant: "title"
                        text: page.t("apps.startup.add")
                        elide: Text.ElideRight
                    }

                    VitrailButton {
                        variant: "plain"
                        tone: "secondary"
                        icon: "close"
                        onClicked: page.pickerOpen = false
                    }
                }

                VitrailField {
                    id: pickerSearch

                    objectName: "startupAppSearch"
                    Layout.fillWidth: true
                    leadingIcon: "search"
                    placeholder: page.t("apps.startup.search")
                    text: page.pickerQuery
                    onTextChanged: if (page.pickerQuery !== text) page.pickerQuery = text
                }

                VitrailText {
                    Layout.fillWidth: true
                    visible: page.pickerApps.length === 0
                    variant: "label"
                    horizontalAlignment: Text.AlignHCenter
                    color: page.palette.muted
                    text: page.t("apps.startup.noApps")
                }

                ListView {
                    id: startupPickerList

                    objectName: "startupAppList"
                    Layout.fillWidth: true
                    implicitHeight: Math.min(320, Math.max(0, contentHeight))
                    visible: page.pickerApps.length > 0
                    clip: true
                    spacing: 2
                    boundsBehavior: Flickable.StopAtBounds
                    model: page.pickerApps

                    delegate: Rectangle {
                        id: pickerRow

                        required property var modelData

                        objectName: "startupAppOption:" + pickerRow.modelData.id
                        width: ListView.view.width
                        height: pickerRowContent.implicitHeight + 2 * VitrailTokens.gap("xs")
                        radius: Math.round(VitrailTokens.radius * 0.5)
                        color: pickerHover.hovered
                               ? VitrailTokens.solid("primary", 0.16)
                               : "transparent"

                        RowLayout {
                            id: pickerRowContent

                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: VitrailTokens.gap("xs")
                            anchors.rightMargin: VitrailTokens.gap("xs")
                            spacing: VitrailTokens.gap("xs")

                            Item {
                                Layout.alignment: Qt.AlignVCenter
                                implicitWidth: 24
                                implicitHeight: 24

                                Image {
                                    id: pickerIcon

                                    anchors.fill: parent
                                    source: pickerRow.modelData.iconPath ? "file://" + pickerRow.modelData.iconPath : ""
                                    fillMode: Image.PreserveAspectFit
                                    asynchronous: true
                                    cache: true
                                    visible: status === Image.Ready
                                }

                                VitrailIcon {
                                    anchors.centerIn: parent
                                    visible: pickerIcon.status !== Image.Ready || !pickerRow.modelData.iconPath
                                    pixelSize: 16
                                    container: false
                                    icon: "apps"
                                    color: page.palette.primary
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                VitrailText {
                                    Layout.fillWidth: true
                                    variant: "label"
                                    fontWeight: "bold"
                                    elide: Text.ElideRight
                                    maximumLineCount: 1
                                    text: pickerRow.modelData.name || pickerRow.modelData.id || ""
                                }

                                VitrailText {
                                    Layout.fillWidth: true
                                    visible: text !== ""
                                    variant: "label"
                                    color: page.palette.muted
                                    elide: Text.ElideRight
                                    maximumLineCount: 1
                                    text: pickerRow.modelData.comment || pickerRow.modelData.description || ""
                                }
                            }
                        }

                        HoverHandler {
                            id: pickerHover
                            cursorShape: Qt.PointingHandCursor
                        }

                        TapHandler {
                            onTapped: page.pickStartupApp(pickerRow.modelData)
                        }
                    }
                }
            }
        }
    }

    Timer {
        id: poller

        interval: VitrailTokens.duration("poll")
        running: page.visible && page.busy !== ""
        repeat: true
        onTriggered: page.readState()
    }

    Timer {
        id: patience

        interval: VitrailTokens.duration("patience")
        running: page.visible && page.busy !== ""
        repeat: true
        onTriggered: page.settle()
    }

    Component.onCompleted: if (page.configDir !== "") page.readState()
}
