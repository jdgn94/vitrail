pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import ".."
import "../kit"
import "../kit/base"
import "../lock/lock.js" as Lock
import "../screensaver/screensaver.js" as ScreensaverJS

// Right-side floating rounded M3E drawer for the Studio Editor's Screensaver
// surface: enable toggle, 10-style grid, monitor scope, color palette, idle
// delay, animation speed, clock overlay, and lock-on-wake switch.
Rectangle {
    id: root

    property var strings: ({})
    property var prefs: ({})
    property bool busy: false
    property var pending: ({})

    signal prefChanged(string key, var value)
    signal closeRequested()

    readonly property bool ssEnabled: root.boolVal("screensaverEnabled", false)
    readonly property string ssStyle: String(root.val("screensaverStyle", "asciiMorph"))
    readonly property string ssScope: String(root.val("screensaverScope", "static"))
    readonly property string ssPalette: String(root.val("screensaverPalette", "theme"))
    readonly property int ssTimeout: Math.max(VitrailTokens.ranges.screensaverTimeout.min,
                                              Math.min(VitrailTokens.ranges.screensaverTimeout.max,
                                                       Math.round(root.numVal("screensaverTimeout",
                                                                              VitrailTokens.ranges.screensaverTimeout.value))))
    readonly property real ssSpeed: Math.max(VitrailTokens.ranges.screensaverSpeed.min,
                                             Math.min(VitrailTokens.ranges.screensaverSpeed.max,
                                                      root.numVal("screensaverSpeed",
                                                                  VitrailTokens.ranges.screensaverSpeed.value)))
    readonly property bool ssShowClock: root.boolVal("screensaverShowClock", true)
    readonly property bool ssLockOnWake: root.boolVal("screensaverLockOnWake", false)

    implicitWidth: 344
    implicitHeight: Math.min(720, header.implicitHeight + contentCol.implicitHeight + 3 * VitrailTokens.gap("md"))
    radius: Math.round(VitrailTokens.radius * 1.25)
    color: VitrailTokens.solid("surface", 0.96)
    border.width: 1
    border.color: VitrailTokens.solid("foreground", 0.14)
    clip: true

    onPrefsChanged: {
        var next = Object.assign({}, root.pending)
        var changed = false
        for (var key in next) {
            if (root.prefs && String(next[key]) === String(root.prefs[key])) {
                delete next[key]
                changed = true
            }
        }
        if (changed)
            root.pending = next
    }

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    function val(key, fallback) {
        if (root.pending[key] !== undefined)
            return root.pending[key]
        var value = root.prefs ? root.prefs[key] : undefined
        return value === undefined || value === "" ? fallback : value
    }

    function boolVal(key, fallback) {
        var value = root.val(key, undefined)
        if (value === undefined)
            return fallback
        if (typeof value === "boolean")
            return value
        return String(value).toLowerCase() === "true"
    }

    function numVal(key, fallback) {
        var value = Number(root.val(key, fallback))
        return isFinite(value) ? value : fallback
    }

    function emitPref(key, value) {
        var next = Object.assign({}, root.pending)
        next[key] = value
        root.pending = next
        root.prefChanged(key, value)
    }

    function styleLabelKey(styleId) {
        for (var i = 0; i < ScreensaverJS.STYLES.length; i++) {
            if (ScreensaverJS.STYLES[i].id === styleId)
                return ScreensaverJS.STYLES[i].labelKey
        }
        return "screensaver.style.asciiMorph"
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: VitrailTokens.gap("md")
        spacing: VitrailTokens.gap("sm")

        PopupHeader {
            id: header

            icon: "auto_awesome"
            title: root.t("bar.section.screensaver")
            subtitle: (root.ssEnabled ? root.t("studio.dock.enabled") : root.t("fonts.design.off"))
                      + " · " + root.t(root.styleLabelKey(root.ssStyle))

            VitrailButton {
                objectName: "studioScreensaverClose"
                variant: "plain"
                size: "sm"
                icon: "close"
                enabled: !root.busy
                onClicked: root.closeRequested()
            }
        }

        Flickable {
            id: scroller

            objectName: "studioScreensaverScroller"
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: contentCol.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            ColumnLayout {
                id: contentCol

                width: scroller.width > 0 ? scroller.width : root.implicitWidth - 2 * VitrailTokens.gap("md")
                spacing: VitrailTokens.gap("sm")

                // 1. Enable switch
                VitrailSettingRow {
                    icon: "auto_awesome"
                    label: root.t("screensaver.enabled")
                    description: root.t("screensaver.enabled.help")

                    VitrailSwitch {
                        objectName: "studioScreensaverEnabled"
                        enabled: !root.busy
                        checked: root.ssEnabled
                        onToggled: (value) => root.emitPref("screensaverEnabled", value)
                    }
                }

                // 2. Idle delay selector
                VitrailSelect {
                    objectName: "studioScreensaverTimeout"
                    Layout.fillWidth: true
                    enabled: !root.busy && root.ssEnabled
                    label: root.t("screensaver.timeout")
                    options: Lock.timerOptions(Lock.SCREENSAVER_TIMEOUTS)
                    current: Lock.nearestPresetKey(root.ssTimeout, Lock.SCREENSAVER_TIMEOUTS)
                    onSelected: (key) => root.emitPref("screensaverTimeout", Number(key))
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: VitrailTokens.solid("foreground", VitrailTokens.popup.dividerAlpha)
                }

                // 3. Style selector grid
                VitrailText {
                    Layout.fillWidth: true
                    Layout.topMargin: VitrailTokens.gap("xs")
                    variant: "label"
                    fontWeight: "demibold"
                    opacity: 0.8
                    text: root.t("screensaver.style")
                }

                GridLayout {
                    objectName: "studioScreensaverStyles"
                    columns: 2
                    Layout.fillWidth: true
                    rowSpacing: VitrailTokens.gap("xs")
                    columnSpacing: VitrailTokens.gap("xs")

                    Repeater {
                        model: ScreensaverJS.STYLES

                        delegate: Rectangle {
                            id: styleTile

                            required property var modelData

                            readonly property bool active: root.ssStyle === styleTile.modelData.id

                            objectName: "studioScreensaverStyle-" + styleTile.modelData.id
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            implicitHeight: 48
                            radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                            color: styleTile.active
                                   ? VitrailTokens.solid("primary", 0.22)
                                   : VitrailTokens.solid("foreground", styleTileHover.hovered
                                                                       ? VitrailTokens.popup.cardHoverAlpha
                                                                       : VitrailTokens.popup.cardFillAlpha)
                            border.width: 1
                            border.color: styleTile.active
                                          ? VitrailTokens.color("primary")
                                          : (styleTileHover.hovered
                                             ? VitrailTokens.solid("foreground", VitrailTokens.popup.cardHoverBorderAlpha)
                                             : VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha))

                            Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                            Behavior on border.color { ColorAnimation { duration: VitrailTokens.duration("fast") } }

                            HoverHandler {
                                id: styleTileHover
                                enabled: !root.busy
                                cursorShape: Qt.PointingHandCursor
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: VitrailTokens.gap("sm")
                                spacing: VitrailTokens.gap("xs")

                                VitrailIcon {
                                    icon: styleTile.modelData.icon
                                    size: "sm"
                                    tone: styleTile.active ? "primary" : "muted"
                                }

                                VitrailText {
                                    Layout.fillWidth: true
                                    variant: "label"
                                    fontWeight: styleTile.active ? "demibold" : "medium"
                                    elide: Text.ElideRight
                                    text: root.t(styleTile.modelData.labelKey)
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                enabled: !root.busy
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.emitPref("screensaverStyle", styleTile.modelData.id)
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: VitrailTokens.solid("foreground", VitrailTokens.popup.dividerAlpha)
                }

                // 4. Monitor scope
                VitrailText {
                    Layout.fillWidth: true
                    Layout.topMargin: VitrailTokens.gap("xs")
                    variant: "label"
                    fontWeight: "demibold"
                    opacity: 0.8
                    text: root.t("screensaver.scope")
                }

                VitrailSegmented {
                    objectName: "studioScreensaverScope"
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    Layout.preferredWidth: 1
                    enabled: !root.busy
                    options: [
                        { key: "static", icon: "monitor", label: root.t("screensaver.scope.static") },
                        { key: "all", icon: "grid_view", label: root.t("screensaver.scope.all") }
                    ]
                    current: root.ssScope
                    onSelected: (key) => root.emitPref("screensaverScope", key)
                }

                // 5. Color palette
                VitrailText {
                    Layout.fillWidth: true
                    Layout.topMargin: VitrailTokens.gap("xs")
                    variant: "label"
                    fontWeight: "demibold"
                    opacity: 0.8
                    text: root.t("screensaver.palette")
                }

                VitrailSegmented {
                    objectName: "studioScreensaverPalette"
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    Layout.preferredWidth: 1
                    enabled: !root.busy
                    options: [
                        { key: "theme", label: root.t("screensaver.palette.theme") },
                        { key: "mono", label: root.t("screensaver.palette.mono") },
                        { key: "vivid", label: root.t("screensaver.palette.vivid") }
                    ]
                    current: root.ssPalette
                    onSelected: (key) => root.emitPref("screensaverPalette", key)
                }

                // 6. Animation speed slider
                VitrailSlider {
                    objectName: "studioScreensaverSpeed"
                    Layout.fillWidth: true
                    size: "sm"
                    decimals: 2
                    enabled: !root.busy
                    label: root.t("screensaver.speed")
                    suffix: "×"
                    from: VitrailTokens.ranges.screensaverSpeed.min
                    to: VitrailTokens.ranges.screensaverSpeed.max
                    stepSize: VitrailTokens.ranges.screensaverSpeed.step
                    value: root.ssSpeed
                    onMoved: (value) => root.emitPref("screensaverSpeed", Math.round(value * 100) / 100)
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: VitrailTokens.solid("foreground", VitrailTokens.popup.dividerAlpha)
                }

                // 7. Show clock & date switch
                VitrailSettingRow {
                    icon: "schedule"
                    label: root.t("screensaver.showClock")

                    VitrailSwitch {
                        objectName: "studioScreensaverShowClock"
                        enabled: !root.busy
                        checked: root.ssShowClock
                        onToggled: (value) => root.emitPref("screensaverShowClock", value)
                    }
                }

                // 8. Lock on wake switch
                VitrailSettingRow {
                    icon: "lock"
                    label: root.t("screensaver.lockOnWake")

                    VitrailSwitch {
                        objectName: "studioScreensaverLockOnWake"
                        enabled: !root.busy
                        checked: root.ssLockOnWake
                        onToggled: (value) => root.emitPref("screensaverLockOnWake", value)
                    }
                }
            }
        }
    }

    // Global busy lock overlay
    Item {
        id: busyOverlay

        objectName: "studioScreensaverBusyOverlay"
        anchors.fill: parent
        z: 50
        visible: root.busy

        Rectangle {
            anchors.fill: parent
            radius: root.radius
            color: Qt.alpha(VitrailTokens.color("surface"), 0.72)
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            preventStealing: true
        }

        VitrailBusy {
            anchors.centerIn: parent
            running: root.busy
            contained: true
        }
    }
}
