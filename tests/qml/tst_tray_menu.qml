import QtQuick
import QtTest
import "../../bar/tray/trayMenu.js" as TrayMenuJs

// Pure geometry and label helpers for the M3E system tray context menu.
TestCase {
    name: "TrayMenu"

    function item(visible) {
        return visible === undefined ? { isSeparator: false } : { isSeparator: false, visible: visible }
    }

    function sep() {
        return { isSeparator: true }
    }

    function test_single_group_m3e_corners() {
        var items = [item(), item(), item()]

        var first = TrayMenuJs.rowCorners(items, 0, 14, 4)
        compare(first.top, 14)
        compare(first.bottom, 4)

        var middle = TrayMenuJs.rowCorners(items, 1, 14, 4)
        compare(middle.top, 4)
        compare(middle.bottom, 4)

        var last = TrayMenuJs.rowCorners(items, 2, 14, 4)
        compare(last.top, 4)
        compare(last.bottom, 14)
    }

    function test_separator_splits_into_two_m3e_groups() {
        var items = [item(), item(), sep(), item()]

        var c0 = TrayMenuJs.rowCorners(items, 0, 14, 4)
        compare(c0.top, 14)
        compare(c0.bottom, 4)

        var c1 = TrayMenuJs.rowCorners(items, 1, 14, 4)
        compare(c1.top, 4)
        compare(c1.bottom, 14)

        var c2 = TrayMenuJs.rowCorners(items, 2, 14, 4)
        compare(c2.top, 0)
        compare(c2.bottom, 0)

        var c3 = TrayMenuJs.rowCorners(items, 3, 14, 4)
        compare(c3.top, 14)
        compare(c3.bottom, 14)
    }

    function test_leading_trailing_and_consecutive_separators() {
        var items = [sep(), item(), sep(), sep(), item(), sep()]

        compare(TrayMenuJs.rowCorners(items, 0, 14, 4).top, 0)
        compare(TrayMenuJs.rowCorners(items, 0, 14, 4).bottom, 0)

        var first = TrayMenuJs.rowCorners(items, 1, 14, 4)
        compare(first.top, 14)
        compare(first.bottom, 14)

        compare(TrayMenuJs.rowCorners(items, 2, 14, 4).top, 0)
        compare(TrayMenuJs.rowCorners(items, 3, 14, 4).bottom, 0)

        var second = TrayMenuJs.rowCorners(items, 4, 14, 4)
        compare(second.top, 14)
        compare(second.bottom, 14)

        compare(TrayMenuJs.rowCorners(items, 5, 14, 4).top, 0)
        compare(TrayMenuJs.rowCorners(items, 5, 14, 4).bottom, 0)
    }

    function test_hidden_items_and_empty_bounds() {
        var items = [item(false), item(true), item(false)]

        var hidden = TrayMenuJs.rowCorners(items, 0, 14, 4)
        compare(hidden.top, 0)
        compare(hidden.bottom, 0)

        var solo = TrayMenuJs.rowCorners(items, 1, 14, 4)
        compare(solo.top, 14)
        compare(solo.bottom, 14)

        var oob = TrayMenuJs.rowCorners(items, 9, 14, 4)
        compare(oob.top, 0)
        compare(oob.bottom, 0)
    }

    function test_clean_label_strips_single_mnemonic_underscores() {
        compare(TrayMenuJs.cleanLabel("_Quit"), "Quit")
        compare(TrayMenuJs.cleanLabel("E_xit"), "Exit")
        compare(TrayMenuJs.cleanLabel("A__B"), "A__B")
        compare(TrayMenuJs.cleanLabel(""), "")
        compare(TrayMenuJs.cleanLabel(null), "")
        compare(TrayMenuJs.cleanLabel(undefined), "")
    }
}
