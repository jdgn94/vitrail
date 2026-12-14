import QtQuick
import QtTest
import "../../bar/launcher"
import "../../kit"

// The launcher app right-click context menu: compact app header, M3E segmented
// action rows and the "Open to" workspace batch sub-page.
TestCase {
    id: testCase

    name: "LauncherMenu"
    when: windowShown
    visible: true
    width: 480
    height: 520

    VitrailPalette {
        id: palette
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
            error: palette.error,
            errorForeground: palette.errorForeground
        }, true, "glass", ({}))
    }

    Component {
        id: spyComponent

        SignalSpy {
        }
    }

    Component {
        id: launcherMenuComponent

        LauncherMenu {
            strings: ({
                "dock.menu.openTo": "Open to",
                "dock.menu.workspace": "Workspace"
            })
        }
    }

    function watch(target, signalName) {
        return createTemporaryObject(spyComponent, testCase, { target: target, signalName: signalName })
    }

    function sampleItem() {
        return { id: "firefox.desktop", name: "Firefox", icon: "firefox", exec: "firefox" }
    }

    function sampleRows() {
        return [
            { title: "Open to", glyph: "grid_view", chevron: true, run: { kind: "openTo" } },
            { title: "Pin to favourites", glyph: "keep", run: { kind: "pin", id: "firefox.desktop" } },
            { title: "Pin to dock", glyph: "dock", run: { kind: "dockPin", item: sampleItem() } },
            { title: "Hide from the launcher", glyph: "visibility_off", run: { kind: "hide", id: "firefox.desktop" } }
        ]
    }

    function test_header_and_segmented_rows_m3e_radii() {
        var menu = createTemporaryObject(launcherMenuComponent, testCase, {
            item: sampleItem(),
            rows: sampleRows(),
            selectedIndex: 0
        })
        verify(menu !== null)
        wait(0)

        var header = findChild(menu, "launcherMenuHeader")
        verify(header !== null && header.visible)
        var title = findChild(header, "launcherMenuTitle")
        verify(title !== null)
        compare(title.text, "Firefox")

        var rowTokens = VitrailTokens.desktopEdit.menuRow
        var first = findChild(menu, "launcherMenuRow.0")
        var middle = findChild(menu, "launcherMenuRow.1")
        var last = findChild(menu, "launcherMenuRow.3")
        verify(first !== null && first.visible)
        verify(middle !== null && middle.visible)
        verify(last !== null && last.visible)

        var firstBg = findChild(first, "rowBg")
        var middleBg = findChild(middle, "rowBg")
        var lastBg = findChild(last, "rowBg")
        verify(firstBg !== null && middleBg !== null && lastBg !== null)

        compare(firstBg.topLeftRadius, rowTokens.radiusOuter)
        compare(firstBg.topRightRadius, rowTokens.radiusOuter)
        compare(firstBg.bottomLeftRadius, rowTokens.radiusInner)
        compare(firstBg.bottomRightRadius, rowTokens.radiusInner)

        compare(middleBg.topLeftRadius, rowTokens.radiusInner)
        compare(middleBg.bottomLeftRadius, rowTokens.radiusInner)

        compare(lastBg.topLeftRadius, rowTokens.radiusInner)
        compare(lastBg.bottomLeftRadius, rowTokens.radiusOuter)
        compare(lastBg.bottomRightRadius, rowTokens.radiusOuter)

        var triggerSpy = watch(menu, "rowTriggered")
        mouseClick(middle, middle.width / 2, middle.height / 2)
        compare(triggerSpy.count, 1)
        compare(triggerSpy.signalArguments[0][0].kind, "pin")
    }

    function test_open_to_row_enters_workspaces_batch_for_workspace_2() {
        var menu = createTemporaryObject(launcherMenuComponent, testCase, {
            item: sampleItem(),
            rows: sampleRows(),
            activeWorkspace: 2,
            maxWorkspaces: 40
        })
        verify(menu !== null)
        wait(0)

        var openToRow = findChild(menu, "launcherMenuRow.0")
        verify(openToRow !== null && openToRow.visible)
        var chevron = findChild(openToRow, "rowChevron")
        verify(chevron !== null && chevron.visible)

        mouseClick(openToRow, openToRow.width / 2, openToRow.height / 2)
        compare(menu.page, "workspaces")
        wait(0)

        var rangeLabel = findChild(menu, "launcherMenuBatchRangeLabel")
        verify(rangeLabel !== null)
        compare(rangeLabel.text, "1–10")

        for (var id = 1; id <= 10; id++) {
            var tile = findChild(menu, "launcherMenuWorkspace." + id)
            verify(tile !== null && tile.visible, "missing workspace tile " + id)
            compare(tile.isCurrent, id === 2)
        }
    }

    function test_workspaces_batch_35_picks_workspace_and_returns_on_back() {
        var menu = createTemporaryObject(launcherMenuComponent, testCase, {
            item: sampleItem(),
            rows: sampleRows(),
            page: "workspaces",
            activeWorkspace: 35,
            maxWorkspaces: 40,
            workspaces: [{ id: 32, occupied: true }, { id: 35, occupied: true }]
        })
        verify(menu !== null)
        wait(0)

        var rangeLabel = findChild(menu, "launcherMenuBatchRangeLabel")
        verify(rangeLabel !== null)
        compare(rangeLabel.text, "31–40")

        for (var id = 31; id <= 40; id++) {
            var tile = findChild(menu, "launcherMenuWorkspace." + id)
            verify(tile !== null && tile.visible, "missing workspace tile " + id)
            compare(tile.isCurrent, id === 35)
        }
        compare(findChild(menu, "launcherMenuWorkspace.32").isOccupied, true)

        var pickSpy = watch(menu, "workspacePicked")
        var tile37 = findChild(menu, "launcherMenuWorkspace.37")
        mouseClick(tile37, tile37.width / 2, tile37.height / 2)
        compare(pickSpy.count, 1)
        compare(pickSpy.signalArguments[0][0], 37)

        var backSpy = watch(menu, "backRequested")
        var backRow = findChild(menu, "launcherMenuBack")
        verify(backRow !== null && backRow.visible)
        mouseClick(backRow, backRow.width / 2, backRow.height / 2)
        compare(backSpy.count, 1)
        compare(menu.page, "main")
    }
}
