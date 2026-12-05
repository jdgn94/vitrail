import QtQuick
import QtTest
import "../../bar/kit"
import "../../bar/network"

// The OSD's device row: a name longer than the row is flagged, so the card's
// tooltip can show it whole.
TestCase {
    id: testCase

    name: "DeviceEntry"
    when: windowShown
    visible: true
    width: 320
    height: 160

    Component {
        id: entry

        Entry {
            width: 140
            icon: "headphones"
            title: "HyperX Virtual Surround Sound Analog Stereo"
        }
    }

    function test_a_name_wider_than_the_row_is_elided() {
        var row = createTemporaryObject(entry, testCase)
        verify(row)
        tryVerify(function () { return row.elided })
    }

    function test_a_name_that_fits_is_not_elided() {
        var row = createTemporaryObject(entry, testCase)
        verify(row)
        row.title = "HyperX"
        tryCompare(row, "elided", false)
    }
}
