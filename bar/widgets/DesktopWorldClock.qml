pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../worldclock/worldclock.js" as WorldClock

// Desktop World Clock widget: displays multiple timezones with DST-aware
// offsets, day/night indicators, relative time differences, and in-widget
// city selection across three styles (list, cards, dials).
Item {
    id: root

    property date now: new Date()
    property string citiesData: ""
    property var zoneOffsets: ({})
    property string clockFormat: "24h"
    property bool clockAmPm: true
    property var strings: ({})
    property string size: "md"
    property string variant: ""
    property real bgOpacity: 1.0
    property bool showDifference: true
    property bool showDayNight: true
    property bool showSeconds: false
    property bool interactive: true
    property bool previewSample: false
    property string fontFamily: ""
    property string fontWeight: ""
    property bool italic: false

    signal cityAdded(string tz, string label)
    signal cityRemoved(string tz)

    property string viewState: "display" // "display" | "picker"
    property string searchQuery: ""

    readonly property string effectiveStyle: (root.variant === "cards" || root.variant === "dials")
                                           ? root.variant : "list"
    readonly property var parsedCities: WorldClock.parseCities(root.citiesData)
    readonly property var cities: (root.previewSample && root.parsedCities.length === 0)
                                    ? WorldClock.DEFAULT_CITIES : root.parsedCities
    readonly property var filteredCatalog: WorldClock.filterCatalog(root.searchQuery, root.cities)
    readonly property real pad: root.size === "sm" ? VitrailTokens.gap("sm")
                              : (root.size === "lg" ? VitrailTokens.gap("lg") : VitrailTokens.gap("md"))
    readonly property real clampedBgOpacity: Math.max(0, Math.min(1, root.bgOpacity))
    readonly property real dialDiameter: root.size === "sm" ? 54 : (root.size === "lg" ? 72 : 62)

    implicitWidth: root.effectiveStyle === "list" ? 320 : 340
    implicitHeight: root.viewState === "picker"
                  ? (pickerView.implicitHeight + 2 * root.pad)
                  : (displayView.implicitHeight + 2 * root.pad)

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    function openPicker() {
        root.searchQuery = ""
        searchField.text = ""
        root.viewState = "picker"
        Qt.callLater(function () { searchField.forceActiveFocus() })
    }

    function closePicker() {
        root.searchQuery = ""
        searchField.text = ""
        root.viewState = "display"
    }

    function pickCity(tz, label) {
        root.cityAdded(tz, label)
        root.closePicker()
    }

    function subtitleFor(ct) {
        var dayText = WorldClock.formatDayDelta(ct.dayDelta, root.t)
        if (!root.showDifference)
            return dayText
        return dayText + " · " + WorldClock.formatDiff(ct.diffMinutes, root.t)
    }

    // Shared surface background across display and picker views.
    Rectangle {
        id: cardBg

        anchors.fill: parent
        radius: VitrailTokens.radius
        opacity: root.viewState !== "display" ? Math.max(root.clampedBgOpacity, 0.92) : root.clampedBgOpacity
        color: VitrailTokens.color("surface", "#1d2024")
        border.width: opacity > 0.05 ? 1 : 0
        border.color: VitrailTokens.solid("foreground", 0.14)

        Behavior on opacity {
            NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
        }
    }

    Item {
        id: viewport

        anchors.fill: parent
        clip: true

        // --- Display stage (list, cards, dials) ------------------------------
        Item {
            id: displayStage

            width: viewport.width
            height: viewport.height
            x: root.viewState === "display" ? 0 : -18
            opacity: root.viewState === "display" ? 1 : 0
            visible: opacity > 0.01
            enabled: root.viewState === "display"

            Behavior on opacity {
                NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
            }
            Behavior on x {
                NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
            }

            ColumnLayout {
                id: displayView

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: root.pad
                spacing: VitrailTokens.gap("sm")

                // Shared header row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: VitrailTokens.gap("sm")

                    Rectangle {
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: 28
                        implicitHeight: 28
                        radius: 14
                        color: Qt.alpha(VitrailTokens.color("primary", "#a8c7fa"), 0.18)

                        VitrailIcon {
                            anchors.centerIn: parent
                            pixelSize: 16
                            container: false
                            icon: "public"
                            color: VitrailTokens.color("primary", "#a8c7fa")
                        }
                    }

                    VitrailText {
                        Layout.fillWidth: true
                        variant: "body"
                        family: root.fontFamily
                        fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                        italic: root.italic
                        elide: Text.ElideRight
                        text: root.t("panel.widget.worldclock")
                    }

                    VitrailButton {
                        objectName: "worldClockAddOpen"
                        visible: root.interactive && root.cities.length < WorldClock.MAX_CITIES
                        variant: "tonal"
                        tone: "primary"
                        size: "sm"
                        icon: "add"
                        onClicked: root.openPicker()
                    }
                }

                // Empty state
                RowLayout {
                    objectName: "worldClockEmpty"
                    Layout.fillWidth: true
                    visible: root.cities.length === 0
                    spacing: VitrailTokens.gap("sm")

                    VitrailIcon {
                        pixelSize: 18
                        container: false
                        icon: "public"
                        color: VitrailTokens.color("muted", "#9aa0a6")
                    }

                    VitrailText {
                        Layout.fillWidth: true
                        variant: "label"
                        family: root.fontFamily
                        fontWeight: root.fontWeight
                        italic: root.italic
                        color: VitrailTokens.color("muted", "#9aa0a6")
                        text: root.t("worldclock.empty")
                    }
                }

                // 1. List style
                ColumnLayout {
                    id: listContainer

                    objectName: "desktopWorldClockList"
                    Layout.fillWidth: true
                    visible: root.effectiveStyle === "list" && root.cities.length > 0
                    spacing: VitrailTokens.gap("xs")

                    Repeater {
                        model: root.effectiveStyle === "list" ? root.cities : []

                        delegate: Rectangle {
                            id: cityRow

                            required property var modelData
                            readonly property int tzOffset: WorldClock.offsetOf(cityRow.modelData.tz, root.zoneOffsets)
                            readonly property var ct: WorldClock.cityTime(root.now, cityRow.tzOffset)

                            objectName: "worldClockRow-" + cityRow.modelData.tz
                            Layout.fillWidth: true
                            implicitHeight: rowLayout.implicitHeight + 2 * VitrailTokens.gap("xs")
                            radius: Math.max(8, Math.round(VitrailTokens.radius * 0.7))
                            color: rowHover.hovered
                                   ? Qt.alpha(VitrailTokens.color("primary", "#a8c7fa"), 0.10)
                                   : VitrailTokens.solid("foreground", 0.04)

                            HoverHandler {
                                id: rowHover
                                enabled: root.interactive
                            }

                            RowLayout {
                                id: rowLayout

                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.leftMargin: VitrailTokens.gap("sm")
                                anchors.rightMargin: VitrailTokens.gap("xs")
                                spacing: VitrailTokens.gap("sm")

                                Rectangle {
                                    visible: root.showDayNight
                                    Layout.alignment: Qt.AlignVCenter
                                    implicitWidth: 28
                                    implicitHeight: 28
                                    radius: 14
                                    color: cityRow.ct.isDay
                                           ? Qt.alpha(VitrailTokens.color("warning", "#e8a23d"), 0.18)
                                           : Qt.alpha(VitrailTokens.color("info", "#a6c8ff"), 0.16)

                                    VitrailIcon {
                                        anchors.centerIn: parent
                                        pixelSize: 15
                                        container: false
                                        icon: cityRow.ct.icon
                                        color: cityRow.ct.isDay
                                               ? VitrailTokens.color("warning", "#e8a23d")
                                               : VitrailTokens.color("info", "#a6c8ff")
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    VitrailText {
                                        Layout.fillWidth: true
                                        variant: root.size === "lg" ? "subtitle" : "body"
                                        family: root.fontFamily
                                        fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                        italic: root.italic
                                        elide: Text.ElideRight
                                        text: cityRow.modelData.label
                                    }

                                    VitrailText {
                                        objectName: "worldClockSub-" + cityRow.modelData.tz
                                        Layout.fillWidth: true
                                        variant: "label"
                                        family: root.fontFamily
                                        fontWeight: root.fontWeight
                                        italic: root.italic
                                        color: VitrailTokens.color("muted", "#9aa0a6")
                                        elide: Text.ElideRight
                                        text: root.subtitleFor(cityRow.ct)
                                    }
                                }

                                VitrailText {
                                    objectName: "worldClockTime-" + cityRow.modelData.tz
                                    Layout.alignment: Qt.AlignVCenter
                                    variant: root.size === "sm" ? "subtitle" : "title"
                                    family: root.fontFamily
                                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                    italic: root.italic
                                    font.features: ({ "tnum": 1 })
                                    color: VitrailTokens.color("primary", "#a8c7fa")
                                    text: WorldClock.formatTime(cityRow.ct, root.clockFormat, root.clockAmPm, root.showSeconds)
                                }

                                VitrailButton {
                                    objectName: root.effectiveStyle === "list"
                                                ? ("worldClockRemove-" + cityRow.modelData.tz) : ""
                                    visible: root.interactive && rowHover.hovered
                                    variant: "plain"
                                    tone: "secondary"
                                    size: "sm"
                                    icon: "close"
                                    onClicked: root.cityRemoved(cityRow.modelData.tz)
                                }
                            }
                        }
                    }
                }

                // 2. Cards style
                GridLayout {
                    id: cardsContainer

                    objectName: "desktopWorldClockCards"
                    Layout.fillWidth: true
                    visible: root.effectiveStyle === "cards" && root.cities.length > 0
                    columns: 2
                    columnSpacing: VitrailTokens.gap("xs")
                    rowSpacing: VitrailTokens.gap("xs")

                    Repeater {
                        model: root.effectiveStyle === "cards" ? root.cities : []

                        delegate: Rectangle {
                            id: cityCard

                            required property var modelData
                            readonly property int tzOffset: WorldClock.offsetOf(cityCard.modelData.tz, root.zoneOffsets)
                            readonly property var ct: WorldClock.cityTime(root.now, cityCard.tzOffset)

                            objectName: "worldClockCard-" + cityCard.modelData.tz
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            Layout.preferredWidth: 1
                            implicitHeight: cardInner.implicitHeight + 2 * VitrailTokens.gap("sm")
                            radius: Math.max(8, Math.round(VitrailTokens.radius * 0.75))
                            color: cardHover.hovered
                                   ? Qt.alpha(VitrailTokens.color("primary", "#a8c7fa"), 0.14)
                                   : Qt.alpha(VitrailTokens.color("primary", "#a8c7fa"), 0.08)
                            border.width: 1
                            border.color: Qt.alpha(VitrailTokens.color("primary", "#a8c7fa"), 0.18)

                            HoverHandler {
                                id: cardHover
                                enabled: root.interactive
                            }

                            ColumnLayout {
                                id: cardInner

                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: VitrailTokens.gap("sm")
                                spacing: VitrailTokens.gap("xs")

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: VitrailTokens.gap("xs")

                                    VitrailText {
                                        Layout.fillWidth: true
                                        variant: "body"
                                        family: root.fontFamily
                                        fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                        italic: root.italic
                                        elide: Text.ElideRight
                                        text: cityCard.modelData.label
                                    }

                                    Rectangle {
                                        visible: root.showDayNight
                                        Layout.alignment: Qt.AlignVCenter
                                        implicitWidth: 22
                                        implicitHeight: 22
                                        radius: 11
                                        color: cityCard.ct.isDay
                                               ? Qt.alpha(VitrailTokens.color("warning", "#e8a23d"), 0.18)
                                               : Qt.alpha(VitrailTokens.color("info", "#a6c8ff"), 0.16)

                                        VitrailIcon {
                                            anchors.centerIn: parent
                                            pixelSize: 13
                                            container: false
                                            icon: cityCard.ct.icon
                                            color: cityCard.ct.isDay
                                                   ? VitrailTokens.color("warning", "#e8a23d")
                                                   : VitrailTokens.color("info", "#a6c8ff")
                                        }
                                    }

                                    VitrailButton {
                                        objectName: root.effectiveStyle === "cards"
                                                    ? ("worldClockRemove-" + cityCard.modelData.tz) : ""
                                        visible: root.interactive && cardHover.hovered
                                        variant: "plain"
                                        tone: "secondary"
                                        size: "sm"
                                        icon: "close"
                                        onClicked: root.cityRemoved(cityCard.modelData.tz)
                                    }
                                }

                                VitrailText {
                                    objectName: "worldClockCardTime-" + cityCard.modelData.tz
                                    Layout.fillWidth: true
                                    variant: root.size === "lg" ? "title" : "subtitle"
                                    family: root.fontFamily
                                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                    italic: root.italic
                                    font.features: ({ "tnum": 1 })
                                    color: VitrailTokens.color("primary", "#a8c7fa")
                                    elide: Text.ElideRight
                                    text: WorldClock.formatTime(cityCard.ct, root.clockFormat, root.clockAmPm, root.showSeconds)
                                }

                                VitrailText {
                                    Layout.fillWidth: true
                                    visible: root.showDifference
                                    variant: "label"
                                    family: root.fontFamily
                                    fontWeight: root.fontWeight
                                    italic: root.italic
                                    color: VitrailTokens.color("muted", "#9aa0a6")
                                    elide: Text.ElideRight
                                    text: root.subtitleFor(cityCard.ct)
                                }
                            }
                        }
                    }
                }

                // 3. Dials style
                GridLayout {
                    id: dialsContainer

                    objectName: "desktopWorldClockDials"
                    Layout.fillWidth: true
                    visible: root.effectiveStyle === "dials" && root.cities.length > 0
                    columns: root.cities.length === 3 ? 3 : 2
                    columnSpacing: VitrailTokens.gap("xs")
                    rowSpacing: VitrailTokens.gap("xs")

                    Repeater {
                        model: root.effectiveStyle === "dials" ? root.cities : []

                        delegate: Rectangle {
                            id: dialTile

                            required property var modelData
                            readonly property int tzOffset: WorldClock.offsetOf(dialTile.modelData.tz, root.zoneOffsets)
                            readonly property var ct: WorldClock.cityTime(root.now, dialTile.tzOffset)
                            readonly property real d: root.dialDiameter
                            readonly property real c: d / 2
                            readonly property real hourLen: Math.round(d * 0.27)
                            readonly property real minLen: Math.round(d * 0.38)
                            readonly property real secLen: Math.round(d * 0.42)

                            objectName: "worldClockDial-" + dialTile.modelData.tz
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            Layout.preferredWidth: 1
                            implicitHeight: dialInner.implicitHeight + 2 * VitrailTokens.gap("sm")
                            radius: Math.max(8, Math.round(VitrailTokens.radius * 0.75))
                            color: dialHover.hovered
                                   ? Qt.alpha(VitrailTokens.color("primary", "#a8c7fa"), 0.12)
                                   : VitrailTokens.solid("foreground", 0.04)

                            HoverHandler {
                                id: dialHover
                                enabled: root.interactive
                            }

                            VitrailButton {
                                objectName: root.effectiveStyle === "dials"
                                            ? ("worldClockRemove-" + dialTile.modelData.tz) : ""
                                anchors.top: parent.top
                                anchors.right: parent.right
                                anchors.margins: 2
                                z: 2
                                visible: root.interactive && dialHover.hovered
                                variant: "plain"
                                tone: "secondary"
                                size: "sm"
                                icon: "close"
                                onClicked: root.cityRemoved(dialTile.modelData.tz)
                            }

                            ColumnLayout {
                                id: dialInner

                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: VitrailTokens.gap("sm")
                                spacing: VitrailTokens.gap("xs")

                                // Analog clock dial
                                Rectangle {
                                    Layout.alignment: Qt.AlignHCenter
                                    implicitWidth: dialTile.d
                                    implicitHeight: dialTile.d
                                    radius: dialTile.c
                                    color: root.showDayNight
                                           ? (dialTile.ct.isDay
                                              ? Qt.alpha(VitrailTokens.color("warning", "#e8a23d"), 0.14)
                                              : Qt.alpha(VitrailTokens.color("info", "#a6c8ff"), 0.12))
                                           : Qt.alpha(VitrailTokens.color("primary", "#a8c7fa"), 0.10)
                                    border.width: 1
                                    border.color: root.showDayNight
                                                  ? (dialTile.ct.isDay
                                                     ? Qt.alpha(VitrailTokens.color("warning", "#e8a23d"), 0.35)
                                                     : Qt.alpha(VitrailTokens.color("info", "#a6c8ff"), 0.32))
                                                  : Qt.alpha(VitrailTokens.color("primary", "#a8c7fa"), 0.28)

                                    // 4 cardinal ticks (12, 3, 6, 9)
                                    Rectangle {
                                        x: dialTile.c - width / 2
                                        y: 4
                                        width: 2
                                        height: 4
                                        radius: 1
                                        color: VitrailTokens.color("muted", "#9aa0a6")
                                    }
                                    Rectangle {
                                        x: dialTile.c - width / 2
                                        y: dialTile.d - height - 4
                                        width: 2
                                        height: 4
                                        radius: 1
                                        color: VitrailTokens.color("muted", "#9aa0a6")
                                    }
                                    Rectangle {
                                        x: dialTile.d - width - 4
                                        y: dialTile.c - height / 2
                                        width: 4
                                        height: 2
                                        radius: 1
                                        color: VitrailTokens.color("muted", "#9aa0a6")
                                    }
                                    Rectangle {
                                        x: 4
                                        y: dialTile.c - height / 2
                                        width: 4
                                        height: 2
                                        radius: 1
                                        color: VitrailTokens.color("muted", "#9aa0a6")
                                    }

                                    // Hour hand
                                    Rectangle {
                                        objectName: "worldClockHourHand-" + dialTile.modelData.tz
                                        x: dialTile.c - width / 2
                                        y: dialTile.c - dialTile.hourLen
                                        width: 3
                                        height: dialTile.hourLen
                                        radius: 1.5
                                        color: VitrailTokens.color("foreground", "#e2e2e9")
                                        transform: Rotation {
                                            origin.x: 1.5
                                            origin.y: dialTile.hourLen
                                            angle: ((dialTile.ct.hours % 12) + dialTile.ct.minutes / 60) * 30
                                        }
                                    }

                                    // Minute hand
                                    Rectangle {
                                        objectName: "worldClockMinuteHand-" + dialTile.modelData.tz
                                        x: dialTile.c - width / 2
                                        y: dialTile.c - dialTile.minLen
                                        width: 2
                                        height: dialTile.minLen
                                        radius: 1
                                        color: VitrailTokens.color("primary", "#a8c7fa")
                                        transform: Rotation {
                                            origin.x: 1
                                            origin.y: dialTile.minLen
                                            angle: dialTile.ct.minutes * 6
                                        }
                                    }

                                    // Optional second hand
                                    Rectangle {
                                        objectName: "worldClockSecondHand-" + dialTile.modelData.tz
                                        visible: root.showSeconds
                                        x: dialTile.c - width / 2
                                        y: dialTile.c - dialTile.secLen
                                        width: 1
                                        height: dialTile.secLen
                                        color: root.showDayNight && dialTile.ct.isDay
                                               ? VitrailTokens.color("warning", "#e8a23d")
                                               : VitrailTokens.color("info", "#a6c8ff")
                                        transform: Rotation {
                                            origin.x: 0.5
                                            origin.y: dialTile.secLen
                                            angle: dialTile.ct.seconds * 6
                                        }
                                    }

                                    // Center pin
                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 5
                                        height: 5
                                        radius: 2.5
                                        color: VitrailTokens.color("primary", "#a8c7fa")
                                    }
                                }

                                VitrailText {
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    variant: "body"
                                    family: root.fontFamily
                                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                    italic: root.italic
                                    elide: Text.ElideRight
                                    text: dialTile.modelData.label
                                }

                                VitrailText {
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    variant: "label"
                                    family: root.fontFamily
                                    fontWeight: root.fontWeight
                                    italic: root.italic
                                    font.features: ({ "tnum": 1 })
                                    color: VitrailTokens.color("muted", "#9aa0a6")
                                    elide: Text.ElideRight
                                    text: WorldClock.formatTime(dialTile.ct, root.clockFormat, root.clockAmPm, root.showSeconds)
                                          + (root.showDifference
                                             ? " · " + WorldClock.formatDiff(dialTile.ct.diffMinutes, root.t)
                                             : "")
                                }
                            }
                        }
                    }
                }
            }
        }

        // --- Picker stage ----------------------------------------------------
        Item {
            id: pickerStage

            objectName: "worldClockPicker"
            width: viewport.width
            height: viewport.height
            x: root.viewState === "picker" ? 0 : 18
            opacity: root.viewState === "picker" ? 1 : 0
            visible: opacity > 0.01
            enabled: root.viewState === "picker"

            onVisibleChanged: {
                if (visible && root.viewState === "picker")
                    Qt.callLater(function () { searchField.forceActiveFocus() })
            }

            Behavior on opacity {
                NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
            }
            Behavior on x {
                NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
            }

            ColumnLayout {
                id: pickerView

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: root.pad
                spacing: VitrailTokens.gap("sm")

                // Picker header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: VitrailTokens.gap("xs")

                    VitrailButton {
                        objectName: "worldClockPickerBack"
                        variant: "plain"
                        tone: "secondary"
                        size: "sm"
                        icon: "arrow_back"
                        onClicked: root.closePicker()
                    }

                    VitrailText {
                        Layout.fillWidth: true
                        variant: "body"
                        family: root.fontFamily
                        fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                        italic: root.italic
                        elide: Text.ElideRight
                        text: root.t("worldclock.addCity")
                    }
                }

                // Unmanaged search field (no reactive text binding)
                VitrailField {
                    id: searchField

                    objectName: "worldClockSearchField"
                    Layout.fillWidth: true
                    size: "sm"
                    leadingIcon: "search"
                    placeholder: root.t("worldclock.searchPlaceholder")
                    onTextChanged: root.searchQuery = text
                    onEscaped: root.closePicker()
                }

                // Scrollable catalog results
                Flickable {
                    id: pickerFlick

                    Layout.fillWidth: true
                    implicitHeight: Math.min(210, Math.max(36, pickerListCol.implicitHeight))
                    contentWidth: width
                    contentHeight: pickerListCol.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds
                    clip: true

                    ColumnLayout {
                        id: pickerListCol

                        width: pickerFlick.width > 0 ? pickerFlick.width : (viewport.width - 2 * root.pad)
                        spacing: VitrailTokens.gap("xs")

                        Repeater {
                            model: root.filteredCatalog

                            delegate: Rectangle {
                                id: pickRow

                                required property var modelData
                                readonly property int tzOffset: WorldClock.offsetOf(pickRow.modelData.tz, root.zoneOffsets)
                                readonly property var ct: WorldClock.cityTime(root.now, pickRow.tzOffset)

                                objectName: "worldClockPick-" + pickRow.modelData.tz
                                Layout.fillWidth: true
                                implicitHeight: pickRowLayout.implicitHeight + 2 * VitrailTokens.gap("xs")
                                radius: Math.max(6, Math.round(VitrailTokens.radius * 0.65))
                                color: pickHover.hovered
                                       ? Qt.alpha(VitrailTokens.color("primary", "#a8c7fa"), 0.14)
                                       : VitrailTokens.solid("foreground", 0.04)

                                HoverHandler {
                                    id: pickHover
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.pickCity(pickRow.modelData.tz, pickRow.modelData.label)
                                }

                                RowLayout {
                                    id: pickRowLayout

                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.leftMargin: VitrailTokens.gap("sm")
                                    anchors.rightMargin: VitrailTokens.gap("sm")
                                    spacing: VitrailTokens.gap("sm")

                                    VitrailIcon {
                                        pixelSize: 15
                                        container: false
                                        icon: "place"
                                        color: VitrailTokens.color("primary", "#a8c7fa")
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 0

                                        VitrailText {
                                            Layout.fillWidth: true
                                            variant: "body"
                                            family: root.fontFamily
                                            fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                                            italic: root.italic
                                            elide: Text.ElideRight
                                            text: pickRow.modelData.label
                                        }

                                        VitrailText {
                                            Layout.fillWidth: true
                                            variant: "label"
                                            family: root.fontFamily
                                            fontWeight: root.fontWeight
                                            italic: root.italic
                                            color: VitrailTokens.color("muted", "#9aa0a6")
                                            elide: Text.ElideRight
                                            text: pickRow.modelData.tz
                                        }
                                    }

                                    VitrailText {
                                        variant: "label"
                                        family: root.fontFamily
                                        fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                        italic: root.italic
                                        font.features: ({ "tnum": 1 })
                                        color: VitrailTokens.color("primary", "#a8c7fa")
                                        text: WorldClock.formatTime(pickRow.ct, root.clockFormat, root.clockAmPm, false)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
