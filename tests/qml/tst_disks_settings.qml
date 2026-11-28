import QtQuick
import QtTest
import "../../kit"
import "../../shell/pages/elements"

// Settings → Bar → Elements → Disks → "Mount at start": a switch per internal
// drive from the bar's drive file, writing the boot list; typed entries and
// the add field when the file is missing.
TestCase {
    id: testCase

    name: "DisksSettings"
    when: windowShown
    visible: true
    width: 640
    height: 480

    readonly property string file: JSON.stringify({ drives: [
        { name: "/dev/nvme1n1p1", label: "Data", uuid: "aa-bb", fstype: "ext4",
          size: 512 * 1024 * 1024 * 1024, model: "Samsung SSD 980" },
        { name: "/dev/sda1", label: "", uuid: "cc-dd", fstype: "ntfs",
          size: 1024 * 1024 * 1024 * 1024, model: "WDC WD10EZEX" }
    ] })

    VitrailPalette {
        id: theme
    }

    QtObject {
        id: mockPrefs

        property string disksBootMount: "[]"
    }

    Component {
        id: listComponent

        DisksBootList {
            width: 600
            palette: theme
            prefs: mockPrefs
        }
    }

    function initTestCase() {
        VitrailTokens.configure(theme, true, "glass", ({}))
    }

    function init() {
        mockPrefs.disksBootMount = "[]"
    }

    function make(text) {
        var list = createTemporaryObject(listComponent, testCase, { cacheText: text })
        verify(list !== null)
        return list
    }

    // Every descendant with that objectName.
    function descendants(item, name, found) {
        var out = found || []
        for (var i = 0; i < item.children.length; i++) {
            var child = item.children[i]
            if (child.objectName === name)
                out.push(child)
            descendants(child, name, out)
        }
        return out
    }

    function test_each_internal_drive_has_a_switch_with_its_name_and_size() {
        var list = make(testCase.file)
        var rows = descendants(list, "disksBootDrive")
        compare(rows.length, 2)
        compare(rows[0].label, "Data")
        compare(rows[0].description, "512.0 GB · Samsung SSD 980 · ext4 · /dev/nvme1n1p1")
        compare(rows[1].label, "WDC WD10EZEX")
        compare(findChild(list, "disksBootAdd").visible, false)
    }

    function test_a_switch_writes_the_boot_list() {
        var list = make(testCase.file)
        var switches = descendants(list, "disksBootSwitch")
        compare(switches[0].checked, false)
        switches[0].toggled(true)
        compare(mockPrefs.disksBootMount, '["aa-bb"]')
        compare(switches[0].checked, true)
        switches[0].toggled(false)
        compare(mockPrefs.disksBootMount, "[]")
    }

    function test_a_label_typed_before_turns_the_switch_on() {
        mockPrefs.disksBootMount = '["data"]'
        var list = make(testCase.file)
        compare(descendants(list, "disksBootSwitch")[0].checked, true)
        compare(descendants(list, "disksBootEntry").length, 0)
    }

    function test_an_entry_for_no_known_drive_keeps_a_remove_row() {
        mockPrefs.disksBootMount = '["Backup","aa-bb"]'
        var list = make(testCase.file)
        var entries = descendants(list, "disksBootEntry")
        compare(entries.length, 1)
        compare(entries[0].label, "Backup")
        findChild(entries[0], "disksBootRemove").clicked()
        compare(mockPrefs.disksBootMount, '["aa-bb"]')
    }

    function test_no_internal_drive_says_so() {
        var list = make('{"drives":[]}')
        compare(findChild(list, "disksBootNone").visible, true)
        compare(descendants(list, "disksBootDrive").length, 0)
    }

    function test_without_the_drive_file_the_list_is_typed() {
        mockPrefs.disksBootMount = '["Data"]'
        var list = make("")
        compare(descendants(list, "disksBootDrive").length, 0)
        compare(descendants(list, "disksBootEntry").length, 1)
        compare(findChild(list, "disksBootAdd").visible, true)
        compare(findChild(list, "disksBootNone").visible, false)
    }
}
