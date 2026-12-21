pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../countdown/countdown.js" as Countdown

// Desktop Countdown widget: tracks upcoming target dates with progress bars,
// open-arc rings, in-widget event creation with a future-only monthly calendar
// picker, and privacy masking across three styles (card, ring, minimal).
Item {
    id: root

    property date now: new Date()
    property string language: "en"
    property string eventsData: ""
    property var strings: ({})
    property string size: "md"
    property string variant: ""
    property real bgOpacity: 1.0
    property bool showHours: true
    property bool showProgress: true
    property bool showDate: true
    property bool privacyMasked: false
    property bool interactive: true
    property bool previewSample: false
    property string fontFamily: ""
    property string fontWeight: ""
    property bool italic: false
    property int activeIndex: 0

    signal eventAdded(string title, string target, string icon, bool alarm)
    signal eventRemoved(string id)

    property string viewState: "display" // "display" | "create" | "calendar"
    readonly property bool adding: root.viewState !== "display"
    property string draftTitle: ""
    property string selectedIso: ""
    property int calYear: 0
    property int calMonth: 0
    property string selectedIcon: "flag"
    property bool alarmEnabled: true
    property string firstDay: "monday"

    readonly property string effectiveStyle: (root.variant === "ring" || root.variant === "minimal")
                                           ? root.variant : "card"
    readonly property var parsedEvents: Countdown.parseEvents(root.eventsData)
    readonly property bool usingSample: root.previewSample && root.parsedEvents.length === 0
    readonly property var orderedEvents: Countdown.sortedEvents(
        root.usingSample ? Countdown.sampleEvents(root.now) : root.parsedEvents, root.now)
    readonly property int featuredIndex: root.orderedEvents.length > 0
                                       ? Math.max(0, Math.min(root.orderedEvents.length - 1, root.activeIndex))
                                       : 0
    readonly property var featuredEvent: root.orderedEvents.length > 0
                                       ? root.orderedEvents[root.featuredIndex] : null
    readonly property var featuredRem: root.featuredEvent
                                     ? Countdown.remaining(root.featuredEvent, root.now) : null
    readonly property var secondaryEvents: {
        var out = []
        if (root.orderedEvents.length <= 1)
            return out
        for (let i = 0; i < root.orderedEvents.length && out.length < 3; i++) {
            if (i === root.featuredIndex)
                continue
            out.push({ ev: root.orderedEvents[i], orderIdx: i })
        }
        return out
    }
    readonly property real pad: root.size === "sm" ? VitrailTokens.gap("sm")
                              : (root.size === "lg" ? VitrailTokens.gap("lg") : VitrailTokens.gap("md"))
    readonly property real clampedBgOpacity: Math.max(0, Math.min(1, root.bgOpacity))
    readonly property real ringDiameter: root.size === "sm" ? 104 : (root.size === "lg" ? 140 : 120)
    readonly property string todayIso: Countdown.isoDate(root.now)
    readonly property var presets: [1, 7, 30, 90]
    readonly property var composerIcons: ["flag", "flight", "star", "auto_awesome", "calendar_month", "favorite"]
    readonly property var weekdays: Countdown.weekdayHeaders(root.firstDay, root.language)
    readonly property var calendarCells: Countdown.monthGrid(root.calYear, root.calMonth, root.todayIso, root.firstDay)
    readonly property bool canPrevMonth: Countdown.canGoPrevMonth(root.calYear, root.calMonth, root.now)
    readonly property bool canSubmit: String(root.draftTitle || "").trim() !== ""
                                    && Countdown.isFutureTarget(root.selectedIso, root.now)
    readonly property real displayHeight: root.effectiveStyle === "ring" ? ringBox.implicitHeight
                                        : (root.effectiveStyle === "minimal" ? minimalBox.implicitHeight
                                                                             : cardBox.implicitHeight)

    implicitWidth: root.viewState !== "display" ? 320 : (root.effectiveStyle === "card" ? 320 : 280)
    implicitHeight: root.viewState === "create" ? (createView.implicitHeight + 2 * root.pad)
                  : (root.viewState === "calendar" ? (calendarView.implicitHeight + 2 * root.pad)
                                                   : root.displayHeight)

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    function syncCalendarToIso(iso) {
        var parts = Countdown.parseTargetParts(iso)
        if (parts) {
            root.calYear = parts.y
            root.calMonth = parts.m - 1
        } else {
            root.calYear = root.now.getFullYear()
            root.calMonth = root.now.getMonth()
        }
    }

    function openCreate() {
        root.draftTitle = ""
        titleField.text = ""
        root.selectedIso = Countdown.shiftIso(Countdown.isoDate(root.now), 7)
        root.syncCalendarToIso(root.selectedIso)
        root.selectedIcon = "flag"
        root.alarmEnabled = true
        root.viewState = "create"
        Qt.callLater(function () { titleField.forceActiveFocus() })
    }

    function openCalendar() {
        root.syncCalendarToIso(root.selectedIso)
        root.viewState = "calendar"
        Qt.callLater(function () { calendarStage.forceActiveFocus() })
    }

    function pickCalendarDate(iso) {
        if (!Countdown.isFutureDate(iso, root.now))
            return
        root.selectedIso = iso
        root.viewState = "create"
    }

    function selectPreset(days) {
        var iso = Countdown.shiftIso(Countdown.isoDate(root.now), days)
        if (!iso)
            return
        root.selectedIso = iso
        root.syncCalendarToIso(iso)
    }

    function stepMonth(delta) {
        if (delta < 0 && !Countdown.canGoPrevMonth(root.calYear, root.calMonth, root.now))
            return
        var d = new Date(root.calYear, root.calMonth + delta, 1, 12, 0, 0, 0)
        root.calYear = d.getFullYear()
        root.calMonth = d.getMonth()
    }

    function closeCreate() {
        root.draftTitle = ""
        titleField.text = ""
        root.viewState = "display"
    }

    function submitCreate() {
        var title = String(root.draftTitle || "").trim()
        if (title === "" || !Countdown.isFutureTarget(root.selectedIso, root.now))
            return
        root.eventAdded(title, root.selectedIso, root.selectedIcon, root.alarmEnabled)
        root.closeCreate()
    }

    function cycleEvent(delta) {
        var len = root.orderedEvents.length
        if (len <= 1)
            return
        root.activeIndex = (root.featuredIndex + delta + len) % len
    }

    // Shared surface background across display, create, and calendar views.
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

        // --- Display stage (card, ring, minimal) -----------------------------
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

            // --- Card style --------------------------------------------------
            Item {
                id: cardBox

                objectName: "desktopCountdownCard"
                anchors.fill: parent
                visible: root.effectiveStyle === "card"
                implicitWidth: 320
                implicitHeight: cardCol.implicitHeight + 2 * root.pad

                ColumnLayout {
                    id: cardCol

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: root.pad
                    spacing: VitrailTokens.gap("sm")

                    // Header row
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
                                icon: "hourglass_top"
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
                            text: root.t("panel.widget.countdown")
                        }

                        Rectangle {
                            visible: !root.privacyMasked && root.orderedEvents.length > 1
                            Layout.alignment: Qt.AlignVCenter
                            implicitHeight: countPillText.implicitHeight + VitrailTokens.gap("xs")
                            implicitWidth: countPillText.implicitWidth + 2 * VitrailTokens.gap("sm")
                            radius: height / 2
                            color: Qt.alpha(VitrailTokens.color("primary", "#a8c7fa"), 0.16)

                            VitrailText {
                                id: countPillText

                                anchors.centerIn: parent
                                variant: "label"
                                family: root.fontFamily
                                fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                italic: root.italic
                                color: VitrailTokens.color("primary", "#a8c7fa")
                                text: String(root.orderedEvents.length)
                            }
                        }

                        VitrailButton {
                            objectName: root.effectiveStyle === "card" ? "countdownAddOpen" : ""
                            visible: root.interactive && !root.privacyMasked && root.orderedEvents.length < Countdown.MAX_EVENTS
                            variant: "tonal"
                            tone: "primary"
                            size: "sm"
                            icon: "add"
                            onClicked: root.openCreate()
                        }
                    }

                    // Empty state
                    RowLayout {
                        objectName: "countdownEmpty"
                        Layout.fillWidth: true
                        visible: root.orderedEvents.length === 0
                        spacing: VitrailTokens.gap("sm")

                        VitrailIcon {
                            pixelSize: 18
                            container: false
                            icon: "hourglass_top"
                            color: VitrailTokens.color("muted", "#9aa0a6")
                        }

                        VitrailText {
                            Layout.fillWidth: true
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight
                            italic: root.italic
                            color: VitrailTokens.color("muted", "#9aa0a6")
                            text: root.t("countdown.empty")
                        }
                    }

                    // Featured hero card
                    Rectangle {
                        id: heroCard

                        visible: root.featuredEvent !== null
                        Layout.fillWidth: true
                        implicitHeight: heroCol.implicitHeight + 2 * VitrailTokens.gap("sm")
                        radius: Math.max(8, Math.round(VitrailTokens.radius * 0.75))
                        color: Qt.alpha(VitrailTokens.color("primary", "#a8c7fa"), 0.12)
                        border.width: 1
                        border.color: Qt.alpha(VitrailTokens.color("primary", "#a8c7fa"), 0.24)

                        HoverHandler {
                            id: heroHover
                            enabled: root.interactive
                        }

                        ColumnLayout {
                            id: heroCol

                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: VitrailTokens.gap("sm")
                            spacing: VitrailTokens.gap("xs")

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: VitrailTokens.gap("sm")

                                Rectangle {
                                    Layout.alignment: Qt.AlignVCenter
                                    implicitWidth: 32
                                    implicitHeight: 32
                                    radius: 16
                                    color: Qt.alpha(VitrailTokens.color("primary", "#a8c7fa"), 0.20)

                                    VitrailIcon {
                                        anchors.centerIn: parent
                                        pixelSize: 18
                                        container: false
                                        icon: root.featuredEvent ? root.featuredEvent.icon : "flag"
                                        color: VitrailTokens.color("primary", "#a8c7fa")
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    VitrailText {
                                        objectName: "countdownFeaturedTitle"
                                        Layout.fillWidth: true
                                        variant: root.size === "lg" ? "subtitle" : "body"
                                        family: root.fontFamily
                                        fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                        italic: root.italic
                                        elide: Text.ElideRight
                                        text: root.privacyMasked
                                              ? root.t("panel.widget.countdown")
                                              : Countdown.eventTitle(root.featuredEvent, root.t)
                                    }

                                    VitrailText {
                                        Layout.fillWidth: true
                                        visible: root.showDate && !root.privacyMasked && root.featuredEvent !== null
                                        variant: "label"
                                        family: root.fontFamily
                                        fontWeight: root.fontWeight
                                        italic: root.italic
                                        color: VitrailTokens.color("muted", "#9aa0a6")
                                        elide: Text.ElideRight
                                        text: root.featuredEvent ? Countdown.formatTargetDate(root.featuredEvent.target, root.language) : ""
                                    }
                                }

                                Rectangle {
                                    Layout.alignment: Qt.AlignVCenter
                                    visible: root.featuredEvent !== null
                                    implicitWidth: featuredValRow.implicitWidth
                                                   + (root.featuredRem && root.featuredRem.expired ? 2 * VitrailTokens.gap("sm") : 0)
                                    implicitHeight: featuredValRow.implicitHeight
                                                    + (root.featuredRem && root.featuredRem.expired ? VitrailTokens.gap("xs") : 0)
                                    radius: height / 2
                                    color: root.featuredRem && root.featuredRem.expired
                                           ? VitrailTokens.color("primary", "#a8c7fa")
                                           : "transparent"

                                    RowLayout {
                                        id: featuredValRow

                                        anchors.centerIn: parent
                                        spacing: VitrailTokens.gap("xs")

                                        VitrailIcon {
                                            visible: root.featuredRem !== null && root.featuredRem.expired
                                            pixelSize: 14
                                            container: false
                                            icon: "done_all"
                                            color: VitrailTokens.color("accentForeground", "#002f65")
                                        }

                                        VitrailText {
                                            objectName: "countdownFeaturedValue"
                                            variant: root.featuredRem && root.featuredRem.expired
                                                     ? "label"
                                                     : (root.size === "sm" ? "subtitle" : "title")
                                            family: root.fontFamily
                                            fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                            italic: root.italic
                                            font.features: ({ "tnum": 1 })
                                            color: root.featuredRem && root.featuredRem.expired
                                                   ? VitrailTokens.color("accentForeground", "#002f65")
                                                   : VitrailTokens.color("primary", "#a8c7fa")
                                            text: root.featuredRem ? Countdown.formatPrimary(root.featuredRem, root.showHours, root.t) : ""
                                        }
                                    }
                                }

                                VitrailButton {
                                    objectName: root.featuredEvent ? ("countdownRemove-" + root.featuredEvent.id) : ""
                                    visible: root.interactive && !root.privacyMasked && heroHover.hovered && root.featuredEvent !== null
                                    variant: "plain"
                                    tone: "secondary"
                                    size: "sm"
                                    icon: "delete"
                                    onClicked: if (root.featuredEvent) root.eventRemoved(root.featuredEvent.id)
                                }
                            }

                            RowLayout {
                                objectName: "countdownProgressBar"
                                Layout.fillWidth: true
                                visible: root.showProgress && root.featuredEvent !== null
                                spacing: VitrailTokens.gap("xs")

                                Rectangle {
                                    Layout.fillWidth: true
                                    implicitHeight: 5
                                    radius: 3
                                    color: Qt.alpha(VitrailTokens.color("foreground", "#e2e2e9"), 0.14)

                                    Rectangle {
                                        width: Math.round(parent.width * (root.featuredRem ? root.featuredRem.progress : 0))
                                        height: parent.height
                                        radius: 3
                                        color: root.featuredRem && root.featuredRem.expired
                                               ? VitrailTokens.color("info", "#a6c8ff")
                                               : VitrailTokens.color("primary", "#a8c7fa")

                                        Behavior on width {
                                            NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
                                        }
                                    }
                                }

                                VitrailText {
                                    variant: "label"
                                    family: root.fontFamily
                                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                                    italic: root.italic
                                    font.features: ({ "tnum": 1 })
                                    color: VitrailTokens.color("muted", "#9aa0a6")
                                    text: Math.round((root.featuredRem ? root.featuredRem.progress : 0) * 100) + "%"
                                }
                            }
                        }
                    }

                    // Secondary upcoming list
                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: !root.privacyMasked && root.secondaryEvents.length > 0
                        spacing: VitrailTokens.gap("xs")

                        Repeater {
                            model: root.effectiveStyle === "card" ? root.secondaryEvents : []

                            delegate: Item {
                                id: secondaryRow

                                required property var modelData

                                readonly property var rem: Countdown.remaining(secondaryRow.modelData.ev, root.now)

                                objectName: "countdownRow-" + secondaryRow.modelData.ev.id
                                Layout.fillWidth: true
                                implicitHeight: Math.max(28, secondaryLayout.implicitHeight + 4)

                                HoverHandler {
                                    id: secondaryHover
                                    enabled: root.interactive
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: Math.max(6, Math.round(VitrailTokens.radius * 0.5))
                                    color: secondaryHover.hovered
                                           ? VitrailTokens.solid("foreground", 0.06)
                                           : "transparent"
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    enabled: root.interactive
                                    cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: root.activeIndex = secondaryRow.modelData.orderIdx
                                }

                                RowLayout {
                                    id: secondaryLayout

                                    anchors.fill: parent
                                    anchors.leftMargin: VitrailTokens.gap("xs")
                                    anchors.rightMargin: VitrailTokens.gap("xs")
                                    spacing: VitrailTokens.gap("xs")

                                    VitrailIcon {
                                        pixelSize: 15
                                        container: false
                                        icon: secondaryRow.modelData.ev.icon
                                        color: VitrailTokens.color("muted", "#9aa0a6")
                                    }

                                    VitrailText {
                                        Layout.fillWidth: true
                                        variant: "content"
                                        family: root.fontFamily
                                        fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                                        italic: root.italic
                                        elide: Text.ElideRight
                                        text: Countdown.eventTitle(secondaryRow.modelData.ev, root.t)
                                    }

                                    VitrailText {
                                        variant: "label"
                                        family: root.fontFamily
                                        fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                        italic: root.italic
                                        font.features: ({ "tnum": 1 })
                                        color: secondaryRow.rem.expired
                                               ? VitrailTokens.color("info", "#a6c8ff")
                                               : VitrailTokens.color("muted", "#9aa0a6")
                                        text: Countdown.formatCompact(secondaryRow.rem, root.t)
                                    }

                                    VitrailButton {
                                        objectName: "countdownRemove-" + secondaryRow.modelData.ev.id
                                        visible: root.interactive && secondaryHover.hovered
                                        variant: "plain"
                                        tone: "secondary"
                                        size: "sm"
                                        icon: "delete"
                                        onClicked: root.eventRemoved(secondaryRow.modelData.ev.id)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // --- Ring style --------------------------------------------------
            Item {
                id: ringBox

                objectName: "desktopCountdownRing"
                anchors.fill: parent
                visible: root.effectiveStyle === "ring"
                implicitWidth: 280
                implicitHeight: ringCol.implicitHeight + 2 * root.pad

                ColumnLayout {
                    id: ringCol

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: root.pad
                    spacing: VitrailTokens.gap("sm")

                    Item {
                        visible: root.featuredEvent !== null
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: root.ringDiameter
                        implicitHeight: root.ringDiameter

                        VitrailRing {
                            objectName: "countdownRing"
                            anchors.fill: parent
                            startAngle: 135
                            sweepSpan: 270
                            strokeWidth: root.size === "sm" ? 6 : 8
                            value: root.featuredRem ? root.featuredRem.progress : 0
                            tone: root.featuredRem && root.featuredRem.expired ? "info" : "primary"
                        }

                        ColumnLayout {
                            anchors.centerIn: parent
                            width: Math.round(root.ringDiameter * 0.72)
                            spacing: 2

                            VitrailIcon {
                                Layout.alignment: Qt.AlignHCenter
                                pixelSize: root.size === "sm" ? 14 : 16
                                container: false
                                icon: root.featuredEvent ? root.featuredEvent.icon : "hourglass_top"
                                color: VitrailTokens.color("primary", "#a8c7fa")
                            }

                            VitrailText {
                                objectName: "countdownRingValue"
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                variant: root.size === "sm" ? "subtitle" : "title"
                                family: root.fontFamily
                                fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                italic: root.italic
                                font.features: ({ "tnum": 1 })
                                elide: Text.ElideRight
                                text: root.featuredRem ? Countdown.formatPrimary(root.featuredRem, root.showHours, root.t) : ""
                            }

                            VitrailText {
                                visible: root.showProgress && root.featuredRem !== null
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                variant: "label"
                                family: root.fontFamily
                                fontWeight: root.fontWeight
                                italic: root.italic
                                font.features: ({ "tnum": 1 })
                                color: VitrailTokens.color("muted", "#9aa0a6")
                                text: Math.round((root.featuredRem ? root.featuredRem.progress : 0) * 100) + "%"
                            }
                        }
                    }

                    ColumnLayout {
                        visible: root.featuredEvent !== null
                        Layout.fillWidth: true
                        spacing: 2

                        VitrailText {
                            objectName: "countdownRingTitle"
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            variant: "body"
                            family: root.fontFamily
                            fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                            italic: root.italic
                            elide: Text.ElideRight
                            text: root.privacyMasked
                                  ? root.t("panel.widget.countdown")
                                  : Countdown.eventTitle(root.featuredEvent, root.t)
                        }

                        VitrailText {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            visible: root.showDate && !root.privacyMasked && root.featuredEvent !== null
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight
                            italic: root.italic
                            color: VitrailTokens.color("muted", "#9aa0a6")
                            text: root.featuredEvent ? Countdown.formatTargetDate(root.featuredEvent.target, root.language) : ""
                        }
                    }

                    VitrailText {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        visible: root.orderedEvents.length === 0
                        variant: "label"
                        family: root.fontFamily
                        fontWeight: root.fontWeight
                        italic: root.italic
                        color: VitrailTokens.color("muted", "#9aa0a6")
                        text: root.t("countdown.empty")
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        visible: root.orderedEvents.length > 1 || (root.interactive && !root.privacyMasked && root.orderedEvents.length < Countdown.MAX_EVENTS)
                        spacing: VitrailTokens.gap("xs")

                        VitrailButton {
                            visible: root.orderedEvents.length > 1
                            variant: "plain"
                            tone: "secondary"
                            size: "sm"
                            icon: "chevron_left"
                            onClicked: root.cycleEvent(-1)
                        }

                        VitrailText {
                            visible: root.orderedEvents.length > 1
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight
                            italic: root.italic
                            font.features: ({ "tnum": 1 })
                            color: VitrailTokens.color("muted", "#9aa0a6")
                            text: (root.featuredIndex + 1) + "/" + root.orderedEvents.length
                        }

                        Item {
                            visible: root.orderedEvents.length <= 1
                            Layout.fillWidth: true
                        }

                        VitrailButton {
                            visible: root.orderedEvents.length > 1
                            variant: "plain"
                            tone: "secondary"
                            size: "sm"
                            icon: "chevron_right"
                            onClicked: root.cycleEvent(1)
                        }

                        VitrailButton {
                            objectName: root.effectiveStyle === "ring" ? "countdownAddOpen" : ""
                            visible: root.interactive && !root.privacyMasked && root.orderedEvents.length < Countdown.MAX_EVENTS
                            variant: "tonal"
                            tone: "primary"
                            size: "sm"
                            icon: "add"
                            onClicked: root.openCreate()
                        }
                    }
                }
            }

            // --- Minimal style -----------------------------------------------
            Item {
                id: minimalBox

                objectName: "desktopCountdownMinimal"
                anchors.fill: parent
                visible: root.effectiveStyle === "minimal"
                implicitWidth: 280
                implicitHeight: minimalCol.implicitHeight + 2 * root.pad

                ColumnLayout {
                    id: minimalCol

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: root.pad
                    spacing: VitrailTokens.gap("xs")

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("sm")

                        Rectangle {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: 30
                            implicitHeight: 30
                            radius: 15
                            color: Qt.alpha(VitrailTokens.color("primary", "#a8c7fa"), 0.18)

                            VitrailIcon {
                                anchors.centerIn: parent
                                pixelSize: 16
                                container: false
                                icon: root.featuredEvent ? root.featuredEvent.icon : "hourglass_top"
                                color: VitrailTokens.color("primary", "#a8c7fa")
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            VitrailText {
                                objectName: "countdownMinimalTitle"
                                Layout.fillWidth: true
                                variant: "body"
                                family: root.fontFamily
                                fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                                italic: root.italic
                                elide: Text.ElideRight
                                text: root.featuredEvent === null
                                      ? root.t("countdown.empty")
                                      : (root.privacyMasked
                                         ? root.t("panel.widget.countdown")
                                         : Countdown.eventTitle(root.featuredEvent, root.t))
                            }

                            VitrailText {
                                Layout.fillWidth: true
                                visible: root.showDate && !root.privacyMasked && root.featuredEvent !== null
                                variant: "label"
                                family: root.fontFamily
                                fontWeight: root.fontWeight
                                italic: root.italic
                                color: VitrailTokens.color("muted", "#9aa0a6")
                                elide: Text.ElideRight
                                text: root.featuredEvent ? Countdown.formatTargetDate(root.featuredEvent.target, root.language) : ""
                            }
                        }

                        VitrailText {
                            objectName: "countdownMinimalValue"
                            visible: root.featuredEvent !== null
                            Layout.alignment: Qt.AlignVCenter
                            variant: root.size === "lg" ? "display" : "title"
                            family: root.fontFamily
                            fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                            italic: root.italic
                            font.features: ({ "tnum": 1 })
                            color: root.featuredRem && root.featuredRem.expired
                                   ? VitrailTokens.color("info", "#a6c8ff")
                                   : VitrailTokens.color("primary", "#a8c7fa")
                            text: root.featuredRem ? Countdown.formatPrimary(root.featuredRem, root.showHours, root.t) : ""
                        }

                        VitrailButton {
                            objectName: root.effectiveStyle === "minimal" ? "countdownAddOpen" : ""
                            visible: root.interactive && !root.privacyMasked && root.orderedEvents.length < Countdown.MAX_EVENTS
                            variant: "plain"
                            tone: "primary"
                            size: "sm"
                            icon: "add"
                            onClicked: root.openCreate()
                        }
                    }

                    Rectangle {
                        visible: root.showProgress && root.featuredEvent !== null
                        Layout.fillWidth: true
                        implicitHeight: 3
                        radius: 2
                        color: Qt.alpha(VitrailTokens.color("foreground", "#e2e2e9"), 0.14)

                        Rectangle {
                            width: Math.round(parent.width * (root.featuredRem ? root.featuredRem.progress : 0))
                            height: parent.height
                            radius: 2
                            color: root.featuredRem && root.featuredRem.expired
                                   ? VitrailTokens.color("info", "#a6c8ff")
                                   : VitrailTokens.color("primary", "#a8c7fa")
                        }
                    }
                }
            }
        }

        // --- Create stage ----------------------------------------------------
        Item {
            id: createStage

            objectName: "countdownAddForm"
            width: viewport.width
            height: viewport.height
            x: root.viewState === "create" ? 0 : (root.viewState === "calendar" ? -18 : 18)
            opacity: root.viewState === "create" ? 1 : 0
            visible: opacity > 0.01
            enabled: root.viewState === "create"

            onVisibleChanged: {
                if (visible && root.viewState === "create")
                    Qt.callLater(function () { titleField.forceActiveFocus() })
            }

            Behavior on opacity {
                NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
            }
            Behavior on x {
                NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
            }

            ColumnLayout {
                id: createView

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: root.pad
                spacing: VitrailTokens.gap("sm")

                // 1. Header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: VitrailTokens.gap("xs")

                    VitrailButton {
                        objectName: "countdownCreateBack"
                        variant: "plain"
                        tone: "secondary"
                        size: "sm"
                        icon: "arrow_back"
                        onClicked: root.closeCreate()
                    }

                    VitrailText {
                        Layout.fillWidth: true
                        variant: "body"
                        family: root.fontFamily
                        fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                        italic: root.italic
                        elide: Text.ElideRight
                        text: root.t("countdown.modal.title")
                    }
                }

                // 2. Editable title input (unmanaged text: no reactive text binding)
                VitrailField {
                    id: titleField

                    objectName: "countdownTitleField"
                    Layout.fillWidth: true
                    size: "sm"
                    placeholder: root.t("countdown.titlePlaceholder")
                    onTextChanged: root.draftTitle = text
                    onAccepted: root.submitCreate()
                    onEscaped: root.closeCreate()
                }

                // 3. Target date selector card -> opens calendar stage
                Rectangle {
                    id: dateTrigger

                    objectName: "countdownDateTrigger"
                    Layout.fillWidth: true
                    implicitHeight: dateTriggerRow.implicitHeight + 2 * VitrailTokens.gap("xs")
                    radius: Math.max(6, Math.round(VitrailTokens.radius * 0.65))
                    color: dateTriggerHover.hovered
                           ? VitrailTokens.solid("foreground", 0.08)
                           : VitrailTokens.solid("foreground", 0.04)
                    border.width: 1
                    border.color: VitrailTokens.solid("foreground", 0.10)

                    RowLayout {
                        id: dateTriggerRow

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: VitrailTokens.gap("sm")
                        anchors.rightMargin: VitrailTokens.gap("xs")
                        spacing: VitrailTokens.gap("xs")

                        VitrailIcon {
                            pixelSize: 16
                            container: false
                            icon: "calendar_month"
                            color: VitrailTokens.color("primary", "#a8c7fa")
                        }

                        VitrailText {
                            Layout.fillWidth: true
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight
                            italic: root.italic
                            color: VitrailTokens.color("muted", "#9aa0a6")
                            elide: Text.ElideRight
                            text: root.t("countdown.modal.pickDate")
                        }

                        VitrailText {
                            objectName: "countdownSelectedDateLabel"
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                            italic: root.italic
                            color: VitrailTokens.color("primary", "#a8c7fa")
                            text: Countdown.formatTargetDate(root.selectedIso, root.language)
                        }

                        VitrailIcon {
                            pixelSize: 16
                            container: false
                            icon: "chevron_right"
                            color: VitrailTokens.color("muted", "#9aa0a6")
                        }
                    }

                    HoverHandler {
                        id: dateTriggerHover
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.openCalendar()
                    }
                }

                // 4. Quick future presets (+1d, +7d, +30d, +90d)
                RowLayout {
                    Layout.fillWidth: true
                    spacing: VitrailTokens.gap("xs")

                    Repeater {
                        model: root.presets

                        delegate: Rectangle {
                            id: presetChip

                            required property int modelData

                            readonly property string targetIso: Countdown.shiftIso(root.todayIso, presetChip.modelData)
                            readonly property bool active: root.selectedIso === presetChip.targetIso

                            objectName: "countdownPreset-" + presetChip.modelData
                            Layout.fillWidth: true
                            implicitHeight: presetText.implicitHeight + VitrailTokens.gap("xs")
                            radius: height / 2
                            color: presetChip.active
                                   ? VitrailTokens.color("primary", "#a8c7fa")
                                   : (presetHover.hovered
                                      ? Qt.alpha(VitrailTokens.color("primary", "#a8c7fa"), 0.24)
                                      : Qt.alpha(VitrailTokens.color("primary", "#a8c7fa"), 0.14))

                            VitrailText {
                                id: presetText

                                anchors.centerIn: parent
                                variant: "label"
                                family: root.fontFamily
                                fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                italic: root.italic
                                color: presetChip.active
                                       ? VitrailTokens.color("accentForeground", "#002f65")
                                       : VitrailTokens.color("primary", "#a8c7fa")
                                text: "+" + presetChip.modelData + "d"
                            }

                            HoverHandler {
                                id: presetHover
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.selectPreset(presetChip.modelData)
                            }
                        }
                    }
                }

                // 5. Icon selector row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: VitrailTokens.gap("xs")

                    Repeater {
                        model: root.composerIcons

                        delegate: Rectangle {
                            id: iconPill

                            required property string modelData

                            readonly property bool chosen: root.selectedIcon === iconPill.modelData

                            objectName: "countdownIcon-" + iconPill.modelData
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: 28
                            implicitHeight: 28
                            radius: 14
                            color: iconPill.chosen
                                   ? VitrailTokens.color("primary", "#a8c7fa")
                                   : VitrailTokens.solid("foreground", iconPillHover.hovered ? 0.12 : 0.06)

                            VitrailIcon {
                                anchors.centerIn: parent
                                pixelSize: 15
                                container: false
                                icon: iconPill.modelData
                                color: iconPill.chosen
                                       ? VitrailTokens.color("accentForeground", "#002f65")
                                       : VitrailTokens.color("muted", "#9aa0a6")
                            }

                            HoverHandler {
                                id: iconPillHover
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.selectedIcon = iconPill.modelData
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                    }
                }

                // 6. Alarm toggle row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: VitrailTokens.gap("sm")

                    VitrailIcon {
                        pixelSize: 16
                        container: false
                        icon: root.alarmEnabled ? "notifications_active" : "notifications_off"
                        color: root.alarmEnabled
                               ? VitrailTokens.color("primary", "#a8c7fa")
                               : VitrailTokens.color("muted", "#9aa0a6")
                    }

                    VitrailText {
                        Layout.fillWidth: true
                        variant: "label"
                        family: root.fontFamily
                        fontWeight: root.fontWeight
                        italic: root.italic
                        color: VitrailTokens.color("foreground", "#e2e2e9")
                        elide: Text.ElideRight
                        text: root.t("countdown.modal.alarm")
                    }

                    VitrailSwitch {
                        objectName: "countdownAlarmSwitch"
                        checked: root.alarmEnabled
                        onToggled: function (value) { root.alarmEnabled = value }
                    }
                }

                // 7. Footer buttons
                RowLayout {
                    Layout.fillWidth: true
                    spacing: VitrailTokens.gap("sm")

                    Item {
                        Layout.fillWidth: true
                    }

                    VitrailButton {
                        objectName: "countdownAddCancel"
                        variant: "plain"
                        tone: "secondary"
                        size: "sm"
                        text: root.t("countdown.modal.cancel")
                        onClicked: root.closeCreate()
                    }

                    VitrailButton {
                        objectName: "countdownAddSubmit"
                        variant: "flat"
                        tone: "primary"
                        size: "sm"
                        text: root.t("countdown.modal.create")
                        enabled: root.canSubmit
                        onClicked: root.submitCreate()
                    }
                }
            }
        }

        // --- Calendar stage --------------------------------------------------
        Item {
            id: calendarStage

            objectName: "countdownCalendarView"
            width: viewport.width
            height: viewport.height
            x: root.viewState === "calendar" ? 0 : 18
            opacity: root.viewState === "calendar" ? 1 : 0
            visible: opacity > 0.01
            enabled: root.viewState === "calendar"
            focus: root.viewState === "calendar"

            onVisibleChanged: {
                if (visible && root.viewState === "calendar")
                    Qt.callLater(function () { calendarStage.forceActiveFocus() })
            }

            Keys.onEscapePressed: root.viewState = "create"

            Behavior on opacity {
                NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
            }
            Behavior on x {
                NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
            }

            ColumnLayout {
                id: calendarView

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: root.pad
                spacing: VitrailTokens.gap("xs")

                // 1. Header with back + month navigation
                RowLayout {
                    Layout.fillWidth: true
                    spacing: VitrailTokens.gap("xs")

                    VitrailButton {
                        objectName: "countdownCalendarBack"
                        variant: "plain"
                        tone: "secondary"
                        size: "sm"
                        icon: "arrow_back"
                        onClicked: root.viewState = "create"
                    }

                    VitrailButton {
                        objectName: "countdownCalPrev"
                        variant: "plain"
                        tone: "secondary"
                        size: "sm"
                        icon: "chevron_left"
                        enabled: root.canPrevMonth
                        onClicked: root.stepMonth(-1)
                    }

                    VitrailText {
                        objectName: "countdownCalMonthTitle"
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        variant: "body"
                        family: root.fontFamily
                        fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                        italic: root.italic
                        elide: Text.ElideRight
                        text: Countdown.monthTitle(root.calYear, root.calMonth, root.language)
                    }

                    VitrailButton {
                        objectName: "countdownCalNext"
                        variant: "plain"
                        tone: "secondary"
                        size: "sm"
                        icon: "chevron_right"
                        onClicked: root.stepMonth(1)
                    }
                }

                // 2. Weekday header row
                GridLayout {
                    Layout.fillWidth: true
                    columns: 7
                    columnSpacing: 2
                    rowSpacing: 2

                    Repeater {
                        model: root.weekdays

                        delegate: VitrailText {
                            required property string modelData

                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                            italic: root.italic
                            color: VitrailTokens.color("muted", "#9aa0a6")
                            text: modelData
                        }
                    }
                }

                // 3. 7-column future-only day grid
                GridLayout {
                    Layout.fillWidth: true
                    columns: 7
                    columnSpacing: 2
                    rowSpacing: 2

                    Repeater {
                        model: root.calendarCells

                        delegate: Item {
                            id: dayCell

                            required property var modelData

                            readonly property bool chosen: dayCell.modelData.iso === root.selectedIso

                            objectName: "countdownCalDay-" + dayCell.modelData.iso
                            Layout.fillWidth: true
                            implicitHeight: 28
                            enabled: dayCell.modelData.selectable
                            opacity: dayCell.modelData.selectable
                                     ? (dayCell.modelData.inMonth ? 1.0 : 0.65)
                                     : 0.28

                            Rectangle {
                                anchors.centerIn: parent
                                width: 26
                                height: 26
                                radius: 13
                                color: dayCell.chosen
                                       ? VitrailTokens.color("primary", "#a8c7fa")
                                       : (dayCell.modelData.selectable && dayHover.hovered
                                          ? Qt.alpha(VitrailTokens.color("primary", "#a8c7fa"), 0.16)
                                          : "transparent")
                                border.width: dayCell.modelData.isToday && !dayCell.chosen ? 1 : 0
                                border.color: VitrailTokens.color("primary", "#a8c7fa")
                            }

                            VitrailText {
                                anchors.centerIn: parent
                                variant: "content"
                                family: root.fontFamily
                                fontWeight: dayCell.chosen || dayCell.modelData.isToday
                                            ? "bold"
                                            : (root.fontWeight !== "" ? root.fontWeight : "regular")
                                italic: root.italic
                                font.features: ({ "tnum": 1 })
                                color: dayCell.chosen
                                       ? VitrailTokens.color("accentForeground", "#002f65")
                                       : VitrailTokens.color("foreground", "#e2e2e9")
                                text: String(dayCell.modelData.day)
                            }

                            HoverHandler {
                                id: dayHover
                                enabled: dayCell.modelData.selectable
                            }

                            MouseArea {
                                anchors.fill: parent
                                enabled: dayCell.modelData.selectable
                                cursorShape: dayCell.modelData.selectable ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: root.pickCalendarDate(dayCell.modelData.iso)
                            }
                        }
                    }
                }
            }
        }
    }
}
