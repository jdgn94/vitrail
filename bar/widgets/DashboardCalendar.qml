pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../calendar/calendar.js" as Calendar

// Multi-style calendar widget for both the dashboard popup and desktop/lock
// surfaces: supports month, day, week, and minimal layouts with synced events.
Item {
    id: root

    property date now: new Date()
    property date shown: new Date()
    property string language: "en"
    property string size: "md"
    property string variant: ""
    // The widget's own typography; empty values keep the variant's look.
    property string fontFamily: ""
    property string fontWeight: ""
    property bool italic: false
    // The dashboard's i18n key; the desktop host sets it too.
    property string todayText: "Today"

    // Synced events & per-widget/global calendar options.
    property var events: []
    property string firstDay: "monday"
    property bool showWeekNumbers: false
    property bool showEvents: true
    property real bgOpacity: 1.0
    property bool framed: false
    property bool interactive: true
    property bool previewSample: false
    property var strings: ({})
    property string selectedDateKey: ""

    signal pageRequested(int step)
    signal todayRequested()
    signal openAppRequested()
    signal syncRequested()

    readonly property var look: ({
        sm: { title: "body", day: "label" },
        md: { title: "body", day: "content" },
        lg: { title: "subtitle", day: "body" }
    })[root.size] || ({ title: "body", day: "content" })
    readonly property real cell: VitrailTokens.size("display") + VitrailTokens.gap("xs")

    readonly property string effectiveStyle: Calendar.normalizeStyle(root.variant)
    readonly property int firstDayIdx: Calendar.firstDayIndex(root.firstDay)
    readonly property var effectiveEvents: (root.events && root.events.length > 0)
                                           ? root.events
                                           : (root.previewSample ? Calendar.sampleEvents(root.now) : [])
    readonly property var eventMap: Calendar.eventsByDate(root.effectiveEvents)
    readonly property string activeDateKey: root.selectedDateKey !== "" ? root.selectedDateKey : Calendar.dateKey(root.now)
    readonly property var agendaEvents: {
        var dayEv = Calendar.eventsForDate(root.effectiveEvents, root.activeDateKey)
        if (dayEv.length > 0 || root.selectedDateKey !== "")
            return dayEv.slice(0, 4)
        return Calendar.upcomingEvents(root.effectiveEvents, root.now, 3)
    }
    readonly property bool showCardFrame: root.framed && root.effectiveStyle !== "minimal"
    readonly property real pad: root.showCardFrame ? VitrailTokens.gap("md") : 0

    readonly property var weekdayList: Calendar.weekdayHeaders(root.language, root.firstDayIdx)
    readonly property var gridCells: {
        var days = Calendar.monthGridDays(root.shown.getFullYear(), root.shown.getMonth(), root.firstDayIdx, root.now)
        if (!root.showWeekNumbers)
            return days
        let out = []
        for (let row = 0; row < 6; row++) {
            let refIdx = row * 7 + (root.firstDayIdx === 0 ? 1 : 0)
            out.push({
                isWeekNum: true,
                weekNumber: days[refIdx] ? days[refIdx].weekNumber : 0,
                key: "w-" + row,
                day: 0,
                inMonth: false,
                isToday: false
            })
            for (let col = 0; col < 7; col++)
                out.push(days[row * 7 + col])
        }
        return out
    }
    readonly property var weekDays: Calendar.weekStripDays(root.now, root.firstDayIdx, root.now)

    implicitWidth: root.effectiveStyle === "day" ? 300 : 320
    implicitHeight: frameContent.implicitHeight + (root.showCardFrame ? 2 * VitrailTokens.gap("md") : 0)

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    function toneColor(name) {
        var family = VitrailVariants.tone[name]
        if (family)
            return VitrailTokens.color(family.role, VitrailTokens.color("primary"))
        if (name === "success")
            return VitrailTokens.color("success", VitrailTokens.color("info", VitrailTokens.color("primary")))
        return VitrailTokens.color("primary")
    }

    function monthTitle() {
        var text = root.shown.toLocaleDateString(Qt.locale(root.language), "MMMM yyyy")
        return text.charAt(0).toUpperCase() + text.slice(1)
    }

    function showingThisMonth() {
        return root.shown.getMonth() === root.now.getMonth()
               && root.shown.getFullYear() === root.now.getFullYear()
    }

    // The override when there is one; otherwise the cell keeps its own weight
    // (today is bolder than the rest of the month).
    function weightOf(fallback) {
        if (root.fontWeight === "bold")
            return Font.Bold
        if (root.fontWeight === "medium")
            return Font.Medium
        if (root.fontWeight === "regular")
            return Font.Normal
        return fallback
    }

    function eventTimeLabel(ev) {
        if (!ev)
            return ""
        if (ev.allDay === true)
            return root.t("calendar.allDay")
        return ev.startTime || ""
    }

    function toggleDaySelection(key) {
        if (!root.interactive || !key)
            return
        root.selectedDateKey = (root.selectedDateKey === key ? "" : key)
    }

    Rectangle {
        id: cardFrame

        anchors.fill: parent
        visible: root.showCardFrame
        radius: VitrailTokens.radius
        color: VitrailTokens.color("surface", "#1d2024")
        opacity: Math.max(0, Math.min(1, root.bgOpacity))
        border.width: 1
        border.color: VitrailTokens.solid("foreground", 0.14)
    }

    ColumnLayout {
        id: frameContent

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: root.pad
        spacing: VitrailTokens.gap("sm")

        // --- Month & Minimal layouts -----------------------------------------
        ColumnLayout {
            Layout.fillWidth: true
            visible: root.effectiveStyle === "month" || root.effectiveStyle === "minimal"
            spacing: VitrailTokens.gap("sm")

            RowLayout {
                Layout.fillWidth: true
                spacing: VitrailTokens.gap("xs")
                visible: root.effectiveStyle === "month"

                VitrailText {
                    Layout.fillWidth: true
                    variant: root.look.title
                    family: root.fontFamily
                    italic: root.italic
                    font.weight: root.weightOf(Font.DemiBold)
                    elide: Text.ElideRight
                    text: root.monthTitle()
                }

                VitrailButton {
                    visible: !root.showingThisMonth()
                    enabled: root.interactive
                    variant: "text"
                    size: "sm"
                    text: root.todayText
                    onClicked: root.todayRequested()
                }

                VitrailButton {
                    objectName: "calendarSyncButton"
                    visible: root.framed && root.interactive
                    variant: "plain"
                    tone: "secondary"
                    size: "sm"
                    icon: "sync"
                    onClicked: root.syncRequested()
                }

                VitrailButton {
                    objectName: "calendarOpenAppButton"
                    visible: root.framed && root.interactive
                    variant: "plain"
                    tone: "secondary"
                    size: "sm"
                    icon: "open_in_new"
                    onClicked: root.openAppRequested()
                }

                VitrailButton {
                    visible: root.interactive
                    variant: "plain"
                    tone: "secondary"
                    size: "sm"
                    icon: "chevron_left"
                    onClicked: root.pageRequested(-1)
                }

                VitrailButton {
                    visible: root.interactive
                    variant: "plain"
                    tone: "secondary"
                    size: "sm"
                    icon: "chevron_right"
                    onClicked: root.pageRequested(1)
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 2

                Item {
                    visible: root.showWeekNumbers
                    Layout.preferredWidth: 22
                    implicitHeight: 16
                }

                Repeater {
                    model: root.weekdayList

                    delegate: VitrailText {
                        required property string modelData

                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        horizontalAlignment: Text.AlignHCenter
                        variant: "label"
                        family: root.fontFamily
                        fontWeight: root.fontWeight
                        italic: root.italic
                        text: modelData
                    }
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: root.showWeekNumbers ? 8 : 7
                columnSpacing: 2
                rowSpacing: 2

                Repeater {
                    model: root.gridCells

                    delegate: Item {
                        id: dayCell

                        required property var modelData

                        readonly property bool weekCol: dayCell.modelData.isWeekNum === true
                        readonly property bool isToday: !dayCell.weekCol && dayCell.modelData.isToday === true
                        readonly property bool isSelected: !dayCell.weekCol && dayCell.modelData.key === root.selectedDateKey
                        readonly property var dayEvents: (!dayCell.weekCol && root.eventMap[dayCell.modelData.key])
                                                         ? root.eventMap[dayCell.modelData.key] : []

                        objectName: dayCell.weekCol ? "" : ("calendarDay_" + dayCell.modelData.key)
                        Layout.fillWidth: !dayCell.weekCol
                        Layout.preferredWidth: dayCell.weekCol ? 22 : 1
                        implicitWidth: dayCell.weekCol ? 22 : root.cell
                        implicitHeight: root.cell

                        VitrailText {
                            visible: dayCell.weekCol
                            anchors.centerIn: parent
                            variant: "label"
                            family: root.fontFamily
                            italic: root.italic
                            opacity: 0.45
                            font.features: ({ "tnum": 1 })
                            text: dayCell.weekCol ? String(dayCell.modelData.weekNumber) : ""
                        }

                        Rectangle {
                            anchors.centerIn: parent
                            width: Math.max(20, Math.min(parent.width, parent.height) - 2)
                            height: width
                            radius: width / 2
                            visible: !dayCell.weekCol && dayCell.isToday
                            color: VitrailTokens.color("primary")
                        }

                        Rectangle {
                            anchors.centerIn: parent
                            width: Math.max(20, Math.min(parent.width, parent.height) - 2)
                            height: width
                            radius: width / 2
                            visible: !dayCell.weekCol && dayCell.isSelected && !dayCell.isToday
                            color: VitrailTokens.solid("primary", 0.16)
                            border.width: 1.5
                            border.color: VitrailTokens.color("primary")
                        }

                        VitrailText {
                            visible: !dayCell.weekCol
                            anchors.centerIn: parent
                            anchors.verticalCenterOffset: dayCell.dayEvents.length > 0 ? -3 : 0
                            variant: root.look.day
                            family: root.fontFamily
                            italic: root.italic
                            font.features: ({ "tnum": 1 })
                            font.weight: root.weightOf(dayCell.isToday ? Font.DemiBold : Font.Normal)
                            opacity: dayCell.modelData.inMonth ? 1 : 0.35
                            color: dayCell.isToday ? VitrailTokens.color("accentForeground")
                                                   : VitrailTokens.color("foreground")
                            text: dayCell.weekCol ? "" : String(dayCell.modelData.day)
                        }

                        Row {
                            visible: !dayCell.weekCol && dayCell.dayEvents.length > 0
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 3
                            spacing: 2

                            Repeater {
                                model: Math.min(3, dayCell.dayEvents.length)

                                delegate: Rectangle {
                                    required property int index

                                    width: 4
                                    height: 4
                                    radius: 2
                                    color: dayCell.isToday
                                           ? VitrailTokens.color("accentForeground")
                                           : root.toneColor(dayCell.dayEvents[index].color)
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: !dayCell.weekCol && root.interactive
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: root.toggleDaySelection(dayCell.modelData.key)
                        }
                    }
                }
            }

            ColumnLayout {
                objectName: "calendarAgenda"
                Layout.fillWidth: true
                visible: root.showEvents
                         && root.effectiveStyle === "month"
                         && (root.agendaEvents.length > 0 || root.selectedDateKey !== "")
                spacing: VitrailTokens.gap("xs")

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: VitrailTokens.solid("foreground", VitrailTokens.popup.dividerAlpha)
                }

                VitrailText {
                    Layout.fillWidth: true
                    visible: root.agendaEvents.length === 0
                    variant: "label"
                    family: root.fontFamily
                    italic: root.italic
                    color: VitrailTokens.color("muted")
                    text: root.t("calendar.noEvents")
                }

                Repeater {
                    model: root.agendaEvents

                    delegate: RowLayout {
                        id: monthEvRow

                        required property var modelData

                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("xs")

                        Rectangle {
                            implicitWidth: 3
                            implicitHeight: 14
                            radius: 1.5
                            color: root.toneColor(monthEvRow.modelData.color)
                        }

                        VitrailText {
                            visible: text !== ""
                            variant: "label"
                            family: root.fontFamily
                            italic: root.italic
                            color: VitrailTokens.color("muted")
                            font.features: ({ "tnum": 1 })
                            text: root.eventTimeLabel(monthEvRow.modelData)
                        }

                        VitrailText {
                            Layout.fillWidth: true
                            variant: "label"
                            family: root.fontFamily
                            italic: root.italic
                            color: VitrailTokens.color("foreground")
                            elide: Text.ElideRight
                            text: monthEvRow.modelData.title || ""
                        }
                    }
                }
            }
        }

        // --- Expressive Day layout -------------------------------------------
        RowLayout {
            objectName: "calendarDayLayout"
            Layout.fillWidth: true
            visible: root.effectiveStyle === "day"
            spacing: VitrailTokens.gap("md")

            ColumnLayout {
                Layout.alignment: Qt.AlignTop
                spacing: 2

                VitrailText {
                    variant: "label"
                    family: root.fontFamily
                    italic: root.italic
                    font.weight: root.weightOf(Font.Bold)
                    color: VitrailTokens.color("primary")
                    text: root.now.toLocaleDateString(Qt.locale(root.language), "dddd").toUpperCase()
                }

                VitrailText {
                    objectName: "calendarDayHeroNumber"
                    variant: "display"
                    family: root.fontFamily
                    italic: root.italic
                    font.weight: root.weightOf(Font.Bold)
                    font.features: ({ "tnum": 1 })
                    text: String(root.now.getDate())
                }

                VitrailText {
                    variant: "label"
                    family: root.fontFamily
                    italic: root.italic
                    color: VitrailTokens.color("muted")
                    text: root.now.toLocaleDateString(Qt.locale(root.language), "MMM yyyy")
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                spacing: VitrailTokens.gap("xs")

                RowLayout {
                    Layout.fillWidth: true
                    spacing: VitrailTokens.gap("xs")

                    VitrailText {
                        Layout.fillWidth: true
                        variant: "label"
                        family: root.fontFamily
                        italic: root.italic
                        font.weight: root.weightOf(Font.DemiBold)
                        color: VitrailTokens.color("muted")
                        elide: Text.ElideRight
                        text: root.t("calendar.upcoming")
                    }

                    VitrailButton {
                        visible: root.framed && root.interactive
                        variant: "plain"
                        tone: "secondary"
                        size: "sm"
                        icon: "sync"
                        onClicked: root.syncRequested()
                    }

                    VitrailButton {
                        visible: root.framed && root.interactive
                        variant: "plain"
                        tone: "secondary"
                        size: "sm"
                        icon: "open_in_new"
                        onClicked: root.openAppRequested()
                    }
                }

                VitrailText {
                    Layout.fillWidth: true
                    visible: root.showEvents && root.agendaEvents.length === 0
                    variant: "label"
                    family: root.fontFamily
                    italic: root.italic
                    color: VitrailTokens.color("muted")
                    text: root.t("calendar.noEvents")
                }

                Repeater {
                    model: root.showEvents ? root.agendaEvents : []

                    delegate: RowLayout {
                        id: dayEvRow

                        required property var modelData

                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("xs")

                        Rectangle {
                            implicitWidth: 3
                            implicitHeight: 14
                            radius: 1.5
                            color: root.toneColor(dayEvRow.modelData.color)
                        }

                        VitrailText {
                            visible: text !== ""
                            variant: "label"
                            family: root.fontFamily
                            italic: root.italic
                            color: VitrailTokens.color("muted")
                            font.features: ({ "tnum": 1 })
                            text: root.eventTimeLabel(dayEvRow.modelData)
                        }

                        VitrailText {
                            Layout.fillWidth: true
                            variant: "label"
                            family: root.fontFamily
                            italic: root.italic
                            color: VitrailTokens.color("foreground")
                            elide: Text.ElideRight
                            text: dayEvRow.modelData.title || ""
                        }
                    }
                }
            }
        }

        // --- Compact Week strip layout ---------------------------------------
        ColumnLayout {
            objectName: "calendarWeekLayout"
            Layout.fillWidth: true
            visible: root.effectiveStyle === "week"
            spacing: VitrailTokens.gap("sm")

            RowLayout {
                Layout.fillWidth: true
                spacing: 2

                Repeater {
                    model: root.weekDays.length

                    delegate: ColumnLayout {
                        id: weekDayCol

                        required property int index

                        readonly property var dayObj: root.weekDays[weekDayCol.index]
                        readonly property bool isToday: weekDayCol.dayObj && weekDayCol.dayObj.isToday === true
                        readonly property bool isSelected: weekDayCol.dayObj && weekDayCol.dayObj.key === root.selectedDateKey
                        readonly property var dayEvents: (weekDayCol.dayObj && root.eventMap[weekDayCol.dayObj.key])
                                                         ? root.eventMap[weekDayCol.dayObj.key] : []

                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        spacing: 2

                        VitrailText {
                            Layout.alignment: Qt.AlignHCenter
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight
                            italic: root.italic
                            text: root.weekdayList[weekDayCol.index] || ""
                        }

                        Item {
                            objectName: weekDayCol.dayObj ? ("calendarWeekDay_" + weekDayCol.dayObj.key) : ""
                            Layout.alignment: Qt.AlignHCenter
                            implicitWidth: root.cell
                            implicitHeight: root.cell

                            Rectangle {
                                anchors.centerIn: parent
                                width: Math.max(20, Math.min(parent.width, parent.height) - 2)
                                height: width
                                radius: width / 2
                                visible: weekDayCol.isToday
                                color: VitrailTokens.color("primary")
                            }

                            Rectangle {
                                anchors.centerIn: parent
                                width: Math.max(20, Math.min(parent.width, parent.height) - 2)
                                height: width
                                radius: width / 2
                                visible: weekDayCol.isSelected && !weekDayCol.isToday
                                color: VitrailTokens.solid("primary", 0.16)
                                border.width: 1.5
                                border.color: VitrailTokens.color("primary")
                            }

                            VitrailText {
                                anchors.centerIn: parent
                                variant: root.look.day
                                family: root.fontFamily
                                italic: root.italic
                                font.features: ({ "tnum": 1 })
                                font.weight: root.weightOf(weekDayCol.isToday ? Font.DemiBold : Font.Normal)
                                color: weekDayCol.isToday ? VitrailTokens.color("accentForeground")
                                                          : VitrailTokens.color("foreground")
                                text: weekDayCol.dayObj ? String(weekDayCol.dayObj.day) : ""
                            }

                            MouseArea {
                                anchors.fill: parent
                                enabled: root.interactive
                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: if (weekDayCol.dayObj) root.toggleDaySelection(weekDayCol.dayObj.key)
                            }
                        }

                        Row {
                            Layout.alignment: Qt.AlignHCenter
                            visible: weekDayCol.dayEvents.length > 0
                            spacing: 2

                            Repeater {
                                model: Math.min(3, weekDayCol.dayEvents.length)

                                delegate: Rectangle {
                                    required property int index

                                    width: 4
                                    height: 4
                                    radius: 2
                                    color: root.toneColor(weekDayCol.dayEvents[index].color)
                                }
                            }
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                visible: root.showEvents && (root.agendaEvents.length > 0 || root.selectedDateKey !== "")
                spacing: VitrailTokens.gap("xs")

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: VitrailTokens.solid("foreground", VitrailTokens.popup.dividerAlpha)
                }

                VitrailText {
                    Layout.fillWidth: true
                    visible: root.agendaEvents.length === 0
                    variant: "label"
                    family: root.fontFamily
                    italic: root.italic
                    color: VitrailTokens.color("muted")
                    text: root.t("calendar.noEvents")
                }

                Repeater {
                    model: root.agendaEvents

                    delegate: RowLayout {
                        id: weekEvRow

                        required property var modelData

                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("xs")

                        Rectangle {
                            implicitWidth: 3
                            implicitHeight: 14
                            radius: 1.5
                            color: root.toneColor(weekEvRow.modelData.color)
                        }

                        VitrailText {
                            visible: text !== ""
                            variant: "label"
                            family: root.fontFamily
                            italic: root.italic
                            color: VitrailTokens.color("muted")
                            font.features: ({ "tnum": 1 })
                            text: root.eventTimeLabel(weekEvRow.modelData)
                        }

                        VitrailText {
                            Layout.fillWidth: true
                            variant: "label"
                            family: root.fontFamily
                            italic: root.italic
                            color: VitrailTokens.color("foreground")
                            elide: Text.ElideRight
                            text: weekEvRow.modelData.title || ""
                        }
                    }
                }
            }
        }
    }
}
