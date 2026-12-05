import Quickshell
import QtQuick
import "bar"
import "bar/desktop"

// Loaded by tests/qml_smoke.sh inside a real (offscreen) Quickshell process.
// The editor's Bar tab draws the bar's preview with the shell's own element
// components (a Loader per element) and the three columns of rows; a component
// the shell cannot resolve leaves the strip empty with only a console warning,
// which the QML unit tests (Qt's engine imports the folders implicitly) cannot
// catch. It also opens the clock and weather settings blocks, so the dialog's
// URL-loaded blocks prove their own imports and fields.
ShellRoot {
    id: root

    function findItem(item, name) {
        if (!item)
            return null
        if (item.objectName === name)
            return item
        var kids = item.children || []
        for (var i = 0; i < kids.length; i++) {
            var found = root.findItem(kids[i], name)
            if (found)
                return found
        }
        return null
    }

    // A stand-in for the shell's widget components.
    Component {
        id: face

        BarElementBase {
            icon: "circle"
        }
    }

    Item {
        id: host

        width: 1280
        height: 800

        DesktopEditMode {
            id: editor

            anchors.fill: parent
            active: true
            tab: "bar"
            strings: ({})
            // The blocks only read while the smoke has no settings file.
            prefs: ({})
            componentFor: function (id) { return face }
            entryVisible: function (entry) { return true }
        }
    }

    Timer {
        interval: 2500
        running: true

        onTriggered: {
            var preview = root.findItem(host, "barPreviewElement-clock")
            var row = root.findItem(host, "editorBarEntry-clock")
            if (preview === null || row === null) {
                console.log("editor smoke: the preview or the rows did not load")
                Qt.exit(1)
                return
            }
            var tab = root.findItem(host, "editorBarTab")
            if (tab === null) {
                console.log("editor smoke: the bar tab did not load")
                Qt.exit(1)
                return
            }
            tab.dialogElement = "clock"
            clockCheck.start()
        }
    }

    Timer {
        id: clockCheck

        interval: 1200

        onTriggered: {
            var drag = root.findItem(host, "dashboardWidgetDrag-calendar")
            var divider = root.findItem(host, "dashboardWidgetDivider")
            if (drag === null || divider === null) {
                console.log("editor smoke: the clock settings did not load")
                Qt.exit(1)
                return
            }
            var tab = root.findItem(host, "editorBarTab")
            tab.dialogElement = "weather"
            weatherCheck.start()
        }
    }

    Timer {
        id: weatherCheck

        interval: 1200

        onTriggered: {
            var search = root.findItem(host, "weatherCitySearch")
            var add = root.findItem(host, "weatherCityAdd")
            if (search === null || add === null) {
                console.log("editor smoke: the weather settings did not load")
                Qt.exit(1)
                return
            }
            console.log("editor smoke: loaded")
            Qt.quit()
        }
    }
}
