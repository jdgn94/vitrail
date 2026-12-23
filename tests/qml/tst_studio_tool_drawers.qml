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
        "panel.widget.media": "Now playing",
        "dock.widget.media.help": "Show a compact media player inside the dock",
        "dock.widget.position.start": "Start",
        "dock.widget.position.end": "End",
        "dock.pinned": "Pinned apps",
        "media.sliderStyle": "Progress bar style",
        "media.sliderStyle.wave": "Wave",
        "media.sliderStyle.bar": "Bar",
        "media.sliderStyle.bars": "Waveform",
        "media.sliderStyle.dots": "Dots",
        "media.sliderStyle.glow": "Glow",
        "media.sliderStyle.oneui": "Pill",
        "media.idleMode": "When nothing is playing",
        "media.idleMode.show": "Show",
        "media.idleMode.compact": "Compact",
        "media.idleMode.hide": "Hide",
        "media.bgOpacity": "Background opacity",
        "media.adaptiveColors": "Adaptive album colors",
        "media.showArtist": "Show artist name",
        "media.showTime": "Show elapsed & total time",
        "media.showShuffleLoop": "Show shuffle & repeat",
        "media.showAppChip": "Show player chip",
        "media.animateArt": "Animate cover art",
        "media.marquee": "Scroll long titles",
        "netusage.inspector.showInterface": "Show interface & IP",
        "netusage.inspector.showToday": "Show today's totals",
        "netusage.inspector.showVpn": "Show VPN badge",
        "disks.inspector.showRoot": "Show system root",
        "disks.inspector.showUnmounted": "Show unmounted drives",
        "disks.inspector.showActions": "Show quick actions",
        "market.inspector.showSparkline": "Show trend charts",
        "market.inspector.showChange": "Show 24h change",
        "panel.widget.containers": "Containers",
        "containers.inspector.runningOnly": "Running only",
        "containers.inspector.showActions": "Show quick actions",
        "panel.widget.image": "Photo frame",
        "panel.editor.style.rounded": "Rounded",
        "panel.editor.style.polaroid": "Polaroid",
        "panel.editor.style.circle": "Circle",
        "panel.editor.style.squircle": "Squircle",
        "panel.editor.style.cookie": "Scalloped",
        "image.inspector.source": "Photo or folder",
        "image.inspector.sourcePlaceholder": "Click to choose folder…",
        "image.inspector.pickFolderTitle": "Select photo folder",
        "image.inspector.addAnother": "Add another",
        "image.inspector.useWallpaper": "Wallpaper",
        "image.inspector.usePictures": "Pictures",
        "image.inspector.fit": "Fit",
        "image.inspector.fitCover": "Cover",
        "image.inspector.fitContain": "Contain",
        "image.inspector.rotation": "Slideshow interval",
        "image.inspector.rotationOff": "Off",
        "image.inspector.caption": "Caption",
        "image.inspector.captionPlaceholder": "Optional caption",
        "panel.widget.visualizer": "Audio visualizer",
        "panel.editor.style.horizon": "Horizon",
        "visualizer.inspector.placement": "Placement",
        "visualizer.placement.free": "Free",
        "visualizer.placement.bottom": "Bottom edge",
        "visualizer.placement.top": "Top edge",
        "visualizer.placement.left": "Left edge",
        "visualizer.placement.right": "Right edge",
        "visualizer.placement.topBottom": "Top & bottom",
        "visualizer.placement.leftRight": "Left & right",
        "visualizer.placement.allEdges": "All edges",
        "visualizer.inspector.thickness": "Edge height",
        "visualizer.inspector.colorMode": "Color style",
        "visualizer.colorMode.frame": "Border",
        "visualizer.colorMode.theme": "Theme",
        "visualizer.colorMode.gradient": "Spectrum"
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

        // Desktop has toggles, notes, clock, image, modes
        verify(findChild(drawer, "studioWidgetCatalog-toggles") !== null)
        verify(findChild(drawer, "studioWidgetCatalog-notes") !== null)
        verify(findChild(drawer, "studioWidgetCatalog-clock") !== null)
        verify(findChild(drawer, "studioWidgetCatalog-image") !== null)
        verify(findChild(drawer, "studioWidgetCatalog-modes") !== null)

        // Lockscreen drops toggles & modes, keeps notes, clock, image
        drawer.surface = "lockscreen"
        waitForRendering(drawer)
        verify(findChild(drawer, "studioWidgetCatalog-toggles") === null)
        verify(findChild(drawer, "studioWidgetCatalog-modes") === null)
        verify(findChild(drawer, "studioWidgetCatalog-notes") !== null)
        verify(findChild(drawer, "studioWidgetCatalog-clock") !== null)
        verify(findChild(drawer, "studioWidgetCatalog-image") !== null)

        // AOD drops toggles, modes, notes, image; keeps clock & media/weather/resources/pomodoro/timer/calendar
        drawer.surface = "aod"
        waitForRendering(drawer)
        verify(findChild(drawer, "studioWidgetCatalog-toggles") === null)
        verify(findChild(drawer, "studioWidgetCatalog-modes") === null)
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
        var scroller = findChild(drawer, "studioWidgetsScroller")
        verify(scroller !== null)
        scroller.contentY = Math.max(0, scroller.contentHeight - scroller.height)
        waitForRendering(drawer)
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

    function test_widgets_drawer_lockscreen_copy_and_busy() {
        var drawer = createTemporaryObject(widgetsDrawerComponent, testCase, {
            surface: "lockscreen",
            selection: "clock"
        })
        verify(drawer !== null)
        drawer.selectedEntry = drawer.placed[0]
        waitForRendering(drawer)

        var copySpy = watch(drawer, "copyDesktopToLockscreenRequested")

        compare(findChild(drawer, "studioWidgetsLockMirror"), null)
        var copyBtn = findChild(drawer, "studioWidgetsCopyDesktop")
        var inspector = findChild(drawer, "studioWidgetInspector")
        verify(copyBtn.visible)
        verify(inspector.visible)

        clickCenter(copyBtn)
        compare(copySpy.count, 1)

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

        // Gear button emits configureElementRequested (including tray!)
        waitForRendering(drawer)
        drawer.scrollToEntry("clock")
        waitForRendering(drawer)
        var clockGear = findChild(drawer, "studioBarElementGear-clock")
        clickCenter(clockGear)
        compare(configSpy.count, 1)
        compare(configSpy.signalArguments[0][0], "clock")
        var trayGear = findChild(drawer, "studioBarElementGear-tray")
        verify(trayGear !== null && trayGear.visible)
        trayGear.clicked()
        compare(configSpy.count, 2)
        compare(configSpy.signalArguments[1][0], "tray")

        // Options tab
        clickCenter(findChild(subTabs, "tab2"))
        waitForRendering(drawer)
        var trayDirSeg = findChild(drawer, "studioBarTrayExpandSideSeg")
        verify(trayDirSeg !== null && trayDirSeg.visible)
        compare(trayDirSeg.current, "start")
        trayDirSeg.selected("end")
        compare(prefSpy.signalArguments[prefSpy.count - 1][0], "trayExpandSide")
        compare(prefSpy.signalArguments[prefSpy.count - 1][1], "end")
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

        // Pinned app reorder & remove (scroll down past the dock widget cards)
        var scroller = findChild(drawer, "studioDockScroller")
        if (scroller)
            scroller.contentY = Math.max(0, scroller.contentHeight - scroller.height)
        waitForRendering(drawer)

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

    function test_dock_drawer_media_widget_toggle_and_position() {
        var drawer = createTemporaryObject(dockDrawerComponent, testCase)
        verify(drawer !== null)
        waitForRendering(drawer)

        var scroller = findChild(drawer, "studioDockScroller")
        verify(scroller !== null)
        scroller.contentY = Math.max(0, scroller.contentHeight - scroller.height)
        waitForRendering(drawer)

        var prefSpy = watch(drawer, "prefChanged")
        var clockSwitch = findChild(drawer, "studioDockClockSwitch")
        var mediaSwitch = findChild(drawer, "studioDockMediaSwitch")
        var mediaPosSeg = findChild(drawer, "studioDockMediaPosSeg")
        verify(clockSwitch !== null)
        verify(mediaSwitch !== null)
        verify(mediaPosSeg !== null)
        verify(!mediaPosSeg.visible)

        // Enable clock first to verify coexistence
        clickCenter(clockSwitch)
        waitForRendering(drawer)
        compare(prefSpy.count, 1)
        compare(prefSpy.signalArguments[0][0], "dockWidgets")
        var afterClock = Dock.parseWidgets(prefSpy.signalArguments[0][1])
        verify(Dock.hasWidget(afterClock, "clock"))

        // Toggle media widget on -> defaults to "end" and reveals position selector
        scroller.contentY = Math.max(0, scroller.contentHeight - scroller.height)
        waitForRendering(drawer)
        clickCenter(mediaSwitch)
        waitForRendering(drawer)
        compare(prefSpy.count, 2)
        compare(prefSpy.signalArguments[1][0], "dockWidgets")
        var afterEnable = Dock.parseWidgets(prefSpy.signalArguments[1][1])
        verify(Dock.hasWidget(afterEnable, "media"))
        compare(Dock.widgetPosition(afterEnable, "media"), "end")
        verify(Dock.hasWidget(afterEnable, "clock"))
        verify(mediaPosSeg.visible)

        // Move media widget to "start" (segment 0) while preserving clock
        scroller.contentY = Math.max(0, scroller.contentHeight - scroller.height)
        waitForRendering(drawer)
        clickSegment(mediaPosSeg, 0)
        waitForRendering(drawer)
        compare(prefSpy.count, 3)
        compare(prefSpy.signalArguments[2][0], "dockWidgets")
        var afterMove = Dock.parseWidgets(prefSpy.signalArguments[2][1])
        verify(Dock.hasWidget(afterMove, "media"))
        compare(Dock.widgetPosition(afterMove, "media"), "start")
        verify(Dock.hasWidget(afterMove, "clock"))
        compare(Dock.widgetPosition(afterMove, "clock"), "end")

        // Toggle media widget off -> removes media and keeps clock
        clickCenter(mediaSwitch)
        waitForRendering(drawer)
        compare(prefSpy.count, 4)
        compare(prefSpy.signalArguments[3][0], "dockWidgets")
        var afterDisable = Dock.parseWidgets(prefSpy.signalArguments[3][1])
        verify(!Dock.hasWidget(afterDisable, "media"))
        verify(Dock.hasWidget(afterDisable, "clock"))
        verify(!mediaPosSeg.visible)
    }

    function test_widgets_drawer_media_inspector() {
        var mediaEntry = {
            id: "media",
            x: 0.25,
            y: 0.4,
            size: "md",
            scale: 1.0,
            style: "",
            font: "",
            weight: "",
            italic: false,
            sliderStyle: "",
            adaptiveColors: null,
            idleMode: "",
            showShuffleLoop: null,
            showTime: null,
            showAppChip: null,
            showArtist: null,
            animateArt: null,
            marquee: null,
            bgOpacity: -1
        }
        var drawer = createTemporaryObject(widgetsDrawerComponent, testCase, {
            placed: [mediaEntry],
            selection: "media",
            selectedEntry: mediaEntry,
            mediaOptions: ({
                style: "disc",
                sliderStyle: "wave",
                adaptiveColors: false,
                idleMode: "show",
                showShuffleLoop: true,
                showTime: true,
                showAppChip: true,
                showArtist: true,
                animateArt: true,
                marquee: true,
                bgOpacity: 0.85
            })
        })
        verify(drawer !== null)
        waitForRendering(drawer)

        var mediaInspector = findChild(drawer, "studioMediaInspector")
        verify(mediaInspector !== null)
        verify(mediaInspector.visible)

        var sliderSelect = findChild(drawer, "studioMediaSliderSelect")
        var idleSeg = findChild(drawer, "studioMediaIdleSeg")
        var opacitySlider = findChild(drawer, "studioMediaBgOpacitySlider")
        var adaptiveSwitch = findChild(drawer, "studioMediaAdaptiveSwitch")
        var showArtistSwitch = findChild(drawer, "studioMediaShowArtistSwitch")
        var showTimeSwitch = findChild(drawer, "studioMediaShowTimeSwitch")
        var showShuffleSwitch = findChild(drawer, "studioMediaShowShuffleSwitch")
        var showChipSwitch = findChild(drawer, "studioMediaShowAppChipSwitch")
        var animateArtSwitch = findChild(drawer, "studioMediaAnimateArtSwitch")
        var marqueeSwitch = findChild(drawer, "studioMediaMarqueeSwitch")

        verify(sliderSelect !== null && sliderSelect.visible)
        compare(sliderSelect.current, "wave")
        compare(idleSeg.current, "show")
        compare(opacitySlider.value, 85)
        compare(adaptiveSwitch.checked, false)
        compare(showArtistSwitch.checked, true)
        compare(showTimeSwitch.checked, true)
        compare(showShuffleSwitch.checked, true)
        compare(showChipSwitch.checked, true)
        compare(animateArtSwitch.checked, true)
        compare(marqueeSwitch.checked, true)

        var widgetOptSpy = watch(drawer, "setWidgetOption")

        // Idle mode -> "hide" (index 2)
        clickSegment(idleSeg, 2)
        compare(widgetOptSpy.count, 1)
        compare(widgetOptSpy.signalArguments[0][0], "media")
        compare(widgetOptSpy.signalArguments[0][1].idleMode, "hide")

        // Adaptive colors -> true
        clickCenter(adaptiveSwitch)
        compare(widgetOptSpy.count, 2)
        compare(widgetOptSpy.signalArguments[1][0], "media")
        compare(widgetOptSpy.signalArguments[1][1].adaptiveColors, true)

        // Show artist -> false
        clickCenter(showArtistSwitch)
        compare(widgetOptSpy.count, 3)
        compare(widgetOptSpy.signalArguments[2][0], "media")
        compare(widgetOptSpy.signalArguments[2][1].showArtist, false)

        // Show shuffle -> false
        clickCenter(showShuffleSwitch)
        compare(widgetOptSpy.count, 4)
        compare(widgetOptSpy.signalArguments[3][0], "media")
        compare(widgetOptSpy.signalArguments[3][1].showShuffleLoop, false)

        // Slider select emits setWidgetOption
        sliderSelect.selected("oneui")
        compare(widgetOptSpy.count, 5)
        compare(widgetOptSpy.signalArguments[4][0], "media")
        compare(widgetOptSpy.signalArguments[4][1].sliderStyle, "oneui")

        // Opacity slider emits setWidgetOption
        opacitySlider.moved(60)
        compare(widgetOptSpy.count, 6)
        compare(widgetOptSpy.signalArguments[5][0], "media")
        compare(widgetOptSpy.signalArguments[5][1].bgOpacity, 0.6)
    }

    function test_widgets_drawer_notes_inspector() {
        var notesEntry = {
            id: "notes",
            x: 0.25,
            y: 0.4,
            size: "md",
            scale: 1.0,
            style: "sticky",
            font: "",
            weight: "",
            italic: false,
            bgOpacity: 0.85,
            visibleCount: 5,
            showInput: true,
            showCounter: true,
            stickyTone: "warning"
        }
        var drawer = createTemporaryObject(widgetsDrawerComponent, testCase, {
            placed: [notesEntry],
            selection: "notes",
            selectedEntry: notesEntry
        })
        verify(drawer !== null)
        waitForRendering(drawer)

        var notesInspector = findChild(drawer, "studioNotesInspector")
        verify(notesInspector !== null && notesInspector.visible)

        var opacitySlider = findChild(drawer, "studioNotesBgOpacitySlider")
        var countSlider = findChild(drawer, "studioNotesCountSlider")
        var toneSeg = findChild(drawer, "studioNotesToneSeg")
        var showInputSwitch = findChild(drawer, "studioNotesShowInputSwitch")
        var showCounterSwitch = findChild(drawer, "studioNotesShowCounterSwitch")

        verify(opacitySlider !== null && opacitySlider.visible)
        verify(countSlider !== null && countSlider.visible)
        verify(toneSeg !== null && toneSeg.visible)
        verify(showInputSwitch !== null && showInputSwitch.visible)
        verify(showCounterSwitch !== null && showCounterSwitch.visible)
        compare(opacitySlider.value, 85)
        compare(countSlider.value, 5)
        compare(toneSeg.current, "warning")
        compare(showInputSwitch.checked, true)
        compare(showCounterSwitch.checked, true)

        var widgetOptSpy = watch(drawer, "setWidgetOption")

        opacitySlider.moved(70)
        compare(widgetOptSpy.count, 1)
        compare(widgetOptSpy.signalArguments[0][0], "notes")
        compare(widgetOptSpy.signalArguments[0][1].bgOpacity, 0.7)

        countSlider.moved(8)
        compare(widgetOptSpy.count, 2)
        compare(widgetOptSpy.signalArguments[1][0], "notes")
        compare(widgetOptSpy.signalArguments[1][1].visibleCount, 8)

        clickSegment(toneSeg, 1)
        compare(widgetOptSpy.count, 3)
        compare(widgetOptSpy.signalArguments[2][0], "notes")
        compare(widgetOptSpy.signalArguments[2][1].stickyTone, "info")

        clickCenter(showInputSwitch)
        compare(widgetOptSpy.count, 4)
        compare(widgetOptSpy.signalArguments[3][0], "notes")
        compare(widgetOptSpy.signalArguments[3][1].showInput, false)

        clickCenter(showCounterSwitch)
        compare(widgetOptSpy.count, 5)
        compare(widgetOptSpy.signalArguments[4][0], "notes")
        compare(widgetOptSpy.signalArguments[4][1].showCounter, false)
    }

    function test_widgets_drawer_focus_inspector() {
        var timerEntry = {
            id: "timer",
            x: 0.25,
            y: 0.4,
            size: "md",
            scale: 1.0,
            style: "ring",
            font: "",
            weight: "",
            italic: false,
            bgOpacity: 0.8,
            showPhase: true,
            showPresets: true
        }
        var drawer = createTemporaryObject(widgetsDrawerComponent, testCase, {
            placed: [timerEntry],
            selection: "timer",
            selectedEntry: timerEntry
        })
        verify(drawer !== null)
        waitForRendering(drawer)

        var focusInspector = findChild(drawer, "studioFocusInspector")
        verify(focusInspector !== null && focusInspector.visible)

        var opacitySlider = findChild(drawer, "studioFocusBgOpacitySlider")
        var showPhaseSwitch = findChild(drawer, "studioFocusShowPhaseSwitch")
        var showPresetsSwitch = findChild(drawer, "studioFocusShowPresetsSwitch")
        verify(opacitySlider !== null && opacitySlider.visible)
        verify(showPhaseSwitch !== null && showPhaseSwitch.visible)
        verify(showPresetsSwitch !== null && showPresetsSwitch.visible)
        compare(opacitySlider.value, 80)
        compare(showPhaseSwitch.checked, true)
        compare(showPresetsSwitch.checked, true)

        var widgetOptSpy = watch(drawer, "setWidgetOption")

        opacitySlider.moved(65)
        compare(widgetOptSpy.count, 1)
        compare(widgetOptSpy.signalArguments[0][0], "timer")
        compare(widgetOptSpy.signalArguments[0][1].bgOpacity, 0.65)

        clickCenter(showPhaseSwitch)
        compare(widgetOptSpy.count, 2)
        compare(widgetOptSpy.signalArguments[1][0], "timer")
        compare(widgetOptSpy.signalArguments[1][1].showPhase, false)

        clickCenter(showPresetsSwitch)
        compare(widgetOptSpy.count, 3)
        compare(widgetOptSpy.signalArguments[2][0], "timer")
        compare(widgetOptSpy.signalArguments[2][1].showPresets, false)

        // Pomodoro hides showPresets switch
        drawer.selection = "pomodoro"
        drawer.selectedEntry = {
            id: "pomodoro",
            x: 0.5,
            y: 0.4,
            size: "md",
            scale: 1.0,
            style: "card",
            font: "",
            weight: "",
            italic: false,
            bgOpacity: 1.0,
            showPhase: true,
            showPresets: true
        }
        waitForRendering(drawer)
        verify(focusInspector.visible)
        verify(!showPresetsSwitch.visible)
    }

    function test_widgets_drawer_toggles_inspector() {
        var togglesEntry = {
            id: "toggles",
            x: 0.25,
            y: 0.4,
            size: "md",
            scale: 1.0,
            style: "grid",
            font: "",
            weight: "",
            italic: false,
            bgOpacity: 0.75,
            toggleItems: ["wifi", "bluetooth", "mic", "caffeine"],
            columns: 2,
            showLabels: true
        }
        var drawer = createTemporaryObject(widgetsDrawerComponent, testCase, {
            placed: [togglesEntry],
            selection: "toggles",
            selectedEntry: togglesEntry
        })
        verify(drawer !== null)
        waitForRendering(drawer)

        var inspector = findChild(drawer, "studioTogglesInspector")
        verify(inspector !== null && inspector.visible)

        var opacitySlider = findChild(drawer, "studioTogglesBgOpacitySlider")
        var columnsSeg = findChild(drawer, "studioTogglesColumnsSeg")
        var showLabelsSwitch = findChild(drawer, "studioTogglesShowLabelsSwitch")
        var darkChip = findChild(drawer, "studioToggleChip-dark")
        var wifiChip = findChild(drawer, "studioToggleChip-wifi")

        verify(opacitySlider !== null && opacitySlider.visible)
        verify(columnsSeg !== null && columnsSeg.visible)
        verify(showLabelsSwitch !== null && showLabelsSwitch.visible)
        verify(darkChip !== null && darkChip.visible)
        verify(wifiChip !== null && wifiChip.visible)
        compare(opacitySlider.value, 75)
        compare(columnsSeg.current, "2")
        compare(showLabelsSwitch.checked, true)

        var widgetOptSpy = watch(drawer, "setWidgetOption")

        opacitySlider.moved(60)
        compare(widgetOptSpy.count, 1)
        compare(widgetOptSpy.signalArguments[0][0], "toggles")
        compare(widgetOptSpy.signalArguments[0][1].bgOpacity, 0.6)

        clickSegment(columnsSeg, 2)
        compare(widgetOptSpy.count, 2)
        compare(widgetOptSpy.signalArguments[1][0], "toggles")
        compare(widgetOptSpy.signalArguments[1][1].columns, 4)

        clickCenter(showLabelsSwitch)
        compare(widgetOptSpy.count, 3)
        compare(widgetOptSpy.signalArguments[2][0], "toggles")
        compare(widgetOptSpy.signalArguments[2][1].showLabels, false)

        clickCenter(darkChip)
        compare(widgetOptSpy.count, 4)
        compare(widgetOptSpy.signalArguments[3][0], "toggles")
        compare(widgetOptSpy.signalArguments[3][1].toggleItems, ["wifi", "bluetooth", "mic", "caffeine", "dark"])

        clickCenter(wifiChip)
        compare(widgetOptSpy.count, 5)
        compare(widgetOptSpy.signalArguments[4][0], "toggles")
        compare(widgetOptSpy.signalArguments[4][1].toggleItems, ["bluetooth", "mic", "caffeine"])

        // Pill style hides columns & showLabels controls
        drawer.selectedEntry = {
            id: "toggles",
            x: 0.25,
            y: 0.4,
            size: "md",
            scale: 1.0,
            style: "pill",
            font: "",
            weight: "",
            italic: false,
            bgOpacity: 0.75,
            toggleItems: ["wifi", "bluetooth"],
            columns: 2,
            showLabels: true
        }
        waitForRendering(drawer)
        verify(inspector.visible)
        verify(opacitySlider.visible)
        verify(!columnsSeg.visible)
        verify(!showLabelsSwitch.visible)
    }

    function test_widgets_drawer_calendar_inspector() {
        var calEntry = {
            id: "calendar",
            x: 0.25,
            y: 0.4,
            size: "md",
            scale: 1.0,
            style: "month",
            font: "",
            weight: "",
            italic: false,
            bgOpacity: 0.85,
            firstDay: "monday",
            showWeekNumbers: false,
            showEvents: true
        }
        var drawer = createTemporaryObject(widgetsDrawerComponent, testCase, {
            placed: [calEntry],
            selection: "calendar",
            selectedEntry: calEntry
        })
        verify(drawer !== null)
        waitForRendering(drawer)

        var inspector = findChild(drawer, "studioCalendarInspector")
        verify(inspector !== null && inspector.visible)

        var opacitySlider = findChild(drawer, "studioCalendarBgOpacitySlider")
        var firstDaySeg = findChild(drawer, "studioCalendarFirstDaySeg")
        var weekNumSwitch = findChild(drawer, "studioCalendarWeekNumbersSwitch")
        var showEventsSwitch = findChild(drawer, "studioCalendarShowEventsSwitch")
        verify(opacitySlider !== null && opacitySlider.visible)
        verify(firstDaySeg !== null && firstDaySeg.visible)
        verify(weekNumSwitch !== null && weekNumSwitch.visible)
        verify(showEventsSwitch !== null && showEventsSwitch.visible)
        compare(opacitySlider.value, 85)
        compare(firstDaySeg.current, "monday")
        compare(weekNumSwitch.checked, false)
        compare(showEventsSwitch.checked, true)

        var widgetOptSpy = watch(drawer, "setWidgetOption")

        opacitySlider.moved(65)
        compare(widgetOptSpy.count, 1)
        compare(widgetOptSpy.signalArguments[0][0], "calendar")
        compare(widgetOptSpy.signalArguments[0][1].bgOpacity, 0.65)

        clickSegment(firstDaySeg, 1)
        compare(widgetOptSpy.count, 2)
        compare(widgetOptSpy.signalArguments[1][0], "calendar")
        compare(widgetOptSpy.signalArguments[1][1].firstDay, "sunday")

        clickCenter(weekNumSwitch)
        compare(widgetOptSpy.count, 3)
        compare(widgetOptSpy.signalArguments[2][0], "calendar")
        compare(widgetOptSpy.signalArguments[2][1].showWeekNumbers, true)

        clickCenter(showEventsSwitch)
        compare(widgetOptSpy.count, 4)
        compare(widgetOptSpy.signalArguments[3][0], "calendar")
        compare(widgetOptSpy.signalArguments[3][1].showEvents, false)

        // Day style hides week numbers; minimal hides bgOpacity & showEvents
        drawer.selectedEntry = Object.assign({}, calEntry, { style: "day" })
        waitForRendering(drawer)
        verify(opacitySlider.visible)
        verify(!weekNumSwitch.visible)
        verify(showEventsSwitch.visible)

        drawer.selectedEntry = Object.assign({}, calEntry, { style: "minimal" })
        waitForRendering(drawer)
        verify(!opacitySlider.visible)
        verify(weekNumSwitch.visible)
        verify(!showEventsSwitch.visible)
    }

    function test_widgets_drawer_modes_inspector() {
        var modesEntry = {
            id: "modes",
            x: 0.25,
            y: 0.4,
            size: "md",
            scale: 1.0,
            style: "grid",
            font: "",
            weight: "",
            italic: false,
            bgOpacity: 0.85,
            columns: 2,
            showReason: true,
            showCaptions: true
        }
        var drawer = createTemporaryObject(widgetsDrawerComponent, testCase, {
            placed: [modesEntry],
            selection: "modes",
            selectedEntry: modesEntry
        })
        verify(drawer !== null)
        waitForRendering(drawer)

        var inspector = findChild(drawer, "studioModesInspector")
        verify(inspector !== null && inspector.visible)

        var opacitySlider = findChild(drawer, "studioModesBgOpacitySlider")
        var columnsSeg = findChild(drawer, "studioModesColumnsSeg")
        var showReasonSwitch = findChild(drawer, "studioModesShowReasonSwitch")
        var showCaptionsSwitch = findChild(drawer, "studioModesShowCaptionsSwitch")
        verify(opacitySlider !== null && opacitySlider.visible)
        verify(columnsSeg !== null && columnsSeg.visible)
        verify(showReasonSwitch !== null && showReasonSwitch.visible)
        verify(showCaptionsSwitch !== null && showCaptionsSwitch.visible)
        compare(opacitySlider.value, 85)
        compare(columnsSeg.current, "2")
        compare(showReasonSwitch.checked, true)
        compare(showCaptionsSwitch.checked, true)

        var widgetOptSpy = watch(drawer, "setWidgetOption")

        opacitySlider.moved(65)
        compare(widgetOptSpy.count, 1)
        compare(widgetOptSpy.signalArguments[0][0], "modes")
        compare(widgetOptSpy.signalArguments[0][1].bgOpacity, 0.65)

        clickSegment(columnsSeg, 1)
        compare(widgetOptSpy.count, 2)
        compare(widgetOptSpy.signalArguments[1][0], "modes")
        compare(widgetOptSpy.signalArguments[1][1].columns, 3)

        clickCenter(showReasonSwitch)
        compare(widgetOptSpy.count, 3)
        compare(widgetOptSpy.signalArguments[2][0], "modes")
        compare(widgetOptSpy.signalArguments[2][1].showReason, false)

        clickCenter(showCaptionsSwitch)
        compare(widgetOptSpy.count, 4)
        compare(widgetOptSpy.signalArguments[3][0], "modes")
        compare(widgetOptSpy.signalArguments[3][1].showCaptions, false)

        // Pills style hides columns & showCaptions, keeps showReason
        drawer.selectedEntry = Object.assign({}, modesEntry, { style: "pills" })
        waitForRendering(drawer)
        verify(opacitySlider.visible)
        verify(!columnsSeg.visible)
        verify(showReasonSwitch.visible)
        verify(!showCaptionsSwitch.visible)

        // Compact style hides columns, showReason & showCaptions, keeps bgOpacity
        drawer.selectedEntry = Object.assign({}, modesEntry, { style: "compact" })
        waitForRendering(drawer)
        verify(opacitySlider.visible)
        verify(!columnsSeg.visible)
        verify(!showReasonSwitch.visible)
        verify(!showCaptionsSwitch.visible)
    }

    function test_widgets_drawer_greeting_inspector() {
        var greetingEntry = {
            id: "greeting",
            x: 0.25,
            y: 0.4,
            size: "md",
            scale: 1.0,
            style: "combined",
            font: "",
            weight: "",
            italic: false,
            bgOpacity: 0.8,
            displayName: "Juan",
            showSummary: true,
            showStreak: true,
            showWeekDots: true
        }
        var drawer = createTemporaryObject(widgetsDrawerComponent, testCase, {
            placed: [greetingEntry],
            selection: "greeting",
            selectedEntry: greetingEntry
        })
        verify(drawer !== null)
        waitForRendering(drawer)

        var inspector = findChild(drawer, "studioGreetingInspector")
        verify(inspector !== null && inspector.visible)

        var opacitySlider = findChild(drawer, "studioGreetingBgOpacitySlider")
        var nameField = findChild(drawer, "studioGreetingNameField")
        var showSummarySwitch = findChild(drawer, "studioGreetingShowSummarySwitch")
        var showStreakSwitch = findChild(drawer, "studioGreetingShowStreakSwitch")
        var showWeekDotsSwitch = findChild(drawer, "studioGreetingShowWeekDotsSwitch")
        verify(opacitySlider !== null && opacitySlider.visible)
        verify(nameField !== null && nameField.visible)
        verify(showSummarySwitch !== null && showSummarySwitch.visible)
        verify(showStreakSwitch !== null && showStreakSwitch.visible)
        verify(showWeekDotsSwitch !== null && showWeekDotsSwitch.visible)
        compare(nameField.text, "Juan")

        var widgetOptSpy = watch(drawer, "setWidgetOption")

        opacitySlider.moved(60)
        compare(widgetOptSpy.count, 1)
        compare(widgetOptSpy.signalArguments[0][0], "greeting")
        compare(widgetOptSpy.signalArguments[0][1].bgOpacity, 0.6)

        clickCenter(showSummarySwitch)
        compare(widgetOptSpy.count, 2)
        compare(widgetOptSpy.signalArguments[1][0], "greeting")
        compare(widgetOptSpy.signalArguments[1][1].showSummary, false)

        clickCenter(showStreakSwitch)
        compare(widgetOptSpy.count, 3)
        compare(widgetOptSpy.signalArguments[2][0], "greeting")
        compare(widgetOptSpy.signalArguments[2][1].showStreak, false)

        clickCenter(showWeekDotsSwitch)
        compare(widgetOptSpy.count, 4)
        compare(widgetOptSpy.signalArguments[3][0], "greeting")
        compare(widgetOptSpy.signalArguments[3][1].showWeekDots, false)

        // Greeting style hides showWeekDots, keeps showSummary & showStreak
        drawer.selectedEntry = Object.assign({}, greetingEntry, { style: "greeting" })
        waitForRendering(drawer)
        verify(showSummarySwitch.visible)
        verify(showStreakSwitch.visible)
        verify(!showWeekDotsSwitch.visible)

        // Habits style hides showSummary, keeps showStreak & showWeekDots
        drawer.selectedEntry = Object.assign({}, greetingEntry, { style: "habits" })
        waitForRendering(drawer)
        verify(!showSummarySwitch.visible)
        verify(showStreakSwitch.visible)
        verify(showWeekDotsSwitch.visible)
    }

    function test_widgets_drawer_countdown_inspector() {
        var countdownEntry = {
            id: "countdown",
            x: 0.3,
            y: 0.35,
            size: "md",
            scale: 1.0,
            style: "card",
            font: "",
            weight: "",
            italic: false,
            bgOpacity: 0.85,
            showHours: true,
            showProgress: true,
            showDate: true
        }
        var drawer = createTemporaryObject(widgetsDrawerComponent, testCase, {
            placed: [countdownEntry],
            selection: "countdown",
            selectedEntry: countdownEntry
        })
        verify(drawer !== null)
        waitForRendering(drawer)

        var inspector = findChild(drawer, "studioCountdownInspector")
        verify(inspector !== null && inspector.visible)

        var opacitySlider = findChild(drawer, "studioCountdownBgOpacitySlider")
        var showHoursSwitch = findChild(drawer, "studioCountdownShowHoursSwitch")
        var showProgressSwitch = findChild(drawer, "studioCountdownShowProgressSwitch")
        var showDateSwitch = findChild(drawer, "studioCountdownShowDateSwitch")
        verify(opacitySlider !== null && opacitySlider.visible)
        verify(showHoursSwitch !== null && showHoursSwitch.visible)
        verify(showProgressSwitch !== null && showProgressSwitch.visible)
        verify(showDateSwitch !== null && showDateSwitch.visible)

        var widgetOptSpy = watch(drawer, "setWidgetOption")

        opacitySlider.moved(70)
        compare(widgetOptSpy.count, 1)
        compare(widgetOptSpy.signalArguments[0][0], "countdown")
        compare(widgetOptSpy.signalArguments[0][1].bgOpacity, 0.7)

        clickCenter(showHoursSwitch)
        compare(widgetOptSpy.count, 2)
        compare(widgetOptSpy.signalArguments[1][0], "countdown")
        compare(widgetOptSpy.signalArguments[1][1].showHours, false)

        clickCenter(showProgressSwitch)
        compare(widgetOptSpy.count, 3)
        compare(widgetOptSpy.signalArguments[2][0], "countdown")
        compare(widgetOptSpy.signalArguments[2][1].showProgress, false)

        clickCenter(showDateSwitch)
        compare(widgetOptSpy.count, 4)
        compare(widgetOptSpy.signalArguments[3][0], "countdown")
        compare(widgetOptSpy.signalArguments[3][1].showDate, false)
    }

    function test_widgets_drawer_worldclock_inspector() {
        var wcEntry = {
            id: "worldclock",
            x: 0.3,
            y: 0.35,
            size: "md",
            scale: 1.0,
            style: "list",
            font: "",
            weight: "",
            italic: false,
            bgOpacity: 0.85,
            showDifference: true,
            showDayNight: true,
            showSeconds: false
        }
        var drawer = createTemporaryObject(widgetsDrawerComponent, testCase, {
            placed: [wcEntry],
            selection: "worldclock",
            selectedEntry: wcEntry
        })
        verify(drawer !== null)
        waitForRendering(drawer)

        var inspector = findChild(drawer, "studioWorldClockInspector")
        verify(inspector !== null && inspector.visible)

        var opacitySlider = findChild(drawer, "studioWorldClockBgOpacitySlider")
        var showDiffSwitch = findChild(drawer, "studioWorldClockShowDiffSwitch")
        var showDayNightSwitch = findChild(drawer, "studioWorldClockShowDayNightSwitch")
        var showSecondsSwitch = findChild(drawer, "studioWorldClockShowSecondsSwitch")
        verify(opacitySlider !== null && opacitySlider.visible)
        verify(showDiffSwitch !== null && showDiffSwitch.visible)
        verify(showDayNightSwitch !== null && showDayNightSwitch.visible)
        verify(showSecondsSwitch !== null && showSecondsSwitch.visible)

        var widgetOptSpy = watch(drawer, "setWidgetOption")

        opacitySlider.moved(65)
        compare(widgetOptSpy.count, 1)
        compare(widgetOptSpy.signalArguments[0][0], "worldclock")
        compare(widgetOptSpy.signalArguments[0][1].bgOpacity, 0.65)

        clickCenter(showDiffSwitch)
        compare(widgetOptSpy.count, 2)
        compare(widgetOptSpy.signalArguments[1][0], "worldclock")
        compare(widgetOptSpy.signalArguments[1][1].showDifference, false)

        clickCenter(showDayNightSwitch)
        compare(widgetOptSpy.count, 3)
        compare(widgetOptSpy.signalArguments[2][0], "worldclock")
        compare(widgetOptSpy.signalArguments[2][1].showDayNight, false)

        clickCenter(showSecondsSwitch)
        compare(widgetOptSpy.count, 4)
        compare(widgetOptSpy.signalArguments[3][0], "worldclock")
        compare(widgetOptSpy.signalArguments[3][1].showSeconds, true)
    }

    function test_widgets_drawer_weather_inspector() {
        var weatherEntry = {
            id: "weather",
            x: 0.3,
            y: 0.35,
            size: "md",
            scale: 1.0,
            style: "forecast",
            font: "",
            weight: "",
            italic: false,
            bgOpacity: 0.8,
            adaptiveBackdrop: true,
            showDetails: true
        }
        var drawer = createTemporaryObject(widgetsDrawerComponent, testCase, {
            placed: [weatherEntry],
            selection: "weather",
            selectedEntry: weatherEntry
        })
        verify(drawer !== null)
        waitForRendering(drawer)

        var inspector = findChild(drawer, "studioWeatherInspector")
        verify(inspector !== null && inspector.visible)

        var opacitySlider = findChild(drawer, "studioWeatherBgOpacitySlider")
        var adaptiveSwitch = findChild(drawer, "studioWeatherAdaptiveSwitch")
        var showDetailsSwitch = findChild(drawer, "studioWeatherShowDetailsSwitch")
        verify(opacitySlider !== null && opacitySlider.visible)
        verify(adaptiveSwitch !== null && adaptiveSwitch.visible)
        verify(showDetailsSwitch !== null && showDetailsSwitch.visible)
        compare(opacitySlider.value, 80)
        compare(adaptiveSwitch.checked, true)
        compare(showDetailsSwitch.checked, true)

        var widgetOptSpy = watch(drawer, "setWidgetOption")

        opacitySlider.moved(60)
        compare(widgetOptSpy.count, 1)
        compare(widgetOptSpy.signalArguments[0][0], "weather")
        compare(widgetOptSpy.signalArguments[0][1].bgOpacity, 0.6)

        clickCenter(adaptiveSwitch)
        compare(widgetOptSpy.count, 2)
        compare(widgetOptSpy.signalArguments[1][0], "weather")
        compare(widgetOptSpy.signalArguments[1][1].adaptiveBackdrop, false)

        clickCenter(showDetailsSwitch)
        compare(widgetOptSpy.count, 3)
        compare(widgetOptSpy.signalArguments[2][0], "weather")
        compare(widgetOptSpy.signalArguments[2][1].showDetails, false)

        // Pill/hourly hide showDetails; minimal hides all three weather chrome controls
        drawer.selectedEntry = Object.assign({}, weatherEntry, { style: "pill" })
        waitForRendering(drawer)
        verify(opacitySlider.visible)
        verify(adaptiveSwitch.visible)
        verify(!showDetailsSwitch.visible)

        drawer.selectedEntry = Object.assign({}, weatherEntry, { style: "hourly" })
        waitForRendering(drawer)
        verify(opacitySlider.visible)
        verify(adaptiveSwitch.visible)
        verify(!showDetailsSwitch.visible)

        drawer.selectedEntry = Object.assign({}, weatherEntry, { style: "minimal" })
        waitForRendering(drawer)
        verify(!opacitySlider.visible)
        verify(!adaptiveSwitch.visible)
        verify(!showDetailsSwitch.visible)
    }

    function test_widgets_drawer_resources_inspector() {
        var resEntry = {
            id: "resources",
            x: 0.3,
            y: 0.35,
            size: "md",
            scale: 1.0,
            style: "mosaic",
            font: "",
            weight: "",
            italic: false,
            bgOpacity: 0.85,
            resourceMetrics: ["cpu", "memory"],
            showHardware: true
        }
        var drawer = createTemporaryObject(widgetsDrawerComponent, testCase, {
            placed: [resEntry],
            selection: "resources",
            selectedEntry: resEntry
        })
        verify(drawer !== null)
        waitForRendering(drawer)

        var inspector = findChild(drawer, "studioResourcesInspector")
        verify(inspector !== null && inspector.visible)

        var opacitySlider = findChild(drawer, "studioResourcesBgOpacitySlider")
        var showHardwareSwitch = findChild(drawer, "studioResourcesShowHardwareSwitch")
        var cpuChip = findChild(drawer, "studioResourcesMetric-cpu")
        var gpuChip = findChild(drawer, "studioResourcesMetric-gpu")
        var diskChip = findChild(drawer, "studioResourcesMetric-disk")
        verify(opacitySlider !== null && opacitySlider.visible)
        verify(showHardwareSwitch !== null && showHardwareSwitch.visible)
        verify(cpuChip !== null && cpuChip.visible)
        verify(gpuChip !== null && gpuChip.visible)
        verify(diskChip !== null && diskChip.visible)
        compare(opacitySlider.value, 85)
        compare(showHardwareSwitch.checked, true)

        var widgetOptSpy = watch(drawer, "setWidgetOption")

        opacitySlider.moved(65)
        compare(widgetOptSpy.count, 1)
        compare(widgetOptSpy.signalArguments[0][0], "resources")
        compare(widgetOptSpy.signalArguments[0][1].bgOpacity, 0.65)

        // Add gpu metric
        clickCenter(gpuChip)
        compare(widgetOptSpy.count, 2)
        compare(widgetOptSpy.signalArguments[1][0], "resources")
        compare(widgetOptSpy.signalArguments[1][1].resourceMetrics, ["cpu", "memory", "gpu"])

        // Remove cpu when 2 active
        clickCenter(cpuChip)
        compare(widgetOptSpy.count, 3)
        compare(widgetOptSpy.signalArguments[2][1].resourceMetrics, ["memory"])

        // Cannot remove the last remaining metric
        drawer.selectedEntry = Object.assign({}, resEntry, { resourceMetrics: ["cpu"] })
        waitForRendering(drawer)
        clickCenter(cpuChip)
        compare(widgetOptSpy.count, 4)
        compare(widgetOptSpy.signalArguments[3][1].resourceMetrics, ["cpu"])

        // Toggle showHardware
        clickCenter(showHardwareSwitch)
        compare(widgetOptSpy.count, 5)
        compare(widgetOptSpy.signalArguments[4][0], "resources")
        compare(widgetOptSpy.signalArguments[4][1].showHardware, false)

        // Pills style hides showHardware switch
        drawer.selectedEntry = Object.assign({}, resEntry, { style: "pills" })
        waitForRendering(drawer)
        verify(opacitySlider.visible)
        verify(!showHardwareSwitch.visible)
    }

    function test_widgets_drawer_devices_inspector() {
        var devicesEntry = {
            id: "devices",
            x: 0.3,
            y: 0.35,
            size: "md",
            scale: 1.0,
            style: "rings",
            font: "",
            weight: "",
            italic: false,
            bgOpacity: 0.8,
            showMain: true,
            showDetails: true
        }
        var drawer = createTemporaryObject(widgetsDrawerComponent, testCase, {
            placed: [devicesEntry],
            selection: "devices",
            selectedEntry: devicesEntry
        })
        verify(drawer !== null)
        waitForRendering(drawer)

        var inspector = findChild(drawer, "studioDevicesInspector")
        verify(inspector !== null && inspector.visible)

        var opacitySlider = findChild(drawer, "studioDevicesBgOpacitySlider")
        var showMainSwitch = findChild(drawer, "studioDevicesShowMainSwitch")
        var showDetailsSwitch = findChild(drawer, "studioDevicesShowDetailsSwitch")
        verify(opacitySlider !== null && opacitySlider.visible)
        verify(showMainSwitch !== null && showMainSwitch.visible)
        verify(showDetailsSwitch !== null && showDetailsSwitch.visible)
        compare(opacitySlider.value, 80)
        compare(showMainSwitch.checked, true)
        compare(showDetailsSwitch.checked, true)

        var widgetOptSpy = watch(drawer, "setWidgetOption")

        opacitySlider.moved(55)
        compare(widgetOptSpy.count, 1)
        compare(widgetOptSpy.signalArguments[0][0], "devices")
        compare(widgetOptSpy.signalArguments[0][1].bgOpacity, 0.55)

        clickCenter(showMainSwitch)
        compare(widgetOptSpy.count, 2)
        compare(widgetOptSpy.signalArguments[1][0], "devices")
        compare(widgetOptSpy.signalArguments[1][1].showMain, false)

        clickCenter(showDetailsSwitch)
        compare(widgetOptSpy.count, 3)
        compare(widgetOptSpy.signalArguments[2][0], "devices")
        compare(widgetOptSpy.signalArguments[2][1].showDetails, false)

        // Compact style hides showDetails switch
        drawer.selectedEntry = Object.assign({}, devicesEntry, { style: "compact" })
        waitForRendering(drawer)
        verify(opacitySlider.visible)
        verify(showMainSwitch.visible)
        verify(!showDetailsSwitch.visible)
    }

    function test_widgets_drawer_health_inspector() {
        var healthEntry = {
            id: "health",
            x: 0.3,
            y: 0.35,
            size: "md",
            scale: 1.0,
            style: "card",
            font: "",
            weight: "",
            italic: false,
            bgOpacity: 0.75,
            showUpdates: true,
            showUptime: true,
            showProblems: true
        }
        var drawer = createTemporaryObject(widgetsDrawerComponent, testCase, {
            placed: [healthEntry],
            selection: "health",
            selectedEntry: healthEntry
        })
        verify(drawer !== null)
        waitForRendering(drawer)

        var inspector = findChild(drawer, "studioHealthInspector")
        verify(inspector !== null && inspector.visible)

        var opacitySlider = findChild(drawer, "studioHealthBgOpacitySlider")
        var showUpdatesSwitch = findChild(drawer, "studioHealthShowUpdatesSwitch")
        var showUptimeSwitch = findChild(drawer, "studioHealthShowUptimeSwitch")
        var showProblemsSwitch = findChild(drawer, "studioHealthShowProblemsSwitch")
        verify(opacitySlider !== null && opacitySlider.visible)
        verify(showUpdatesSwitch !== null && showUpdatesSwitch.visible)
        verify(showUptimeSwitch !== null && showUptimeSwitch.visible)
        verify(showProblemsSwitch !== null && showProblemsSwitch.visible)
        compare(opacitySlider.value, 75)
        compare(showUpdatesSwitch.checked, true)
        compare(showUptimeSwitch.checked, true)
        compare(showProblemsSwitch.checked, true)

        var widgetOptSpy = watch(drawer, "setWidgetOption")

        opacitySlider.moved(50)
        compare(widgetOptSpy.count, 1)
        compare(widgetOptSpy.signalArguments[0][0], "health")
        compare(widgetOptSpy.signalArguments[0][1].bgOpacity, 0.5)

        clickCenter(showUpdatesSwitch)
        compare(widgetOptSpy.count, 2)
        compare(widgetOptSpy.signalArguments[1][0], "health")
        compare(widgetOptSpy.signalArguments[1][1].showUpdates, false)

        clickCenter(showUptimeSwitch)
        compare(widgetOptSpy.count, 3)
        compare(widgetOptSpy.signalArguments[2][0], "health")
        compare(widgetOptSpy.signalArguments[2][1].showUptime, false)

        clickCenter(showProblemsSwitch)
        compare(widgetOptSpy.count, 4)
        compare(widgetOptSpy.signalArguments[3][0], "health")
        compare(widgetOptSpy.signalArguments[3][1].showProblems, false)

        // Pills and minimal styles hide showProblems switch
        drawer.selectedEntry = Object.assign({}, healthEntry, { style: "pills" })
        waitForRendering(drawer)
        verify(opacitySlider.visible)
        verify(showUpdatesSwitch.visible)
        verify(showUptimeSwitch.visible)
        verify(!showProblemsSwitch.visible)
    }

    function test_widgets_drawer_netusage_inspector() {
        var netEntry = {
            id: "netusage",
            x: 0.3,
            y: 0.35,
            size: "md",
            scale: 1.0,
            style: "graph",
            font: "",
            weight: "",
            italic: false,
            bgOpacity: 0.75,
            showInterface: true,
            showToday: true,
            showVpn: true
        }
        var drawer = createTemporaryObject(widgetsDrawerComponent, testCase, {
            placed: [netEntry],
            selection: "netusage",
            selectedEntry: netEntry
        })
        verify(drawer !== null)
        waitForRendering(drawer)

        var inspector = findChild(drawer, "studioNetUsageInspector")
        verify(inspector !== null && inspector.visible)

        var opacitySlider = findChild(drawer, "studioNetUsageBgOpacitySlider")
        var showIfaceSwitch = findChild(drawer, "studioNetUsageShowIfaceSwitch")
        var showTodaySwitch = findChild(drawer, "studioNetUsageShowTodaySwitch")
        var showVpnSwitch = findChild(drawer, "studioNetUsageShowVpnSwitch")
        verify(opacitySlider !== null && opacitySlider.visible)
        verify(showIfaceSwitch !== null && showIfaceSwitch.visible)
        verify(showTodaySwitch !== null && showTodaySwitch.visible)
        verify(showVpnSwitch !== null && showVpnSwitch.visible)
        compare(opacitySlider.value, 75)
        compare(showIfaceSwitch.checked, true)
        compare(showTodaySwitch.checked, true)
        compare(showVpnSwitch.checked, true)

        var widgetOptSpy = watch(drawer, "setWidgetOption")

        opacitySlider.moved(50)
        compare(widgetOptSpy.count, 1)
        compare(widgetOptSpy.signalArguments[0][0], "netusage")
        compare(widgetOptSpy.signalArguments[0][1].bgOpacity, 0.5)

        clickCenter(showIfaceSwitch)
        compare(widgetOptSpy.count, 2)
        compare(widgetOptSpy.signalArguments[1][0], "netusage")
        compare(widgetOptSpy.signalArguments[1][1].showInterface, false)

        clickCenter(showTodaySwitch)
        compare(widgetOptSpy.count, 3)
        compare(widgetOptSpy.signalArguments[2][0], "netusage")
        compare(widgetOptSpy.signalArguments[2][1].showToday, false)

        clickCenter(showVpnSwitch)
        compare(widgetOptSpy.count, 4)
        compare(widgetOptSpy.signalArguments[3][0], "netusage")
        compare(widgetOptSpy.signalArguments[3][1].showVpn, false)

        // Pill style hides showToday switch
        drawer.selectedEntry = Object.assign({}, netEntry, { style: "pill" })
        waitForRendering(drawer)
        verify(opacitySlider.visible)
        verify(showIfaceSwitch.visible)
        verify(!showTodaySwitch.visible)
        verify(showVpnSwitch.visible)
    }

    function test_widgets_drawer_disks_inspector() {
        var disksEntry = {
            id: "disks",
            x: 0.3,
            y: 0.35,
            size: "md",
            scale: 1.0,
            style: "bars",
            font: "",
            weight: "",
            italic: false,
            bgOpacity: 0.8,
            showRoot: true,
            showUnmounted: true,
            showActions: true
        }
        var drawer = createTemporaryObject(widgetsDrawerComponent, testCase, {
            placed: [disksEntry],
            selection: "disks",
            selectedEntry: disksEntry
        })
        verify(drawer !== null)
        waitForRendering(drawer)

        var inspector = findChild(drawer, "studioDisksInspector")
        verify(inspector !== null && inspector.visible)

        var opacitySlider = findChild(drawer, "studioDisksBgOpacitySlider")
        var showRootSwitch = findChild(drawer, "studioDisksShowRootSwitch")
        var showUnmountedSwitch = findChild(drawer, "studioDisksShowUnmountedSwitch")
        var showActionsSwitch = findChild(drawer, "studioDisksShowActionsSwitch")
        verify(opacitySlider !== null && opacitySlider.visible)
        verify(showRootSwitch !== null && showRootSwitch.visible)
        verify(showUnmountedSwitch !== null && showUnmountedSwitch.visible)
        verify(showActionsSwitch !== null && showActionsSwitch.visible)
        compare(opacitySlider.value, 80)
        compare(showRootSwitch.checked, true)
        compare(showUnmountedSwitch.checked, true)
        compare(showActionsSwitch.checked, true)

        var widgetOptSpy = watch(drawer, "setWidgetOption")

        opacitySlider.moved(50)
        compare(widgetOptSpy.count, 1)
        compare(widgetOptSpy.signalArguments[0][0], "disks")
        compare(widgetOptSpy.signalArguments[0][1].bgOpacity, 0.5)

        clickCenter(showRootSwitch)
        compare(widgetOptSpy.count, 2)
        compare(widgetOptSpy.signalArguments[1][0], "disks")
        compare(widgetOptSpy.signalArguments[1][1].showRoot, false)

        clickCenter(showUnmountedSwitch)
        compare(widgetOptSpy.count, 3)
        compare(widgetOptSpy.signalArguments[2][0], "disks")
        compare(widgetOptSpy.signalArguments[2][1].showUnmounted, false)

        clickCenter(showActionsSwitch)
        compare(widgetOptSpy.count, 4)
        compare(widgetOptSpy.signalArguments[3][0], "disks")
        compare(widgetOptSpy.signalArguments[3][1].showActions, false)

        // Compact style hides showActions switch
        drawer.selectedEntry = Object.assign({}, disksEntry, { style: "compact" })
        waitForRendering(drawer)
        verify(opacitySlider.visible)
        verify(showRootSwitch.visible)
        verify(showUnmountedSwitch.visible)
        verify(!showActionsSwitch.visible)
    }

    function test_widgets_drawer_market_inspector() {
        var marketEntry = {
            id: "market",
            x: 0.3,
            y: 0.35,
            size: "md",
            scale: 1.0,
            style: "list",
            font: "",
            weight: "",
            italic: false,
            bgOpacity: 0.8,
            showSparkline: true,
            showChange: true
        }
        var drawer = createTemporaryObject(widgetsDrawerComponent, testCase, {
            placed: [marketEntry],
            selection: "market",
            selectedEntry: marketEntry
        })
        verify(drawer !== null)
        waitForRendering(drawer)

        var inspector = findChild(drawer, "studioMarketInspector")
        verify(inspector !== null && inspector.visible)

        var opacitySlider = findChild(drawer, "studioMarketBgOpacitySlider")
        var showSparklineSwitch = findChild(drawer, "studioMarketShowSparklineSwitch")
        var showChangeSwitch = findChild(drawer, "studioMarketShowChangeSwitch")
        verify(opacitySlider !== null && opacitySlider.visible)
        verify(showSparklineSwitch !== null && showSparklineSwitch.visible)
        verify(showChangeSwitch !== null && showChangeSwitch.visible)
        compare(opacitySlider.value, 80)
        compare(showSparklineSwitch.checked, true)
        compare(showChangeSwitch.checked, true)

        var widgetOptSpy = watch(drawer, "setWidgetOption")

        opacitySlider.moved(50)
        compare(widgetOptSpy.count, 1)
        compare(widgetOptSpy.signalArguments[0][0], "market")
        compare(widgetOptSpy.signalArguments[0][1].bgOpacity, 0.5)

        clickCenter(showSparklineSwitch)
        compare(widgetOptSpy.count, 2)
        compare(widgetOptSpy.signalArguments[1][0], "market")
        compare(widgetOptSpy.signalArguments[1][1].showSparkline, false)

        clickCenter(showChangeSwitch)
        compare(widgetOptSpy.count, 3)
        compare(widgetOptSpy.signalArguments[2][0], "market")
        compare(widgetOptSpy.signalArguments[2][1].showChange, false)

        // Ticker style hides showSparkline switch
        drawer.selectedEntry = Object.assign({}, marketEntry, { style: "ticker" })
        waitForRendering(drawer)
        verify(opacitySlider.visible)
        verify(!showSparklineSwitch.visible)
        verify(showChangeSwitch.visible)
    }

    function test_widgets_drawer_containers_inspector() {
        var containersEntry = {
            id: "containers",
            x: 0.3,
            y: 0.35,
            size: "md",
            scale: 1.0,
            style: "list",
            font: "",
            weight: "",
            italic: false,
            bgOpacity: 0.8,
            runningOnly: false,
            showActions: true
        }
        var drawer = createTemporaryObject(widgetsDrawerComponent, testCase, {
            placed: [containersEntry],
            selection: "containers",
            selectedEntry: containersEntry
        })
        verify(drawer !== null)
        waitForRendering(drawer)

        var inspector = findChild(drawer, "studioContainersInspector")
        verify(inspector !== null && inspector.visible)

        var opacitySlider = findChild(drawer, "studioContainersBgOpacitySlider")
        var runningOnlySwitch = findChild(drawer, "studioContainersRunningOnlySwitch")
        var showActionsSwitch = findChild(drawer, "studioContainersShowActionsSwitch")
        verify(opacitySlider !== null && opacitySlider.visible)
        verify(runningOnlySwitch !== null && runningOnlySwitch.visible)
        verify(showActionsSwitch !== null && showActionsSwitch.visible)
        compare(opacitySlider.value, 80)
        compare(runningOnlySwitch.checked, false)
        compare(showActionsSwitch.checked, true)

        var widgetOptSpy = watch(drawer, "setWidgetOption")

        opacitySlider.moved(50)
        compare(widgetOptSpy.count, 1)
        compare(widgetOptSpy.signalArguments[0][0], "containers")
        compare(widgetOptSpy.signalArguments[0][1].bgOpacity, 0.5)

        clickCenter(runningOnlySwitch)
        compare(widgetOptSpy.count, 2)
        compare(widgetOptSpy.signalArguments[1][0], "containers")
        compare(widgetOptSpy.signalArguments[1][1].runningOnly, true)

        clickCenter(showActionsSwitch)
        compare(widgetOptSpy.count, 3)
        compare(widgetOptSpy.signalArguments[2][0], "containers")
        compare(widgetOptSpy.signalArguments[2][1].showActions, false)

        // Compact style hides showActions switch
        drawer.selectedEntry = Object.assign({}, containersEntry, { style: "compact" })
        waitForRendering(drawer)
        verify(opacitySlider.visible)
        verify(runningOnlySwitch.visible)
        verify(!showActionsSwitch.visible)
    }

    function test_widgets_drawer_image_inspector() {
        var imageEntry = {
            id: "image",
            x: 0.3,
            y: 0.35,
            size: "md",
            scale: 1.0,
            style: "polaroid",
            font: "",
            weight: "",
            italic: false,
            bgOpacity: 0.8,
            photoPath: "",
            fitMode: "cover",
            rotationSeconds: 0,
            caption: "Alps"
        }
        var drawer = createTemporaryObject(widgetsDrawerComponent, testCase, {
            placed: [imageEntry],
            selection: "image",
            selectedEntry: imageEntry
        })
        verify(drawer !== null)
        waitForRendering(drawer)

        var inspector = findChild(drawer, "studioImageInspector")
        verify(inspector !== null && inspector.visible)

        var pathField = findChild(drawer, "studioImagePathField")
        var clickArea = findChild(drawer, "studioImagePathClickArea")
        var wallBtn = findChild(drawer, "studioImageUseWallpaper")
        var picBtn = findChild(drawer, "studioImageUsePictures")
        var fitSeg = findChild(drawer, "studioImageFitSeg")
        var rotSelect = findChild(drawer, "studioImageRotationSelect")
        var capField = findChild(drawer, "studioImageCaptionField")
        var opacitySlider = findChild(drawer, "studioImageBgOpacitySlider")
        verify(pathField !== null && pathField.visible)
        compare(pathField.readOnly, true)
        compare(pathField.leadingIcon, "folder_open")
        verify(findChild(drawer, "studioImagePickFolderBtn") === null)
        verify(clickArea !== null && clickArea.visible)
        verify(wallBtn !== null && wallBtn.visible)
        verify(picBtn !== null && picBtn.visible)
        verify(fitSeg !== null && fitSeg.visible)
        verify(rotSelect !== null && rotSelect.visible)
        verify(capField !== null && capField.visible)
        verify(opacitySlider !== null && opacitySlider.visible)
        compare(opacitySlider.value, 80)
        compare(rotSelect.options.map(function (o) { return o.key }),
                ["0", "15", "30", "60", "300", "900", "1800", "3600"])

        var widgetOptSpy = watch(drawer, "setWidgetOption")

        picBtn.clicked()
        compare(widgetOptSpy.count, 1)
        compare(widgetOptSpy.signalArguments[0][0], "image")
        compare(widgetOptSpy.signalArguments[0][1].photoPath, "~/Pictures")

        wallBtn.clicked()
        compare(widgetOptSpy.count, 2)
        compare(widgetOptSpy.signalArguments[1][1].photoPath, "")

        fitSeg.selected("contain")
        compare(widgetOptSpy.count, 3)
        compare(widgetOptSpy.signalArguments[2][1].fitMode, "contain")

        rotSelect.selected("300")
        compare(widgetOptSpy.count, 4)
        compare(widgetOptSpy.signalArguments[3][1].rotationSeconds, 300)

        opacitySlider.moved(50)
        compare(widgetOptSpy.count, 5)
        compare(widgetOptSpy.signalArguments[4][1].bgOpacity, 0.5)

        // Circle style hides caption and bgOpacity slider
        drawer.selectedEntry = Object.assign({}, imageEntry, { style: "circle" })
        waitForRendering(drawer)
        verify(pathField.visible)
        verify(fitSeg.visible)
        verify(!capField.visible)
        verify(!opacitySlider.visible)
    }

    function test_widgets_drawer_multi_instance_image_and_folder_picker() {
        var img1 = {
            id: "image", x: 0.2, y: 0.2, size: "md", scale: 1.0, style: "rounded",
            font: "", weight: "", italic: false, bgOpacity: 1.0,
            photoPath: "/tmp/one", fitMode: "cover", rotationSeconds: 30, caption: ""
        }
        var img2 = {
            id: "image-2", x: 0.5, y: 0.4, size: "md", scale: 1.0, style: "polaroid",
            font: "", weight: "", italic: false, bgOpacity: 0.9,
            photoPath: "/tmp/two", fitMode: "contain", rotationSeconds: 15, caption: "Two"
        }
        var drawer = createTemporaryObject(widgetsDrawerComponent, testCase, {
            placed: [img1, img2],
            selection: "image-2",
            selectedEntry: img2
        })
        verify(drawer !== null)
        waitForRendering(drawer)

        // Inspector shows Photo frame 2 and targets "image-2"
        var inspector = findChild(drawer, "studioWidgetInspector")
        verify(inspector !== null && inspector.visible)
        compare(inspector.title, "Photo frame 2")
        var imageInspector = findChild(drawer, "studioImageInspector")
        verify(imageInspector !== null && imageInspector.visible)

        var optSpy = watch(drawer, "setWidgetOption")
        var pickSpy = watch(drawer, "pickImageFolderRequested")
        var addSpy = watch(drawer, "addWidget")
        var selectSpy = watch(drawer, "selectWidget")

        var pathField = findChild(drawer, "studioImagePathField")
        verify(pathField !== null && pathField.visible)
        compare(pathField.readOnly, true)
        compare(findChild(drawer, "studioImagePickFolderBtn"), null)

        var clickArea = findChild(drawer, "studioImagePathClickArea")
        verify(clickArea !== null && clickArea.visible)
        clickCenter(clickArea)
        compare(pickSpy.count, 1)
        compare(pickSpy.signalArguments[0][0], "image-2")
        compare(pickSpy.signalArguments[0][1], "/tmp/two")

        var rotSelect = findChild(drawer, "studioImageRotationSelect")
        rotSelect.selected("900")
        compare(optSpy.count, 1)
        compare(optSpy.signalArguments[0][0], "image-2")
        compare(optSpy.signalArguments[0][1].rotationSeconds, 900)

        // Placed Widgets list shows both instances with numbered suffix
        var scroller = findChild(drawer, "studioWidgetsScroller")
        verify(scroller !== null)
        var placed1 = findChild(drawer, "studioPlacedWidget-image")
        var placed2 = findChild(drawer, "studioPlacedWidget-image-2")
        verify(placed1 !== null && placed1.visible)
        verify(placed2 !== null && placed2.visible)
        var placedPos = placed1.mapToItem(scroller.contentItem, 0, 0)
        scroller.contentY = Math.max(0, Math.min(scroller.contentHeight - scroller.height,
                                                 placedPos.y - scroller.height / 2 + placed1.height / 2))
        waitForRendering(drawer)
        clickCenter(placed1)
        compare(selectSpy.count, 1)
        compare(selectSpy.signalArguments[0][0], "image")

        // Catalog action for "image" remains an Add button while count < MAX_IMAGE_INSTANCES
        var imgAction = findChild(drawer, "studioWidgetCatalogAction-image")
        verify(imgAction !== null && imgAction.visible)
        compare(imgAction.icon, "add")
        compare(imgAction.enabled, true)
        var actionPos = imgAction.mapToItem(scroller.contentItem, 0, 0)
        scroller.contentY = Math.max(0, Math.min(scroller.contentHeight - scroller.height,
                                                 actionPos.y - scroller.height / 2 + imgAction.height / 2))
        waitForRendering(drawer)
        clickCenter(imgAction)
        compare(addSpy.count, 1)
        compare(addSpy.signalArguments[0][0], "image")
    }

    function test_widgets_drawer_visualizer_inspector() {
        var visEntry = {
            id: "visualizer",
            x: 0.0,
            y: 0.75,
            size: "md",
            scale: 1.0,
            w: 1920,
            h: 220,
            style: "bars",
            placement: "free",
            colorMode: "theme",
            font: "",
            weight: "",
            italic: false,
            bgOpacity: 0.8,
            rotation: 45,
            adaptiveTint: true,
            hideOnSilence: true
        }
        var drawer = createTemporaryObject(widgetsDrawerComponent, testCase, {
            placed: [visEntry],
            selection: "visualizer",
            selectedEntry: visEntry
        })
        verify(drawer !== null)
        waitForRendering(drawer)

        var inspector = findChild(drawer, "studioVisualizerInspector")
        verify(inspector !== null && inspector.visible)

        var placementSelect = findChild(drawer, "studioVisualizerPlacementSelect")
        var colorModeSeg = findChild(drawer, "studioVisualizerColorModeSeg")
        var thicknessSlider = findChild(drawer, "studioVisualizerThicknessSlider")
        var rotSlider = findChild(drawer, "studioVisualizerRotationSlider")
        var angle90 = findChild(drawer, "studioVisualizerAngle-90")
        var widthSlider = findChild(drawer, "studioVisualizerWidthSlider")
        var heightSlider = findChild(drawer, "studioVisualizerHeightSlider")
        var opacitySlider = findChild(drawer, "studioVisualizerBgOpacitySlider")
        var adaptiveSwitch = findChild(drawer, "studioVisualizerAdaptiveTintSwitch")
        var silenceSwitch = findChild(drawer, "studioVisualizerHideOnSilenceSwitch")

        verify(placementSelect !== null && placementSelect.visible)
        verify(colorModeSeg !== null && colorModeSeg.visible)
        verify(thicknessSlider !== null && !thicknessSlider.visible)
        verify(rotSlider !== null && rotSlider.visible)
        verify(angle90 !== null && angle90.visible)
        verify(widthSlider !== null && widthSlider.visible)
        verify(heightSlider !== null && heightSlider.visible)
        verify(opacitySlider !== null && opacitySlider.visible)
        verify(adaptiveSwitch !== null && adaptiveSwitch.visible)
        verify(silenceSwitch !== null && silenceSwitch.visible)

        compare(rotSlider.value, 45)
        verify(widthSlider.to >= 1920)
        verify(heightSlider.to >= 1080)
        compare(widthSlider.value, 1920)
        compare(heightSlider.value, 220)
        compare(opacitySlider.value, 80)
        compare(adaptiveSwitch.checked, true)
        compare(silenceSwitch.checked, true)

        var optSpy = watch(drawer, "setWidgetOption")

        angle90.clicked()
        compare(optSpy.count, 1)
        compare(optSpy.signalArguments[0][0], "visualizer")
        compare(optSpy.signalArguments[0][1].rotation, 90)

        rotSlider.moved(180)
        compare(optSpy.count, 2)
        compare(optSpy.signalArguments[1][1].rotation, 180)

        widthSlider.moved(2560)
        compare(optSpy.count, 3)
        compare(optSpy.signalArguments[2][1].w, 2560)

        heightSlider.moved(400)
        compare(optSpy.count, 4)
        compare(optSpy.signalArguments[3][1].h, 400)

        opacitySlider.moved(50)
        compare(optSpy.count, 5)
        compare(optSpy.signalArguments[4][1].bgOpacity, 0.5)

        clickCenter(adaptiveSwitch)
        compare(optSpy.count, 6)
        compare(optSpy.signalArguments[5][1].adaptiveTint, false)

        clickCenter(silenceSwitch)
        compare(optSpy.count, 7)
        compare(optSpy.signalArguments[6][1].hideOnSilence, false)

        compare(colorModeSeg.options.map(function (o) { return o.key }), ["frame", "theme", "gradient"])
        compare(drawer.selectedVisualizerColorMode, "theme")

        // Toggle colorMode to gradient -> hides adaptive tint
        clickSegment(colorModeSeg, 2)
        compare(optSpy.count, 8)
        compare(optSpy.signalArguments[7][1].colorMode, "gradient")

        clickSegment(colorModeSeg, 0)
        compare(optSpy.count, 9)
        compare(optSpy.signalArguments[8][1].colorMode, "frame")

        drawer.selectedEntry = Object.assign({}, visEntry, { placement: "topBottom", colorMode: "", h: 110 })
        waitForRendering(drawer)
        compare(drawer.selectedVisualizerColorMode, "frame")
        verify(adaptiveSwitch.visible)

        drawer.selectedEntry = Object.assign({}, visEntry, { placement: "topBottom", colorMode: "gradient", h: 110 })
        waitForRendering(drawer)
        verify(!rotSlider.visible)
        verify(!widthSlider.visible)
        verify(!heightSlider.visible)
        verify(thicknessSlider.visible)
        compare(thicknessSlider.value, 110)
        verify(!adaptiveSwitch.visible)

        thicknessSlider.moved(160)
        compare(optSpy.count, 10)
        compare(optSpy.signalArguments[9][1].h, 160)
    }

    function test_widgets_drawer_shortcuts_inspector_and_app_picker() {
        var scEntry = {
            id: "shortcuts", x: 0.3, y: 0.3, size: "md", scale: 1.0, style: "grid",
            font: "", weight: "", italic: false, bgOpacity: 1.0, columns: 3, showLabels: true, showTitle: true
        }
        var apps = [
            { id: "firefox.desktop", name: "Firefox", icon: "firefox", iconPath: "image://icon/firefox", subtitle: "Web Browser" },
            { id: "kitty.desktop", name: "Kitty", icon: "kitty", iconPath: "image://icon/kitty", subtitle: "Terminal" }
        ]
        var drawer = createTemporaryObject(widgetsDrawerComponent, testCase, {
            placed: [scEntry],
            selection: "shortcuts",
            selectedEntry: scEntry,
            availableApps: apps
        })
        verify(drawer !== null)
        waitForRendering(drawer)

        var scroller = findChild(drawer, "studioWidgetsScroller")
        var opacitySlider = findChild(drawer, "studioShortcutsBgOpacitySlider")
        verify(scroller !== null && opacitySlider !== null && opacitySlider.visible)
        compare(opacitySlider.value, 100)

        var optSpy = watch(drawer, "setWidgetOption")
        var pickSpy = watch(drawer, "shortcutPickFolderRequested")
        var addSpy = watch(drawer, "shortcutAdded")

        // Tweaking bgOpacity on the SAME selected widget must emit the patch and NOT reset scroll position
        scroller.contentY = 120
        opacitySlider.moved(45)
        compare(optSpy.count, 1)
        compare(optSpy.signalArguments[0][0], "shortcuts")
        compare(optSpy.signalArguments[0][1].bgOpacity, 0.45)
        drawer.selectedEntry = Object.assign({}, scEntry, { bgOpacity: 0.45 })
        waitForRendering(drawer)
        compare(opacitySlider.value, 45)
        compare(opacitySlider.readout, "45%")
        compare(scroller.contentY, 120)

        // Clickable app field opens inline searchable picker and fills name + id + real app icon
        drawer.shortcutDraftKind = "app"
        waitForRendering(drawer)
        var appClick = findChild(drawer, "studioShortcutAppClickArea")
        verify(appClick !== null && appClick.visible)
        appClick.clicked(null)
        waitForRendering(drawer)
        var picker = findChild(drawer, "studioShortcutAppPicker")
        verify(picker !== null && picker.visible)
        drawer.shortcutAppSearch = "fire"
        waitForRendering(drawer)
        var opt = findChild(drawer, "studioShortcutAppOption-firefox.desktop")
        verify(opt !== null)
        drawer.pickShortcutApp(apps[0])
        waitForRendering(drawer)
        compare(drawer.shortcutAppPickerOpen, false)
        compare(drawer.shortcutDraftLabel, "Firefox")
        compare(drawer.shortcutDraftTarget, "firefox.desktop")
        compare(drawer.shortcutDraftIcon, "firefox")

        // Clickable folder field emits shortcutPickFolderRequested directly
        drawer.shortcutDraftKind = "folder"
        waitForRendering(drawer)
        var folderClick = findChild(drawer, "studioShortcutFolderClickArea")
        verify(folderClick !== null && folderClick.visible)
        folderClick.clicked(null)
        compare(pickSpy.count, 1)
        compare(addSpy.count, 0)
    }

    function test_widgets_drawer_unlock_avatar_and_undeletable() {
        var unlockEntry = {
            id: "unlock", x: 0.4, y: 0.34, size: "md", scale: 1.0, style: "spotlight",
            font: "", weight: "", italic: false, bgOpacity: 0.9
        }
        var drawer = createTemporaryObject(widgetsDrawerComponent, testCase, {
            surface: "lockscreen",
            placed: [unlockEntry],
            selection: "unlock",
            selectedEntry: unlockEntry,
            lockscreenShowUser: true,
            lockscreenAvatarPath: "/tmp/custom.png",
            lockscreenAvatarShape: "cookie",
            lockscreenAvatarSize: "lg",
            lockscreenAvatarLayout: "left"
        })
        verify(drawer !== null)
        waitForRendering(drawer)

        var inspector = findChild(drawer, "studioUnlockInspector")
        var deleteBtn = findChild(drawer, "studioWidgetDeleteBtn")
        var avatarPreview = findChild(drawer, "studioUnlockAvatarPreview")
        var shapeSelect = findChild(drawer, "studioUnlockAvatarShapeSelect")
        var sizeSeg = findChild(drawer, "studioUnlockAvatarSizeSeg")
        var layoutSeg = findChild(drawer, "studioUnlockAvatarLayoutSeg")
        var pickBtn = findChild(drawer, "studioUnlockAvatarPickBtn")
        var clearBtn = findChild(drawer, "studioUnlockAvatarClearBtn")
        verify(inspector !== null && inspector.visible)
        verify(deleteBtn !== null && !deleteBtn.visible)
        verify(avatarPreview !== null && avatarPreview.visible)
        compare(shapeSelect.current, "cookie")
        compare(sizeSeg.current, "lg")
        compare(layoutSeg.current, "left")
        verify(clearBtn !== null && clearBtn.visible)

        var prefSpy = watch(drawer, "lockPrefChanged")
        var pickSpy = watch(drawer, "pickUnlockAvatarRequested")

        pickBtn.clicked()
        compare(pickSpy.count, 1)
        compare(pickSpy.signalArguments[0][0], "/tmp/custom.png")

        shapeSelect.selected("hexagon")
        compare(prefSpy.count, 1)
        compare(prefSpy.signalArguments[0][0], "lockscreenAvatarShape")
        compare(prefSpy.signalArguments[0][1], "hexagon")

        sizeSeg.selected("sm")
        compare(prefSpy.count, 2)
        compare(prefSpy.signalArguments[1][0], "lockscreenAvatarSize")
        compare(prefSpy.signalArguments[1][1], "sm")

        layoutSeg.selected("right")
        compare(prefSpy.count, 3)
        compare(prefSpy.signalArguments[2][0], "lockscreenAvatarLayout")
        compare(prefSpy.signalArguments[2][1], "right")

        clearBtn.clicked()
        compare(prefSpy.count, 4)
        compare(prefSpy.signalArguments[3][0], "lockscreenAvatarPath")
        compare(prefSpy.signalArguments[3][1], "")
    }

    function test_widgets_drawer_charging_inspector() {
        var entry = {
            id: "charging", x: 0.5, y: 0.72, size: "md", scale: 1.0, style: "pill",
            font: "", weight: "", italic: false, bgOpacity: 0.8,
            onlyWhenCharging: false, showEta: true
        }
        var drawer = createTemporaryObject(widgetsDrawerComponent, testCase, {
            surface: "lockscreen",
            placed: [entry],
            selection: "charging",
            selectedEntry: entry
        })
        verify(drawer !== null)
        waitForRendering(drawer)

        var inspector = findChild(drawer, "studioChargingInspector")
        var opSlider = findChild(drawer, "studioChargingBgOpacitySlider")
        var onlySwitch = findChild(drawer, "studioChargingOnlyWhenChargingSwitch")
        var etaSwitch = findChild(drawer, "studioChargingShowEtaSwitch")
        verify(inspector !== null && inspector.visible)
        verify(opSlider !== null && opSlider.visible)
        compare(opSlider.value, 80)
        compare(onlySwitch.checked, false)
        compare(etaSwitch.checked, true)

        var optSpy = watch(drawer, "setWidgetOption")
        opSlider.moved(55)
        compare(optSpy.count, 1)
        compare(optSpy.signalArguments[0][0], "charging")
        compare(optSpy.signalArguments[0][1].bgOpacity, 0.55)

        onlySwitch.toggled(true)
        compare(optSpy.count, 2)
        compare(optSpy.signalArguments[1][1].onlyWhenCharging, true)

        etaSwitch.toggled(false)
        compare(optSpy.count, 3)
        compare(optSpy.signalArguments[2][1].showEta, false)
    }

    function test_widgets_drawer_lock_status_inspector() {
        var entry = {
            id: "lockStatus", x: 0.5, y: 0.14, size: "md", scale: 1.0, style: "pills",
            font: "", weight: "", italic: false, bgOpacity: 0.85,
            statusItems: ["caps", "layout", "network", "vpn"], showInactive: false
        }
        var drawer = createTemporaryObject(widgetsDrawerComponent, testCase, {
            surface: "lockscreen",
            placed: [entry],
            selection: "lockStatus",
            selectedEntry: entry
        })
        verify(drawer !== null)
        waitForRendering(drawer)

        var inspector = findChild(drawer, "studioLockStatusInspector")
        var opSlider = findChild(drawer, "studioLockStatusBgOpacitySlider")
        var showInactive = findChild(drawer, "studioLockStatusShowInactiveSwitch")
        var modeChip = findChild(drawer, "studioLockStatusChip-mode")
        var vpnChip = findChild(drawer, "studioLockStatusChip-vpn")
        verify(inspector !== null && inspector.visible)
        verify(opSlider !== null && opSlider.visible)
        compare(opSlider.value, 85)
        verify(modeChip !== null && !modeChip.active)
        verify(vpnChip !== null && vpnChip.active)

        var optSpy = watch(drawer, "setWidgetOption")
        showInactive.toggled(true)
        compare(optSpy.count, 1)
        compare(optSpy.signalArguments[0][1].showInactive, true)

        modeChip.clicked()
        compare(optSpy.count, 2)
        verify(optSpy.signalArguments[1][1].statusItems.indexOf("mode") >= 0)

        vpnChip.clicked()
        compare(optSpy.count, 3)
        compare(optSpy.signalArguments[2][1].statusItems.indexOf("vpn"), -1)
    }

    function test_widgets_drawer_glance_inspector() {
        var entry = {
            id: "glance", x: 0.5, y: 0.22, size: "md", scale: 1.0, style: "inline",
            font: "", weight: "", italic: false, bgOpacity: 0.75,
            showDate: true, showWeather: true, showEvent: true
        }
        var drawer = createTemporaryObject(widgetsDrawerComponent, testCase, {
            surface: "lockscreen",
            placed: [entry],
            selection: "glance",
            selectedEntry: entry
        })
        verify(drawer !== null)
        waitForRendering(drawer)

        var inspector = findChild(drawer, "studioGlanceInspector")
        var opSlider = findChild(drawer, "studioGlanceBgOpacitySlider")
        var dateSwitch = findChild(drawer, "studioGlanceShowDateSwitch")
        var weatherSwitch = findChild(drawer, "studioGlanceShowWeatherSwitch")
        var eventSwitch = findChild(drawer, "studioGlanceShowEventSwitch")
        verify(inspector !== null && inspector.visible)
        verify(opSlider !== null && opSlider.visible)
        compare(opSlider.value, 75)
        compare(dateSwitch.checked, true)
        compare(weatherSwitch.checked, true)
        compare(eventSwitch.checked, true)

        var optSpy = watch(drawer, "setWidgetOption")
        opSlider.moved(50)
        compare(optSpy.signalArguments[0][1].bgOpacity, 0.5)
        dateSwitch.toggled(false)
        compare(optSpy.signalArguments[1][1].showDate, false)
        weatherSwitch.toggled(false)
        compare(optSpy.signalArguments[2][1].showWeather, false)
        eventSwitch.toggled(false)
        compare(optSpy.signalArguments[3][1].showEvent, false)
    }

    function test_widgets_drawer_live_activity_inspector() {
        var entry = {
            id: "liveActivity", x: 0.5, y: 0.28, size: "md", scale: 1.0, style: "pill",
            font: "", weight: "", italic: false, bgOpacity: 0.9,
            showRecording: true, showTimers: true, showDownloads: true
        }
        var drawer = createTemporaryObject(widgetsDrawerComponent, testCase, {
            surface: "lockscreen",
            placed: [entry],
            selection: "liveActivity",
            selectedEntry: entry
        })
        verify(drawer !== null)
        waitForRendering(drawer)

        var inspector = findChild(drawer, "studioLiveActivityInspector")
        var opSlider = findChild(drawer, "studioLiveActivityBgOpacitySlider")
        var recSwitch = findChild(drawer, "studioLiveActivityShowRecordingSwitch")
        var timerSwitch = findChild(drawer, "studioLiveActivityShowTimersSwitch")
        var downSwitch = findChild(drawer, "studioLiveActivityShowDownloadsSwitch")
        verify(inspector !== null && inspector.visible)
        verify(opSlider !== null && opSlider.visible)
        compare(opSlider.value, 90)

        var optSpy = watch(drawer, "setWidgetOption")
        opSlider.moved(60)
        compare(optSpy.signalArguments[0][1].bgOpacity, 0.6)
        recSwitch.toggled(false)
        compare(optSpy.signalArguments[1][1].showRecording, false)
        timerSwitch.toggled(false)
        compare(optSpy.signalArguments[2][1].showTimers, false)
        downSwitch.toggled(false)
        compare(optSpy.signalArguments[3][1].showDownloads, false)
    }

    function test_widgets_drawer_lock_notifications_inspector() {
        var entry = {
            id: "lockNotifications", x: 0.5, y: 0.72, size: "md", scale: 1.0, style: "stack",
            font: "", weight: "", italic: false, bgOpacity: 0.85,
            contentMode: "minimal", importantMode: "full", onlyImportant: false,
            groupByApp: true, maxItems: 3, showBody: true, showDismiss: true
        }
        var drawer = createTemporaryObject(widgetsDrawerComponent, testCase, {
            surface: "lockscreen",
            placed: [entry],
            selection: "lockNotifications",
            selectedEntry: entry
        })
        verify(drawer !== null)
        waitForRendering(drawer)

        var inspector = findChild(drawer, "studioLockNotificationsInspector")
        var impSeg = findChild(drawer, "studioLockNotifImportantModeSeg")
        var contentSeg = findChild(drawer, "studioLockNotifContentModeSeg")
        var maxSlider = findChild(drawer, "studioLockNotifMaxItemsSlider")
        var onlyImp = findChild(drawer, "studioLockNotifOnlyImportantSwitch")
        var groupSw = findChild(drawer, "studioLockNotifGroupByAppSwitch")
        var bodySw = findChild(drawer, "studioLockNotifShowBodySwitch")
        var dismissSw = findChild(drawer, "studioLockNotifShowDismissSwitch")
        verify(inspector !== null && inspector.visible)
        compare(impSeg.current, "full")
        compare(contentSeg.current, "minimal")
        compare(maxSlider.value, 3)

        var optSpy = watch(drawer, "setWidgetOption")
        impSeg.selected("minimal")
        compare(optSpy.signalArguments[0][1].importantMode, "minimal")
        contentSeg.selected("hidden")
        compare(optSpy.signalArguments[1][1].contentMode, "hidden")
        maxSlider.moved(5)
        compare(optSpy.signalArguments[2][1].maxItems, 5)
        onlyImp.toggled(true)
        compare(optSpy.signalArguments[3][1].onlyImportant, true)
        groupSw.toggled(false)
        compare(optSpy.signalArguments[4][1].groupByApp, false)
        bodySw.toggled(false)
        compare(optSpy.signalArguments[5][1].showBody, false)
        dismissSw.toggled(false)
        compare(optSpy.signalArguments[6][1].showDismiss, false)
    }
}
