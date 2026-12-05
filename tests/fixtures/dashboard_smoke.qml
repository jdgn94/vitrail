import Quickshell
import QtQuick
import "bar/dashboard"

// Loaded by tests/qml_smoke.sh inside a real (offscreen) Quickshell process.
// The clock popup's extra tabs load a bar panel the host hands over
// (`panelFor`): the dashboard itself imports no Quickshell, so only this
// process proves the host, the loader and the tab switch agree.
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

    // A stand-in for a bar element's popup body.
    Component {
        id: panel

        Rectangle {
            objectName: "smokeVolume"
            implicitWidth: 300
            implicitHeight: 90
        }
    }

    Item {
        id: host

        width: 600
        height: 600

        property string refreshed: ""

        DashboardPopout {
            anchors.fill: parent
            open: true
            dashboardWidgets: '["volume"]'
            panelFor: function (key) { return key === "volume" ? panel : null }
            refreshFor: function (key) { host.refreshed = key }
        }
    }

    Timer {
        interval: 2000
        running: true

        onTriggered: {
            var page = root.findItem(host, "dashboardPage-volume")
            var body = root.findItem(host, "smokeVolume")
            if (page === null || body === null) {
                console.log("dashboard smoke: the extra popup body did not load")
                Qt.exit(1)
                return
            }
            if (!page.visible) {
                console.log("dashboard smoke: the extra tab did not come up")
                Qt.exit(1)
                return
            }
            if (host.refreshed !== "volume") {
                console.log("dashboard smoke: the tab did not ask for its data")
                Qt.exit(1)
                return
            }
            console.log("dashboard smoke: loaded")
            Qt.quit()
        }
    }
}
