import QtQuick
import QtTest
import "../../bar/desktop"
import "../../bar/layouts.js" as Layouts
import "../../bar/dock/dock.js" as Dock
import "../../bar/kit"

TestCase {
    id: testCase

    name: "StudioToolDrawers"
    when: windowShown
    visible: true
    width: 1100
    height: 820

    VitrailPalette {
        id: palette
    }

    readonly property var testStrings: ({
        "desktop.edit.palette": "Widgets",
        "desktop.edit.surface.desktop": "Desktop",
        "desktop.edit.surface.lockscreen": "Lock screen",
        "desktop.edit.surface.aod": "Always-On Display",
        "desktop.edit.lockscreen.syncDesktop": "Mirror desktop layout",
        "desktop.edit.lockscreen.syncDesktop.help": "Automatically keeps the lock screen synced.",
        "desktop.edit.lockscreen.copyDesktop": "Copy from desktop",
        "desktop.edit.selected": "Selected widget",
        "desktop.edit.scale": "Size",
        "desktop.edit.clear": "Clear all",
        "desktop.editor.font": "Font",
        "desktop.editor.font.inherit": "Inherit",
        "desktop.editor.weight.inherit": "Inherit",
        "desktop.editor.weight.regular": "Regular",
        "desktop.editor.weight.medium": "Medium",
        "desktop.editor.weight.bold": "Bold",
        "desktop.editor.italic": "Italic",
        "datetime.clock.type.digital": "Digital",
        "datetime.clock.type.analog": "Analog",
        "datetime.clock.style": "Style",
        "datetime.clock.analogBg": "Dial background",
        "datetime.clock.analogHands": "Clock hands",
        "datetime.clock.bgOpacity": "Background opacity",
        "datetime.clock.analogMargin": "Edge margin",
        "datetime.clock.showDate": "Show date",
        "datetime.clock.showSeconds": "Show seconds",
        "studio.widgets.added": "Added",
        "studio.widgets.catalog": "Available widgets",
        "desktop.edit.tab.bar": "Bar",
        "bar.editor.global": "Global",
        "studio.bar.tab.look": "Look",
        "desktop.edit.bar.elements": "Elements",
        "studio.bar.tab.options": "Options",
        "studio.bar.edgeScreen": "Position on this screen",
        "studio.bar.followGlobal": "Follow global",
        "bar.edge.top": "Top",
        "bar.edge.bottom": "Bottom",
        "bar.edge.left": "Left",
        "bar.edge.right": "Right",
        "bar.attachment": "Attachment",
        "studio.bar.attachedEdge": "Attached to edge",
        "bar.attachment.floating": "Floating",
        "bar.distribution": "Distribution",
        "bar.distribution.full": "Full",
        "studio.bar.dist.islands": "Separate islands",
        "bar.distribution.centeredStrip": "Centered strip",
        "studio.bar.dist.centeredIsland": "Single island",
        "bar.editor.density": "Density",
        "bar.editor.density.comfortable": "Comfortable",
        "bar.editor.density.compact": "Compact",
        "bar.size": "Bar size",
        "bar.opacity.follow": "Like focused windows",
        "bar.opacity.value": "Bar opacity",
        "bar.editor.fullscreen": "Hide on fullscreen",
        "bar.screens": "Monitors",
        "bar.screens.primary": "Primary only",
        "bar.screens.all": "All monitors",
        "bar.editor.divider.add": "Add divider",
        "bar.editor.chip.add": "New chip",
        "bar.editor.chip": "Chip",
        "bar.editor.chip.dropHint": "Drag elements here",
        "bar.editor.group.start": "Start",
        "bar.editor.group.center": "Center",
        "bar.editor.group.end": "End",
        "studio.bar.hidden": "Available / Hidden",
        "studio.bar.emptyGroup": "Drop elements here",
        "bar.trayStyle": "Tray apps",
        "bar.trayStyle.inline": "Fold out",
        "bar.trayStyle.popup": "Popup",
        "bar.batteryChip": "Battery chip",
        "bar.bluetoothChip": "Bluetooth chip",
        "bar.keyboardChip": "Keyboard layout chip",
        "bar.editor.drag": "Drag to reorder",
        "desktop.edit.tab.dock": "Dock",
        "studio.dock.enabled": "Enabled",
        "studio.dock.disabled": "Hidden",
        "studio.dock.look": "Look",
        "dock.enabled": "Show the dock",
        "dock.edge": "Edge",
        "dock.edge.bottom": "Bottom",
        "dock.edge.top": "Top",
        "dock.edge.left": "Left",
        "dock.edge.right": "Right",
        "dock.attached": "Attached",
        "dock.floating": "Floating",
        "dock.autohide": "Hide until the pointer reaches the edge",
        "dock.notify": "Notification badges",
        "dock.magnify": "Magnification",
        "dock.magnify.none": "None",
        "dock.magnify.planet": "Planet",
        "dock.magnify.individual": "Individual",
        "dock.magnifyRange": "Reach",
        "dock.magnifyScale": "Size",
        "dock.widgets": "Dock widgets",
        "panel.widget.clock": "Clock",
        "dock.widget.position.start": "Start",
        "dock.widget.position.end": "End",
        "dock.pinned": "Pinned apps"
    })

    Component {
        id: widgetsDrawerComponent

        StudioWidgetsDrawer {
            height: 760
            strings: testCase.testStrings
            surface: "desktop"
            placed: [
                {
                    id: "clock",
                    x: 0.5,
                    y: 0.35,
                    size: "md",
                    scale: 1.0,
                    style: "full",
                    font: "",
                    weight: "",
                    italic: false,
                    analogBg: "",
                    analogHands: "",
                    bgOpacity: -1,
                    edgeMargin: -1,
                    showDate: null,
                    showSeconds: null
                }
            ]
            selection: ""
            selectedEntry: null
            fonts: ["Roboto", "Inter", "JetBrains Mono"]
            clock: ({
                style: "full",
                analogBg: "circle",
                analogHands: "classic",
                bgOpacity: 1,
                analogMargin: 0.5,
                showDate: true,
                showSeconds: true
            })
            lockscreenSyncDesktop: false
            busy: false
        }
    }

    Component {
        id: barDrawerComponent

        StudioBarDrawer {
            height: 760
            strings: testCase.testStrings
            barText: ""
            positionsText: "{}"
            monitorName: "DP-1"
            bar: ({
                edge: "left",
                trayStyle: "inline",
                batteryChip: true,
                bluetoothChip: true,
                keyboard: true,
                dragReorder: true,
                style: "docked",
                screens: "primary",
                opacityFollow: true,
                opacity: 0.9,
                size: 36
            })
            busy: false
        }
    }

    Component {
        id: dockDrawerComponent

        StudioDockDrawer {
            height: 760
            strings: testCase.testStrings
            dock: ({
                enabled: true,
                edge: "bottom",
                attached: true,
                autohide: false,
                notify: true,
                magnify: "planet",
                magnifyRange: 2,
                magnifyScale: 1.32,
                widgets: "[]",
                pinned: JSON.stringify([
                    { id: "firefox", desktop: "firefox.desktop", name: "Firefox", icon: "public" },
                    { id: "kitty", desktop: "kitty.desktop", name: "Kitty", icon: "terminal" }
                ])
            })
            busy: false
        }
    }

    Component {
        id: styleDrawerComponent

        StudioStyleDrawer {
            height: 760
            strings: ({})
            prefs: ({})
        }
    }

    Component {
        id: notifDrawerComponent

        StudioNotifOsdDrawer {
            height: 760
            strings: ({})
            prefs: ({})
        }
    }

    Component {
        id: stripComponent

        StudioEdgeStrip {
            width: 900
            kind: "bar"
            edge: "top"
            barVariant: "docked"
            strings: testCase.testStrings
        }
    }

    Component {
        id: spyComponent

        SignalSpy {}
    }

    function initTestCase() {
        VitrailTokens.configure({
            surface: palette.surface,
            surfaceHigh: palette.surfaceHigh,
            foreground: palette.foreground,
            muted: palette.muted,
            primary: palette.primary,
            accentForeground: palette.accentForeground,
            info: palette.info,
            infoForeground: palette.infoForeground,
            warning: palette.warning,
            warningForeground: palette.warningForeground,
            error: palette.error,
            errorForeground: palette.errorForeground
        }, true, "glass", ({}))
    }

    function watch(target, name) {
        return createTemporaryObject(spyComponent, testCase, { target: target, signalName: name })
    }

    function clickCenter(item) {
        verify(item !== null)
        verify(item.visible)
        tryVerify(function () { return item.width > 0 && item.height > 0 }, 1000)
        mouseClick(item, item.width / 2, item.height / 2)
    }

    function clickSegment(seg, index) {
        verify(seg !== null)
        verify(seg.visible)
        tryVerify(function () { return seg.width > 0 && seg.height > 0 }, 1000)
        var flick = seg.children[0]
        var row = flick.contentItem.children[1]
        var items = []
        for (var i = 0; i < row.children.length; i++) {
            var child = row.children[i]
            if (child && child.hasOwnProperty("modelData"))
                items.push(child)
        }
        verify(index >= 0 && index < items.length)
        clickCenter(items[index])
    }

    // --- Shared Width Contract ----------------------------------------------

    function test_all_five_drawers_share_344_implicit_width() {
        var styleD = createTemporaryObject(styleDrawerComponent, testCase)
        var notifD = createTemporaryObject(notifDrawerComponent, testCase)
        var widgetsD = createTemporaryObject(widgetsDrawerComponent, testCase)
        var barD = createTemporaryObject(barDrawerComponent, testCase)
        var dockD = createTemporaryObject(dockDrawerComponent, testCase)

        compare(styleD.implicitWidth, 344)
        compare(notifD.implicitWidth, 344)
        compare(widgetsD.implicitWidth, 344)
        compare(barD.implicitWidth, 344)
        compare(dockD.implicitWidth, 344)
    }

    // --- StudioWidgetsDrawer ------------------------------------------------

    function test_widgets_drawer_catalog_per_surface() {
        var drawer = createTemporaryObject(widgetsDrawerComponent, testCase)
        verify(drawer !== null)
        waitForRendering(drawer)

        // Desktop has toggles, notes, clock, image
        verify(findChild(drawer, "studioWidgetCatalog-toggles") !== null)
        verify(findChild(drawer, "studioWidgetCatalog-notes") !== null)
        verify(findChild(drawer, "studioWidgetCatalog-clock") !== null)
        verify(findChild(drawer, "studioWidgetCatalog-image") !== null)

        // Lockscreen drops toggles, keeps notes, clock, image
        drawer.surface = "lockscreen"
        waitForRendering(drawer)
        verify(findChild(drawer, "studioWidgetCatalog-toggles") === null)
        verify(findChild(drawer, "studioWidgetCatalog-notes") !== null)
        verify(findChild(drawer, "studioWidgetCatalog-clock") !== null)
        verify(findChild(drawer, "studioWidgetCatalog-image") !== null)

        // AOD drops toggles, notes, image; keeps clock & media/weather/resources/pomodoro/timer/calendar
        drawer.surface = "aod"
        waitForRendering(drawer)
        verify(findChild(drawer, "studioWidgetCatalog-toggles") === null)
        verify(findChild(drawer, "studioWidgetCatalog-notes") === null)
        verify(findChild(drawer, "studioWidgetCatalog-image") === null)
        verify(findChild(drawer, "studioWidgetCatalog-clock") !== null)
        verify(findChild(drawer, "studioWidgetCatalog-media") !== null)
    }

    function test_widgets_drawer_add_select_remove_and_clear() {
        var drawer = createTemporaryObject(widgetsDrawerComponent, testCase)
        verify(drawer !== null)
        waitForRendering(drawer)

        var addSpy = watch(drawer, "addWidget")
        var selectSpy = watch(drawer, "selectWidget")
        var removeSpy = watch(drawer, "removeWidget")
        var clearSpy = watch(drawer, "clearAllRequested")

        // Unplaced item emits addWidget
        var weatherCard = findChild(drawer, "studioWidgetCatalog-weather")
        clickCenter(weatherCard)
        compare(addSpy.count, 1)
        compare(addSpy.signalArguments[0][0], "weather")

        // Placed item card click emits selectWidget
        var clockCard = findChild(drawer, "studioWidgetCatalog-clock")
        clickCenter(clockCard)
        compare(selectSpy.count, 1)
        compare(selectSpy.signalArguments[0][0], "clock")

        // Placed item trailing action emits removeWidget
        var clockAction = findChild(drawer, "studioWidgetCatalogAction-clock")
        clickCenter(clockAction)
        compare(removeSpy.count, 1)
        compare(removeSpy.signalArguments[0][0], "clock")

        // Clear all emits clearAllRequested
        var clearBtn = findChild(drawer, "studioWidgetsClearAll")
        clickCenter(clearBtn)
        compare(clearSpy.count, 1)
    }

    function test_widgets_drawer_inspector_and_clock_options() {
        var drawer = createTemporaryObject(widgetsDrawerComponent, testCase)
        verify(drawer !== null)
        waitForRendering(drawer)

        var inspector = findChild(drawer, "studioWidgetInspector")
        verify(inspector !== null)
        verify(!inspector.visible)

        // Select clock entry
        drawer.selection = "clock"
        drawer.selectedEntry = drawer.placed[0]
        waitForRendering(drawer)
        verify(inspector.visible)

        var styleSpy = watch(drawer, "setStyle")
        var clockOptSpy = watch(drawer, "setClockOption")
        var weightSpy = watch(drawer, "setWeight")
        var italicSpy = watch(drawer, "setItalic")
        var removeSpy = watch(drawer, "removeWidget")

        var bgSelect = findChild(drawer, "studioClockBgSelect")
        var handsSelect = findChild(drawer, "studioClockHandsSelect")
        verify(!bgSelect.visible)
        verify(!handsSelect.visible)

        // Switch clock mode to analog
        var modeSeg = findChild(drawer, "studioClockModeSeg")
        verify(modeSeg.visible)
        clickSegment(modeSeg, 1)
        compare(styleSpy.count, 1)
        compare(styleSpy.signalArguments[0][0], "clock")
        compare(styleSpy.signalArguments[0][1], "analogClassic")

        // Apply analog style on selectedEntry to inspect analog options
        var analogEntry = Object.assign({}, drawer.placed[0], { style: "analogClassic" })
        drawer.selectedEntry = analogEntry
        waitForRendering(drawer)
        verify(bgSelect.visible)
        verify(handsSelect.visible)

        // Toggle showDate
        var showDateSwitch = findChild(drawer, "studioClockShowDateSwitch")
        clickCenter(showDateSwitch)
        compare(clockOptSpy.count, 1)
        compare(clockOptSpy.signalArguments[0][0], "clock")
        compare(clockOptSpy.signalArguments[0][1].showDate, false)

        // Toggle italic
        var italicSwitch = findChild(drawer, "studioWidgetItalicSwitch")
        clickCenter(italicSwitch)
        compare(italicSpy.count, 1)
        compare(italicSpy.signalArguments[0][0], "clock")
        compare(italicSpy.signalArguments[0][1], true)

        // Weight segmented click
        var weightSeg = findChild(drawer, "studioWidgetWeightSeg")
        clickSegment(weightSeg, 3)
        compare(weightSpy.count, 1)
        compare(weightSpy.signalArguments[0][0], "clock")
        compare(weightSpy.signalArguments[0][1], "bold")

        // Delete button
        var deleteBtn = findChild(drawer, "studioWidgetDeleteBtn")
        clickCenter(deleteBtn)
        compare(removeSpy.count, 1)
        compare(removeSpy.signalArguments[0][0], "clock")
    }

    function test_widgets_drawer_lockscreen_mirror_and_busy() {
        var drawer = createTemporaryObject(widgetsDrawerComponent, testCase, {
            surface: "lockscreen",
            selection: "clock"
        })
        verify(drawer !== null)
        drawer.selectedEntry = drawer.placed[0]
        waitForRendering(drawer)

        var mirrorSpy = watch(drawer, "lockscreenSyncDesktopToggled")
        var copySpy = watch(drawer, "copyDesktopToLockscreenRequested")

        var mirrorSwitch = findChild(drawer, "studioWidgetsLockMirror")
        var copyBtn = findChild(drawer, "studioWidgetsCopyDesktop")
        var inspector = findChild(drawer, "studioWidgetInspector")
        verify(mirrorSwitch.visible)
        verify(copyBtn.visible)
        verify(inspector.visible)

        clickCenter(copyBtn)
        compare(copySpy.count, 1)

        clickCenter(mirrorSwitch)
        compare(mirrorSpy.count, 1)
        compare(mirrorSpy.signalArguments[0][0], true)

        drawer.lockscreenSyncDesktop = true
        waitForRendering(drawer)
        verify(!copyBtn.visible)
        verify(!inspector.visible)

        // Busy overlay
        var busyOverlay = findChild(drawer, "studioWidgetsBusyOverlay")
        verify(!busyOverlay.visible)
        drawer.busy = true
        verify(busyOverlay.visible)
        var addSpy = watch(drawer, "addWidget")
        mouseClick(busyOverlay, busyOverlay.width / 2, busyOverlay.height / 2)
        compare(addSpy.count, 0)
    }

    // --- StudioBarDrawer ----------------------------------------------------

    function test_bar_drawer_subtabs_and_all_8_style_combinations() {
        var drawer = createTemporaryObject(barDrawerComponent, testCase)
        verify(drawer !== null)
        waitForRendering(drawer)

        compare(drawer.subTab, "look")

        var subTabs = findChild(drawer, "studioBarSubTabs")
        var elementsTab = findChild(subTabs, "tab1")
        var optionsTab = findChild(subTabs, "tab2")
        var lookTab = findChild(subTabs, "tab0")

        clickCenter(elementsTab)
        compare(drawer.subTab, "elements")
        clickCenter(optionsTab)
        compare(drawer.subTab, "options")
        clickCenter(lookTab)
        compare(drawer.subTab, "look")

        var prefSpy = watch(drawer, "prefChanged")
        var attachmentSeg = findChild(drawer, "studioBarAttachment")
        var distFull = findChild(drawer, "studioBarDist-full")
        var distIslands = findChild(drawer, "studioBarDist-islands")
        var distCenteredStrip = findChild(drawer, "studioBarDist-centeredStrip")
        var distCenteredIsland = findChild(drawer, "studioBarDist-centeredIsland")

        // Docked combinations
        clickCenter(distIslands)
        clickCenter(distCenteredStrip)
        clickCenter(distCenteredIsland)
        clickCenter(distFull)

        // Switch attachment to floating -> emits "floating" (floating + full)
        clickSegment(attachmentSeg, 1)
        // Remaining 3 floating combinations
        clickCenter(distIslands)
        clickCenter(distCenteredStrip)
        clickCenter(distCenteredIsland)

        var emitted = []
        for (var i = 0; i < prefSpy.count; i++) {
            compare(prefSpy.signalArguments[i][0], "barStyle")
            emitted.push(prefSpy.signalArguments[i][1])
        }
        compare(emitted, [
            "islands",
            "centeredStrip",
            "centeredIsland",
            "docked",
            "floating",
            "floatingIslands",
            "floatingCenteredStrip",
            "floatingCenteredIsland"
        ])
    }

    function test_bar_drawer_edge_elements_options_and_busy() {
        var drawer = createTemporaryObject(barDrawerComponent, testCase)
        verify(drawer !== null)
        waitForRendering(drawer)

        var posSpy = watch(drawer, "positionChanged")
        var prefSpy = watch(drawer, "prefChanged")
        var layoutSpy = watch(drawer, "barLayoutChanged")
        var configSpy = watch(drawer, "configureElementRequested")

        // Per-monitor edge click emits positionChanged("edge", ...)
        var topEdge = findChild(drawer, "studioBarEdge-top")
        clickCenter(topEdge)
        compare(posSpy.count, 1)
        compare(posSpy.signalArguments[0][0], "edge")
        compare(posSpy.signalArguments[0][1], "top")

        // Global mode (no monitorName) emits prefChanged("barEdge", ...)
        drawer.monitorName = ""
        waitForRendering(drawer)
        var bottomEdge = findChild(drawer, "studioBarEdge-bottom")
        clickCenter(bottomEdge)
        compare(prefSpy.count, 1)
        compare(prefSpy.signalArguments[0][0], "barEdge")
        compare(prefSpy.signalArguments[0][1], "bottom")

        // Switch to Elements subTab & hide/show element
        var subTabs = findChild(drawer, "studioBarSubTabs")
        clickCenter(findChild(subTabs, "tab1"))
        waitForRendering(drawer)

        var clockToggle = findChild(drawer, "studioBarElementToggle-clock")
        clickCenter(clockToggle)
        compare(layoutSpy.count, 1)
        var docAfterHide = Layouts.sanitize(layoutSpy.signalArguments[0][0], "bar")
        verify(docAfterHide.hidden.indexOf("clock") >= 0)

        // Clock moved to the Available / Hidden section; re-find its toggle there.
        waitForRendering(drawer)
        var hiddenSection = findChild(drawer, "studioBarHiddenSection")
        verify(hiddenSection !== null && hiddenSection.visible)
        var hiddenClockRow = findChild(hiddenSection, "studioBarElementRow-clock")
        verify(hiddenClockRow !== null)
        var clockRestore = findChild(hiddenSection, "studioBarElementToggle-clock")
        verify(clockRestore !== null)
        drawer.scrollToEntry("clock")
        waitForRendering(drawer)
        clickCenter(clockRestore)
        compare(layoutSpy.count, 2)
        var docAfterShow = Layouts.sanitize(layoutSpy.signalArguments[1][0], "bar")
        verify(docAfterShow.hidden.indexOf("clock") < 0)

        // Gear button emits configureElementRequested
        waitForRendering(drawer)
        drawer.scrollToEntry("clock")
        waitForRendering(drawer)
        var clockGear = findChild(drawer, "studioBarElementGear-clock")
        clickCenter(clockGear)
        compare(configSpy.count, 1)
        compare(configSpy.signalArguments[0][0], "clock")

        // Options tab
        clickCenter(findChild(subTabs, "tab2"))
        waitForRendering(drawer)
        var batterySwitch = findChild(drawer, "studioBarBatteryChipSwitch")
        clickCenter(batterySwitch)
        compare(prefSpy.signalArguments[prefSpy.count - 1][0], "barBatteryChip")
        compare(prefSpy.signalArguments[prefSpy.count - 1][1], false)

        // Busy overlay
        var busyOverlay = findChild(drawer, "studioBarBusyOverlay")
        verify(!busyOverlay.visible)
        drawer.busy = true
        verify(busyOverlay.visible)
        var countBefore = prefSpy.count
        mouseClick(busyOverlay, busyOverlay.width / 2, busyOverlay.height / 2)
        compare(prefSpy.count, countBefore)
    }

    function test_bar_drawer_add_chip_expands_and_renders_empty_zone() {
        var drawer = createTemporaryObject(barDrawerComponent, testCase)
        verify(drawer !== null)
        waitForRendering(drawer)

        var subTabs = findChild(drawer, "studioBarSubTabs")
        clickCenter(findChild(subTabs, "tab1"))
        waitForRendering(drawer)

        var layoutSpy = watch(drawer, "barLayoutChanged")
        var addChipBtn = findChild(drawer, "studioBarAddChipBtn")
        clickCenter(addChipBtn)
        compare(layoutSpy.count, 1)

        var chipId = "chip-1"
        verify(drawer.barDoc.chips[chipId] !== undefined)
        compare(drawer.isChipExpanded(chipId), true)
        waitForRendering(drawer)

        var chipBody = findChild(drawer, "studioBarChipBody-" + chipId)
        var chipEmpty = findChild(drawer, "studioBarChipEmpty-" + chipId)
        verify(chipBody !== null && chipBody.visible)
        verify(chipEmpty !== null && chipEmpty.visible)
    }

    function test_bar_drawer_chip_collapse_and_expand() {
        var drawer = createTemporaryObject(barDrawerComponent, testCase)
        verify(drawer !== null)
        waitForRendering(drawer)

        var subTabs = findChild(drawer, "studioBarSubTabs")
        clickCenter(findChild(subTabs, "tab1"))
        waitForRendering(drawer)

        var expandBtn = findChild(drawer, "studioBarChipExpand-connections")
        var chipBody = findChild(drawer, "studioBarChipBody-connections")
        verify(expandBtn !== null)
        verify(chipBody !== null)
        compare(drawer.isChipExpanded("connections"), false)
        verify(!chipBody.visible)

        drawer.scrollToEntry("@connections")
        waitForRendering(drawer)
        clickCenter(expandBtn)
        waitForRendering(drawer)
        compare(drawer.isChipExpanded("connections"), true)
        verify(chipBody.visible)
        var netMember = findChild(drawer, "studioBarChipMember-network")
        verify(netMember !== null && netMember.visible)

        clickCenter(expandBtn)
        waitForRendering(drawer)
        compare(drawer.isChipExpanded("connections"), false)
        verify(!chipBody.visible)
    }

    function test_bar_drawer_drag_drop_chips_groups_and_hidden() {
        var drawer = createTemporaryObject(barDrawerComponent, testCase)
        verify(drawer !== null)
        waitForRendering(drawer)

        var subTabs = findChild(drawer, "studioBarSubTabs")
        clickCenter(findChild(subTabs, "tab1"))
        waitForRendering(drawer)

        // Expand @connections so its drop body and member rows are visible.
        drawer.setChipExpanded("connections", true)
        waitForRendering(drawer)

        // 1. Move "clock" from center into @connections chip body.
        var profileMember = findChild(drawer, "studioBarChipMember-profile")
        verify(profileMember !== null)
        var ptInDrawer = profileMember.mapToItem(drawer, profileMember.width / 2, profileMember.height - 2)
        drawer.beginDrag("clock", false)
        drawer.updateDrag(ptInDrawer.x, ptInDrawer.y)
        verify(drawer.dropTarget !== null && drawer.dropTarget.valid)
        compare(drawer.dropTarget.kind, "chip")
        compare(drawer.dropTarget.chip, "connections")
        var previewPill = findChild(drawer, "studioBarDropPreview")
        verify(previewPill !== null && previewPill.visible)
        drawer.finishDrag()
        waitForRendering(drawer)
        verify(drawer.barDoc.chips.connections.members.indexOf("clock") >= 0)
        compare(drawer.barDoc.order.center.indexOf("clock"), -1)

        // 2. Reorder "network" inside @connections.
        var profileRow = findChild(drawer, "studioBarChipMember-profile")
        var reorderPt = profileRow.mapToItem(drawer, profileRow.width / 2, profileRow.height - 2)
        drawer.beginDrag("network", false)
        drawer.updateDrag(reorderPt.x, reorderPt.y)
        verify(drawer.dropTarget !== null && drawer.dropTarget.valid)
        compare(drawer.dropTarget.kind, "chip")
        drawer.finishDrag()
        waitForRendering(drawer)
        verify(drawer.barDoc.chips.connections.members.indexOf("network")
               > drawer.barDoc.chips.connections.members.indexOf("bluetooth"))

        // 3. Move "network" out of @connections into start group before "workspaces".
        drawer.scrollToEntry("workspaces")
        waitForRendering(drawer)
        var wsRow = findChild(drawer, "studioBarElementRow-workspaces")
        verify(wsRow !== null)
        var wsPt = wsRow.mapToItem(drawer, wsRow.width / 2, 2)
        drawer.beginDrag("network", false)
        drawer.updateDrag(wsPt.x, wsPt.y)
        verify(drawer.dropTarget !== null && drawer.dropTarget.valid)
        compare(drawer.dropTarget.kind, "group")
        compare(drawer.dropTarget.group, "start")
        drawer.finishDrag()
        waitForRendering(drawer)
        verify(drawer.barDoc.order.start.indexOf("network") >= 0)
        compare(drawer.barDoc.chips.connections.members.indexOf("network"), -1)

        // 4. Refuse dropping a chip or divider into a chip, and fixed element into another group.
        drawer.scrollToEntry("@connections")
        waitForRendering(drawer)
        var btRow = findChild(drawer, "studioBarChipMember-bluetooth")
        var btPt = btRow.mapToItem(drawer, btRow.width / 2, btRow.height / 2)
        drawer.beginDrag("@connections", false)
        drawer.updateDrag(btPt.x, btPt.y)
        verify(drawer.dropTarget !== null && !drawer.dropTarget.valid)
        drawer.cancelDrag()

        // Add divider first and test dropping it into a chip is invalid.
        drawer.addDivider()
        waitForRendering(drawer)
        drawer.scrollToEntry("@connections")
        waitForRendering(drawer)
        btRow = findChild(drawer, "studioBarChipMember-bluetooth")
        btPt = btRow.mapToItem(drawer, btRow.width / 2, btRow.height / 2)
        drawer.beginDrag("divider", false)
        drawer.updateDrag(btPt.x, btPt.y)
        verify(drawer.dropTarget !== null && !drawer.dropTarget.valid)
        drawer.cancelDrag()

        // Fixed element "launcher" dropped on "power" (end) -> invalid with reason "fixed".
        drawer.scrollToEntry("power")
        waitForRendering(drawer)
        var powerRow = findChild(drawer, "studioBarElementRow-power")
        var powerPt = powerRow.mapToItem(drawer, powerRow.width / 2, 2)
        drawer.beginDrag("launcher", false)
        drawer.updateDrag(powerPt.x, powerPt.y)
        verify(drawer.dropTarget !== null && !drawer.dropTarget.valid)
        compare(drawer.dropTarget.reason, "fixed")
        drawer.cancelDrag()

        // 5. Drag a hidden element ("weather") from Available / Hidden into start group.
        drawer.scrollToEntry("workspaces")
        waitForRendering(drawer)
        wsRow = findChild(drawer, "studioBarElementRow-workspaces")
        wsPt = wsRow.mapToItem(drawer, wsRow.width / 2, 2)
        drawer.beginDrag("weather", true)
        drawer.updateDrag(wsPt.x, wsPt.y)
        verify(drawer.dropTarget !== null && drawer.dropTarget.valid)
        drawer.finishDrag()
        waitForRendering(drawer)
        compare(drawer.barDoc.hidden.indexOf("weather"), -1)
        verify(drawer.barDoc.order.start.indexOf("weather") >= 0)
    }

    function test_edge_strip_shows_empty_chip_only_in_edit_mode() {
        var doc = Layouts.sanitize("", "bar")
        var made = Layouts.newChip(doc.order, doc.chips, "end", "bar")
        var strip = createTemporaryObject(stripComponent, testCase, {
            previewMode: false
        })
        verify(strip !== null)
        strip.barDoc = { order: made.order, chips: made.chips, hidden: doc.hidden }
        waitForRendering(strip)

        var chipToken = "@" + made.id
        var placeholder = findChild(strip, "studioStripItem-" + chipToken)
        var removeBadge = findChild(strip, "studioStripRemove-" + chipToken)
        verify(placeholder !== null, "endNodes=" + JSON.stringify(strip.endNodes))
        verify(placeholder.visible, "placeholder.visible=false")
        verify(removeBadge !== null, "removeBadge===null")
        verify(removeBadge.visible, "removeBadge.visible=false")

        strip.previewMode = true
        waitForRendering(strip)
        verify(findChild(strip, "studioStripItem-" + chipToken) === null)
    }

    // --- StudioDockDrawer ---------------------------------------------------

    function test_dock_drawer_controls_magnification_pins_and_busy() {
        var drawer = createTemporaryObject(dockDrawerComponent, testCase)
        verify(drawer !== null)
        waitForRendering(drawer)

        var prefSpy = watch(drawer, "prefChanged")

        // Enable switch
        var enableSwitch = findChild(drawer, "studioDockEnabled")
        clickCenter(enableSwitch)
        compare(prefSpy.count, 1)
        compare(prefSpy.signalArguments[0][0], "dockEnabled")
        compare(prefSpy.signalArguments[0][1], false)

        // Edge click
        var leftEdge = findChild(drawer, "studioDockEdge-left")
        clickCenter(leftEdge)
        compare(prefSpy.count, 2)
        compare(prefSpy.signalArguments[1][0], "dockEdge")
        compare(prefSpy.signalArguments[1][1], "left")

        // Attached / Floating
        var attachedSeg = findChild(drawer, "studioDockAttachedSeg")
        clickSegment(attachedSeg, 1)
        compare(prefSpy.count, 3)
        compare(prefSpy.signalArguments[2][0], "dockAttached")
        compare(prefSpy.signalArguments[2][1], false)

        // Magnification sliders visibility: planet -> both visible
        var rangeSlider = findChild(drawer, "studioDockMagnifyRangeSlider")
        var scaleSlider = findChild(drawer, "studioDockMagnifyScaleSlider")
        var preview = findChild(drawer, "studioDockMagnifyPreview")
        verify(rangeSlider.visible)
        verify(scaleSlider.visible)
        verify(preview.visible)

        // Switch to "none" -> all hidden
        var magSeg = findChild(drawer, "studioDockMagnifySeg")
        clickSegment(magSeg, 0)
        waitForRendering(drawer)
        compare(prefSpy.signalArguments[3][0], "dockMagnify")
        compare(prefSpy.signalArguments[3][1], "none")
        verify(!rangeSlider.visible)
        verify(!scaleSlider.visible)
        verify(!preview.visible)

        // Switch to "individual" -> range hidden, scale + preview visible
        clickSegment(magSeg, 2)
        waitForRendering(drawer)
        compare(prefSpy.signalArguments[4][0], "dockMagnify")
        compare(prefSpy.signalArguments[4][1], "individual")
        verify(!rangeSlider.visible)
        verify(scaleSlider.visible)
        verify(preview.visible)

        // Pinned app reorder & remove
        var pinDown0 = findChild(drawer, "studioDockPinDown-0")
        clickCenter(pinDown0)
        waitForRendering(drawer)
        compare(prefSpy.signalArguments[5][0], "dockPinned")
        var reordered = Dock.parsePinned(prefSpy.signalArguments[5][1])
        compare(reordered.length, 2)
        compare(reordered[0].id, "kitty")
        compare(reordered[1].id, "firefox")

        var pinRemove0 = findChild(drawer, "studioDockPinRemove-0")
        clickCenter(pinRemove0)
        waitForRendering(drawer)
        compare(prefSpy.signalArguments[6][0], "dockPinned")
        var afterRemove = Dock.parsePinned(prefSpy.signalArguments[6][1])
        compare(afterRemove.length, 1)
        compare(afterRemove[0].id, "firefox")

        // Busy overlay
        var busyOverlay = findChild(drawer, "studioDockBusyOverlay")
        verify(!busyOverlay.visible)
        drawer.busy = true
        verify(busyOverlay.visible)
        var countBefore = prefSpy.count
        mouseClick(busyOverlay, busyOverlay.width / 2, busyOverlay.height / 2)
        compare(prefSpy.count, countBefore)
    }
}
