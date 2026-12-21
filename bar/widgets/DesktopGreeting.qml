pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../greeting/greeting.js" as Greeting

// Desktop Greeting & Daily Habits widget: contextual time-of-day greeting,
// weather/calendar/habits summary, and interactive daily habit tracker with
// 7-day dot matrix across three styles (combined, greeting, habits).
Item {
    id: root

    property date now: new Date()
    property string language: "en"
    property string userName: ""
    property string displayName: ""
    property string habitsData: ""
    property var weather: ({})
    property int eventsCount: 0
    property var strings: ({})
    property string size: "md"
    property string variant: ""
    property real bgOpacity: 1.0
    property bool showSummary: true
    property bool showStreak: true
    property bool showWeekDots: true
    property bool privacyMasked: false
    property bool interactive: true
    property bool previewSample: false
    property string fontFamily: ""
    property string fontWeight: ""
    property bool italic: false

    signal habitToggled(string id)
    signal habitAdded(string label, string icon)
    signal habitRemoved(string id)

    property bool addingHabit: false

    readonly property string todayIso: Greeting.isoDate(root.now)
    readonly property string effectiveStyle: (root.variant === "greeting" || root.variant === "habits")
                                           ? root.variant : "combined"
    readonly property bool usingSample: root.previewSample && root.habitsData === ""
    readonly property var habits: root.usingSample
                                  ? Greeting.sampleHabits(root.todayIso)
                                  : Greeting.parseHabits(root.habitsData)
    readonly property var progress: Greeting.todayProgress(root.habits, root.todayIso)
    readonly property string effectiveName: root.displayName !== ""
                                          ? root.displayName
                                          : (root.userName !== "" ? root.userName : (root.previewSample ? "Alex" : ""))
    readonly property string headlineText: Greeting.greetingText(root.now, root.effectiveName, "", root.t)
    readonly property string summaryText: Greeting.summaryParts(
        root.now, root.language, root.weather, root.eventsCount, root.progress, root.showStreak, root.t)
    readonly property bool allDone: root.progress.total > 0 && root.progress.done === root.progress.total
    readonly property real pad: root.size === "sm" ? VitrailTokens.gap("sm")
                              : (root.size === "lg" ? VitrailTokens.gap("lg") : VitrailTokens.gap("md"))
    readonly property real badgeSize: root.size === "lg" ? 32 : 28

    implicitWidth: 340
    implicitHeight: root.effectiveStyle === "greeting" ? greetingBox.implicitHeight
                  : (root.effectiveStyle === "habits" ? habitsBox.implicitHeight : combinedBox.implicitHeight)

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    function submitNewHabit(fieldItem) {
        var text = fieldItem ? String(fieldItem.text || "").trim() : ""
        if (text !== "")
            root.habitAdded(text, "")
        if (fieldItem)
            fieldItem.text = ""
        root.addingHabit = false
    }

    // --- Combined style ------------------------------------------------------
    Item {
        id: combinedBox

        objectName: "desktopGreetingCombined"
        anchors.fill: parent
        visible: root.effectiveStyle === "combined"
        implicitWidth: 340
        implicitHeight: combinedCol.implicitHeight + 2 * root.pad

        Rectangle {
            anchors.fill: parent
            radius: VitrailTokens.radius
            opacity: Math.max(0, Math.min(1, root.bgOpacity))
            color: VitrailTokens.color("surface", "#1d2024")
            border.width: 1
            border.color: VitrailTokens.solid("foreground", 0.14)
        }

        ColumnLayout {
            id: combinedCol

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: root.pad
            spacing: VitrailTokens.gap("sm")

            RowLayout {
                Layout.fillWidth: true
                spacing: VitrailTokens.gap("sm")

                Rectangle {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: root.badgeSize
                    implicitHeight: root.badgeSize
                    radius: width / 2
                    color: Qt.alpha(VitrailTokens.color("primary", "#a8c7fa"), 0.18)

                    VitrailIcon {
                        anchors.centerIn: parent
                        pixelSize: root.size === "lg" ? 18 : 16
                        container: false
                        icon: Greeting.periodIcon(root.now)
                        color: VitrailTokens.color("primary", "#a8c7fa")
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    VitrailText {
                        objectName: "greetingHeadline"
                        Layout.fillWidth: true
                        variant: root.size === "lg" ? "title" : "body"
                        family: root.fontFamily
                        fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                        italic: root.italic
                        elide: Text.ElideRight
                        text: root.headlineText
                    }

                    VitrailText {
                        objectName: "greetingSummary"
                        Layout.fillWidth: true
                        visible: root.showSummary && !root.privacyMasked && root.summaryText !== ""
                        variant: "label"
                        family: root.fontFamily
                        fontWeight: root.fontWeight
                        italic: root.italic
                        color: VitrailTokens.color("muted", "#9aa0a6")
                        elide: Text.ElideRight
                        text: root.summaryText
                    }
                }

                Rectangle {
                    objectName: "greetingProgressBadge"
                    visible: !root.privacyMasked && root.progress.total > 0
                    Layout.alignment: Qt.AlignVCenter
                    implicitHeight: combinedProgRow.implicitHeight + VitrailTokens.gap("xs")
                    implicitWidth: combinedProgRow.implicitWidth + 2 * VitrailTokens.gap("sm")
                    radius: height / 2
                    color: Qt.alpha(VitrailTokens.color("primary", "#a8c7fa"), root.allDone ? 0.26 : 0.16)

                    RowLayout {
                        id: combinedProgRow

                        anchors.centerIn: parent
                        spacing: 4

                        VitrailIcon {
                            visible: root.allDone
                            pixelSize: 13
                            container: false
                            icon: "done_all"
                            color: VitrailTokens.color("primary", "#a8c7fa")
                        }

                        VitrailText {
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                            italic: root.italic
                            color: VitrailTokens.color("primary", "#a8c7fa")
                            text: root.progress.done + "/" + root.progress.total
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                visible: !root.privacyMasked
                implicitHeight: 1
                color: VitrailTokens.solid("foreground", 0.10)
            }

            ColumnLayout {
                Layout.fillWidth: true
                visible: !root.privacyMasked
                spacing: VitrailTokens.gap("xs")

                VitrailText {
                    Layout.fillWidth: true
                    visible: root.habits.length === 0
                    variant: "label"
                    family: root.fontFamily
                    fontWeight: root.fontWeight
                    italic: root.italic
                    color: VitrailTokens.color("muted", "#9aa0a6")
                    text: root.t("greeting.habits.empty")
                }

                Repeater {
                    model: root.effectiveStyle === "combined" ? root.habits : []

                    delegate: Item {
                        id: combinedHabitRow

                        required property var modelData

                        readonly property bool doneToday: Greeting.isDoneOn(combinedHabitRow.modelData, root.todayIso)
                        readonly property int streak: Greeting.streakCount(combinedHabitRow.modelData, root.todayIso)
                        readonly property var dots: root.showWeekDots
                                                    ? Greeting.weekDots(combinedHabitRow.modelData, root.todayIso, root.language)
                                                    : []

                        objectName: "habitRow-" + combinedHabitRow.modelData.id
                        Layout.fillWidth: true
                        implicitHeight: Math.max(28, combinedHabitLayout.implicitHeight + 4)

                        HoverHandler {
                            id: combinedRowHover
                            enabled: root.interactive
                        }

                        RowLayout {
                            id: combinedHabitLayout

                            anchors.fill: parent
                            spacing: VitrailTokens.gap("xs")

                            Rectangle {
                                id: combinedCheckCircle

                                objectName: "habitToggle-" + combinedHabitRow.modelData.id
                                Layout.alignment: Qt.AlignVCenter
                                implicitWidth: 24
                                implicitHeight: 24
                                radius: 12
                                color: combinedHabitRow.doneToday
                                       ? VitrailTokens.color("primary", "#a8c7fa")
                                       : VitrailTokens.solid("foreground", combinedToggleHover.hovered ? 0.10 : 0.04)
                                border.width: 1
                                border.color: combinedHabitRow.doneToday
                                              ? VitrailTokens.color("primary", "#a8c7fa")
                                              : VitrailTokens.solid("foreground", 0.22)

                                Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                                VitrailIcon {
                                    anchors.centerIn: parent
                                    pixelSize: 14
                                    container: false
                                    icon: combinedHabitRow.doneToday ? "check" : combinedHabitRow.modelData.icon
                                    color: combinedHabitRow.doneToday
                                           ? VitrailTokens.color("accentForeground", "#002f65")
                                           : VitrailTokens.color("muted", "#9aa0a6")
                                }

                                HoverHandler {
                                    id: combinedToggleHover
                                    enabled: root.interactive
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    enabled: root.interactive
                                    cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: if (root.interactive) root.habitToggled(combinedHabitRow.modelData.id)
                                }
                            }

                            VitrailText {
                                Layout.fillWidth: true
                                variant: root.size === "lg" ? "body" : "content"
                                family: root.fontFamily
                                fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                                italic: root.italic
                                font.strikeout: combinedHabitRow.doneToday
                                opacity: combinedHabitRow.doneToday ? 0.58 : 1.0
                                color: combinedHabitRow.doneToday
                                       ? VitrailTokens.color("muted", "#9aa0a6")
                                       : VitrailTokens.color("foreground", "#e2e2e9")
                                elide: Text.ElideRight
                                text: Greeting.habitLabel(combinedHabitRow.modelData, root.t)
                            }

                            Row {
                                visible: root.showWeekDots
                                Layout.alignment: Qt.AlignVCenter
                                spacing: 3

                                Repeater {
                                    model: combinedHabitRow.dots

                                    delegate: Rectangle {
                                        required property var modelData

                                        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
                                        width: modelData.isToday ? 7 : 6
                                        height: width
                                        radius: width / 2
                                        color: modelData.done
                                               ? VitrailTokens.color("primary", "#a8c7fa")
                                               : VitrailTokens.solid("foreground", 0.15)
                                        border.width: modelData.isToday && !modelData.done ? 1 : 0
                                        border.color: VitrailTokens.color("primary", "#a8c7fa")
                                    }
                                }
                            }

                            RowLayout {
                                visible: root.showStreak && combinedHabitRow.streak > 0
                                Layout.alignment: Qt.AlignVCenter
                                spacing: 2

                                VitrailIcon {
                                    pixelSize: 12
                                    container: false
                                    icon: "bolt"
                                    color: combinedHabitRow.doneToday
                                           ? VitrailTokens.color("primary", "#a8c7fa")
                                           : VitrailTokens.color("muted", "#9aa0a6")
                                }

                                VitrailText {
                                    variant: "label"
                                    family: root.fontFamily
                                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                                    italic: root.italic
                                    color: combinedHabitRow.doneToday
                                           ? VitrailTokens.color("primary", "#a8c7fa")
                                           : VitrailTokens.color("muted", "#9aa0a6")
                                    text: combinedHabitRow.streak + "d"
                                }
                            }

                            VitrailButton {
                                objectName: "habitRemove-" + combinedHabitRow.modelData.id
                                visible: root.interactive && combinedRowHover.hovered
                                variant: "plain"
                                tone: "secondary"
                                size: "sm"
                                icon: "close"
                                onClicked: root.habitRemoved(combinedHabitRow.modelData.id)
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    visible: root.interactive && root.habits.length < Greeting.MAX_HABITS
                    spacing: VitrailTokens.gap("xs")

                    VitrailButton {
                        objectName: root.effectiveStyle === "combined" ? "habitAddOpen" : ""
                        visible: !root.addingHabit
                        variant: "plain"
                        tone: "primary"
                        size: "sm"
                        icon: "add"
                        text: root.t("greeting.habits.addPlaceholder")
                        onClicked: {
                            root.addingHabit = true
                            combinedAddField.forceActiveFocus()
                        }
                    }

                    VitrailField {
                        id: combinedAddField

                        objectName: root.effectiveStyle === "combined" ? "habitAddField" : ""
                        Layout.fillWidth: true
                        visible: root.addingHabit
                        size: "sm"
                        placeholder: root.t("greeting.habits.addPlaceholder")
                        onAccepted: root.submitNewHabit(combinedAddField)
                        onEscaped: {
                            combinedAddField.text = ""
                            root.addingHabit = false
                        }
                    }

                    VitrailButton {
                        objectName: root.effectiveStyle === "combined" ? "habitAddSubmit" : ""
                        visible: root.addingHabit
                        variant: "tonal"
                        tone: "primary"
                        size: "sm"
                        icon: "check"
                        onClicked: root.submitNewHabit(combinedAddField)
                    }

                    VitrailButton {
                        visible: root.addingHabit
                        variant: "plain"
                        tone: "secondary"
                        size: "sm"
                        icon: "close"
                        onClicked: {
                            combinedAddField.text = ""
                            root.addingHabit = false
                        }
                    }
                }
            }
        }
    }

    // --- Greeting-only style -------------------------------------------------
    Item {
        id: greetingBox

        objectName: "desktopGreetingOnly"
        anchors.fill: parent
        visible: root.effectiveStyle === "greeting"
        implicitWidth: 340
        implicitHeight: greetingCol.implicitHeight + 2 * root.pad

        Rectangle {
            anchors.fill: parent
            radius: VitrailTokens.radius
            opacity: Math.max(0, Math.min(1, root.bgOpacity))
            color: VitrailTokens.color("surface", "#1d2024")
            border.width: 1
            border.color: VitrailTokens.solid("foreground", 0.14)
        }

        ColumnLayout {
            id: greetingCol

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: root.pad
            spacing: VitrailTokens.gap("sm")

            RowLayout {
                Layout.fillWidth: true
                spacing: VitrailTokens.gap("sm")

                Rectangle {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: root.badgeSize + 4
                    implicitHeight: root.badgeSize + 4
                    radius: width / 2
                    color: Qt.alpha(VitrailTokens.color("primary", "#a8c7fa"), 0.18)

                    VitrailIcon {
                        anchors.centerIn: parent
                        pixelSize: root.size === "lg" ? 20 : 18
                        container: false
                        icon: Greeting.periodIcon(root.now)
                        color: VitrailTokens.color("primary", "#a8c7fa")
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    VitrailText {
                        objectName: "greetingOnlyHeadline"
                        Layout.fillWidth: true
                        variant: root.size === "lg" ? "display" : "title"
                        family: root.fontFamily
                        fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                        italic: root.italic
                        elide: Text.ElideRight
                        text: root.headlineText
                    }

                    VitrailText {
                        objectName: "greetingOnlySummary"
                        Layout.fillWidth: true
                        visible: root.showSummary && !root.privacyMasked && root.summaryText !== ""
                        variant: "label"
                        family: root.fontFamily
                        fontWeight: root.fontWeight
                        italic: root.italic
                        color: VitrailTokens.color("muted", "#9aa0a6")
                        elide: Text.ElideRight
                        text: root.summaryText
                    }
                }
            }

            Rectangle {
                visible: root.showStreak && !root.privacyMasked && root.progress.total > 0
                Layout.fillWidth: true
                implicitHeight: onlyPillCol.implicitHeight + 2 * VitrailTokens.gap("xs")
                radius: Math.round(VitrailTokens.radius * 0.75)
                color: VitrailTokens.solid("foreground", 0.05)

                ColumnLayout {
                    id: onlyPillCol

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: VitrailTokens.gap("sm")
                    anchors.rightMargin: VitrailTokens.gap("sm")
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("xs")

                        VitrailIcon {
                            pixelSize: 14
                            container: false
                            icon: root.allDone ? "done_all" : "task_alt"
                            color: VitrailTokens.color("primary", "#a8c7fa")
                        }

                        VitrailText {
                            Layout.fillWidth: true
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                            italic: root.italic
                            text: root.t("greeting.habits.title")
                        }

                        VitrailText {
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                            italic: root.italic
                            color: VitrailTokens.color("primary", "#a8c7fa")
                            text: root.progress.done + "/" + root.progress.total
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 4
                        radius: 2
                        color: VitrailTokens.solid("foreground", 0.12)

                        Rectangle {
                            height: parent.height
                            width: parent.width * root.progress.ratio
                            radius: 2
                            color: VitrailTokens.color("primary", "#a8c7fa")

                            Behavior on width {
                                NumberAnimation {
                                    duration: VitrailTokens.duration("fast")
                                    easing.type: Easing.OutCubic
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // --- Habits-only style ---------------------------------------------------
    Item {
        id: habitsBox

        objectName: "desktopHabitsOnly"
        anchors.fill: parent
        visible: root.effectiveStyle === "habits"
        implicitWidth: 340
        implicitHeight: habitsCol.implicitHeight + 2 * root.pad

        Rectangle {
            anchors.fill: parent
            radius: VitrailTokens.radius
            opacity: Math.max(0, Math.min(1, root.bgOpacity))
            color: VitrailTokens.color("surface", "#1d2024")
            border.width: 1
            border.color: VitrailTokens.solid("foreground", 0.14)
        }

        ColumnLayout {
            id: habitsCol

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: root.pad
            spacing: VitrailTokens.gap("sm")

            RowLayout {
                Layout.fillWidth: true
                spacing: VitrailTokens.gap("sm")

                Rectangle {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: root.badgeSize
                    implicitHeight: root.badgeSize
                    radius: width / 2
                    color: Qt.alpha(VitrailTokens.color("primary", "#a8c7fa"), 0.18)

                    VitrailIcon {
                        anchors.centerIn: parent
                        pixelSize: 16
                        container: false
                        icon: root.allDone ? "done_all" : "task_alt"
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
                    text: root.t("greeting.habits.title")
                }

                VitrailText {
                    visible: !root.privacyMasked && root.progress.total > 0
                    variant: "label"
                    family: root.fontFamily
                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                    italic: root.italic
                    color: VitrailTokens.color("primary", "#a8c7fa")
                    text: root.progress.done + "/" + root.progress.total
                }

                VitrailButton {
                    objectName: root.effectiveStyle === "habits" ? "habitAddOpen" : ""
                    visible: root.interactive && !root.privacyMasked
                             && !root.addingHabit && root.habits.length < Greeting.MAX_HABITS
                    variant: "tonal"
                    tone: "primary"
                    size: "sm"
                    icon: "add"
                    onClicked: {
                        root.addingHabit = true
                        habitsAddField.forceActiveFocus()
                    }
                }
            }

            Rectangle {
                visible: !root.privacyMasked && root.progress.total > 0
                Layout.fillWidth: true
                implicitHeight: 4
                radius: 2
                color: VitrailTokens.solid("foreground", 0.12)

                Rectangle {
                    height: parent.height
                    width: parent.width * root.progress.ratio
                    radius: 2
                    color: VitrailTokens.color("primary", "#a8c7fa")

                    Behavior on width {
                        NumberAnimation {
                            duration: VitrailTokens.duration("fast")
                            easing.type: Easing.OutCubic
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                visible: !root.privacyMasked
                spacing: VitrailTokens.gap("xs")

                VitrailText {
                    Layout.fillWidth: true
                    visible: root.habits.length === 0
                    variant: "label"
                    family: root.fontFamily
                    fontWeight: root.fontWeight
                    italic: root.italic
                    color: VitrailTokens.color("muted", "#9aa0a6")
                    text: root.t("greeting.habits.empty")
                }

                Repeater {
                    model: root.effectiveStyle === "habits" ? root.habits : []

                    delegate: Item {
                        id: habitsOnlyRow

                        required property var modelData

                        readonly property bool doneToday: Greeting.isDoneOn(habitsOnlyRow.modelData, root.todayIso)
                        readonly property int streak: Greeting.streakCount(habitsOnlyRow.modelData, root.todayIso)
                        readonly property var dots: root.showWeekDots
                                                    ? Greeting.weekDots(habitsOnlyRow.modelData, root.todayIso, root.language)
                                                    : []

                        objectName: "habitRow-" + habitsOnlyRow.modelData.id
                        Layout.fillWidth: true
                        implicitHeight: Math.max(28, habitsOnlyLayout.implicitHeight + 4)

                        HoverHandler {
                            id: habitsOnlyHover
                            enabled: root.interactive
                        }

                        RowLayout {
                            id: habitsOnlyLayout

                            anchors.fill: parent
                            spacing: VitrailTokens.gap("xs")

                            Rectangle {
                                objectName: "habitToggle-" + habitsOnlyRow.modelData.id
                                Layout.alignment: Qt.AlignVCenter
                                implicitWidth: 24
                                implicitHeight: 24
                                radius: 12
                                color: habitsOnlyRow.doneToday
                                       ? VitrailTokens.color("primary", "#a8c7fa")
                                       : VitrailTokens.solid("foreground", habitsOnlyToggleHover.hovered ? 0.10 : 0.04)
                                border.width: 1
                                border.color: habitsOnlyRow.doneToday
                                              ? VitrailTokens.color("primary", "#a8c7fa")
                                              : VitrailTokens.solid("foreground", 0.22)

                                Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                                VitrailIcon {
                                    anchors.centerIn: parent
                                    pixelSize: 14
                                    container: false
                                    icon: habitsOnlyRow.doneToday ? "check" : habitsOnlyRow.modelData.icon
                                    color: habitsOnlyRow.doneToday
                                           ? VitrailTokens.color("accentForeground", "#002f65")
                                           : VitrailTokens.color("muted", "#9aa0a6")
                                }

                                HoverHandler {
                                    id: habitsOnlyToggleHover
                                    enabled: root.interactive
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    enabled: root.interactive
                                    cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: if (root.interactive) root.habitToggled(habitsOnlyRow.modelData.id)
                                }
                            }

                            VitrailText {
                                Layout.fillWidth: true
                                variant: root.size === "lg" ? "body" : "content"
                                family: root.fontFamily
                                fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                                italic: root.italic
                                font.strikeout: habitsOnlyRow.doneToday
                                opacity: habitsOnlyRow.doneToday ? 0.58 : 1.0
                                color: habitsOnlyRow.doneToday
                                       ? VitrailTokens.color("muted", "#9aa0a6")
                                       : VitrailTokens.color("foreground", "#e2e2e9")
                                elide: Text.ElideRight
                                text: Greeting.habitLabel(habitsOnlyRow.modelData, root.t)
                            }

                            Row {
                                visible: root.showWeekDots
                                Layout.alignment: Qt.AlignVCenter
                                spacing: 3

                                Repeater {
                                    model: habitsOnlyRow.dots

                                    delegate: Rectangle {
                                        required property var modelData

                                        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
                                        width: modelData.isToday ? 7 : 6
                                        height: width
                                        radius: width / 2
                                        color: modelData.done
                                               ? VitrailTokens.color("primary", "#a8c7fa")
                                               : VitrailTokens.solid("foreground", 0.15)
                                        border.width: modelData.isToday && !modelData.done ? 1 : 0
                                        border.color: VitrailTokens.color("primary", "#a8c7fa")
                                    }
                                }
                            }

                            RowLayout {
                                visible: root.showStreak && habitsOnlyRow.streak > 0
                                Layout.alignment: Qt.AlignVCenter
                                spacing: 2

                                VitrailIcon {
                                    pixelSize: 12
                                    container: false
                                    icon: "bolt"
                                    color: habitsOnlyRow.doneToday
                                           ? VitrailTokens.color("primary", "#a8c7fa")
                                           : VitrailTokens.color("muted", "#9aa0a6")
                                }

                                VitrailText {
                                    variant: "label"
                                    family: root.fontFamily
                                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                                    italic: root.italic
                                    color: habitsOnlyRow.doneToday
                                           ? VitrailTokens.color("primary", "#a8c7fa")
                                           : VitrailTokens.color("muted", "#9aa0a6")
                                    text: habitsOnlyRow.streak + "d"
                                }
                            }

                            VitrailButton {
                                objectName: "habitRemove-" + habitsOnlyRow.modelData.id
                                visible: root.interactive && habitsOnlyHover.hovered
                                variant: "plain"
                                tone: "secondary"
                                size: "sm"
                                icon: "close"
                                onClicked: root.habitRemoved(habitsOnlyRow.modelData.id)
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    visible: root.interactive && root.addingHabit && root.habits.length < Greeting.MAX_HABITS
                    spacing: VitrailTokens.gap("xs")

                    VitrailField {
                        id: habitsAddField

                        objectName: root.effectiveStyle === "habits" ? "habitAddField" : ""
                        Layout.fillWidth: true
                        size: "sm"
                        placeholder: root.t("greeting.habits.addPlaceholder")
                        onAccepted: root.submitNewHabit(habitsAddField)
                        onEscaped: {
                            habitsAddField.text = ""
                            root.addingHabit = false
                        }
                    }

                    VitrailButton {
                        objectName: root.effectiveStyle === "habits" ? "habitAddSubmit" : ""
                        variant: "tonal"
                        tone: "primary"
                        size: "sm"
                        icon: "check"
                        onClicked: root.submitNewHabit(habitsAddField)
                    }

                    VitrailButton {
                        variant: "plain"
                        tone: "secondary"
                        size: "sm"
                        icon: "close"
                        onClicked: {
                            habitsAddField.text = ""
                            root.addingHabit = false
                        }
                    }
                }
            }
        }
    }
}
