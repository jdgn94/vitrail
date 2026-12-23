pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import "../kit"
import "../kit/base"
import "../battery/battery.js" as Battery

// Lockscreen & AOD exclusive widget L2 (charging): battery charging status
// pill, radial ring, or linear bar with fast-charging detection, ETA, optional
// only-when-charging visibility, pure monochrome AOD rendering, and Studio preview.
Item {
    id: root

    property var mainBattery: ({})
    property var strings: ({})
    property string size: "md"
    property string variant: ""
    property real bgOpacity: 1.0
    property bool onlyWhenCharging: false
    property bool showEta: true
    property bool monochrome: false
    property bool previewSample: false
    property string fontFamily: ""
    property string fontWeight: ""
    property bool italic: false

    readonly property bool hasRealBattery: !!(root.mainBattery && root.mainBattery.present)
    readonly property bool usingSample: root.previewSample && !root.hasRealBattery
    readonly property var sourceBattery: root.usingSample
                                         ? ({ present: true, percentage: 78, state: "charging", timeToEmpty: 24, powerRate: 45 })
                                         : (root.mainBattery || ({}))
    readonly property int pct: {
        var value = Battery.percentage(root.sourceBattery)
        return value === null ? 0 : value
    }
    readonly property bool hasPercent: Battery.percentage(root.sourceBattery) !== null
    readonly property string batState: String(root.sourceBattery.state || "unknown")
    readonly property bool isCharging: root.batState === "charging" || root.batState === "pending"
    readonly property bool isFull: root.batState === "full"
    readonly property real powerRate: {
        var n = Number(root.sourceBattery.powerRate)
        return isFinite(n) && n > 0 ? n : 0
    }
    readonly property bool isFastCharging: root.isCharging && root.powerRate >= 30
    readonly property string effectiveStyle: (root.variant === "ring" || root.variant === "bar") ? root.variant : "pill"
    readonly property bool shown: root.previewSample
                                  || (root.hasRealBattery && (!root.onlyWhenCharging || root.isCharging || root.isFull))
    readonly property real clampedBgOpacity: Math.max(0, Math.min(1, root.bgOpacity))
    readonly property real padX: root.size === "sm" ? VitrailTokens.gap("sm")
                               : (root.size === "lg" ? VitrailTokens.gap("lg") : VitrailTokens.gap("md"))
    readonly property real padY: root.size === "sm" ? VitrailTokens.gap("xs")
                               : (root.size === "lg" ? VitrailTokens.gap("md") : VitrailTokens.gap("sm"))
    readonly property real ringDiameter: root.size === "sm" ? 56 : (root.size === "lg" ? 76 : 66)
    readonly property string iconName: root.isFastCharging ? "bolt"
                                     : (root.isCharging ? "battery_charging_full"
                                        : (root.isFull ? "battery_full"
                                           : Battery.glyph({ percentage: root.hasPercent ? root.pct : null, state: root.batState })))
    readonly property string toneName: root.isCharging || root.isFull ? "primary"
                                     : (root.hasPercent && root.pct < 20 ? "error"
                                        : (root.hasPercent && root.pct < 35 ? "warning" : "primary"))
    readonly property string stateLabel: root.isFastCharging ? root.t("charging.fast")
                                       : (root.isCharging ? root.t("battery.charging")
                                          : (root.isFull ? root.t("battery.full")
                                             : (root.batState === "discharging" ? root.t("battery.discharging")
                                                : root.t("battery.unknown"))))
    readonly property string etaLabel: {
        if (!root.showEta)
            return ""
        var mins = Number(root.sourceBattery.timeToEmpty || 0)
        if (!isFinite(mins) || mins <= 0)
            return ""
        var duration = Battery.durationText(mins, root.strings)
        if (duration === "")
            return ""
        if (root.isCharging)
            return root.t("battery.untilFull").replace("%1", duration)
        if (root.batState === "discharging")
            return root.t("battery.remaining").replace("%1", duration)
        return ""
    }
    readonly property string subtitleText: root.etaLabel !== "" ? (root.stateLabel + " · " + root.etaLabel) : root.stateLabel
    readonly property color fgColor: root.monochrome
                                     ? "#ffffff"
                                     : VitrailTokens.color("foreground", "#e2e2e9")
    readonly property color mutedColor: root.monochrome
                                        ? Qt.rgba(1, 1, 1, 0.72)
                                        : VitrailTokens.color("muted", "#9aa0a6")
    readonly property color accentColor: root.monochrome
                                         ? "#ffffff"
                                         : (root.toneName === "error" ? VitrailTokens.color("error", "#ffb4ab")
                                            : (root.toneName === "warning" ? VitrailTokens.color("warning", "#f6c96c")
                                               : VitrailTokens.color("primary", "#a8c7fa")))
    readonly property color bgColor: root.monochrome
                                     ? "#000000"
                                     : VitrailTokens.color("surface", "#1d2024")
    readonly property color borderColor: root.monochrome
                                         ? Qt.rgba(1, 1, 1, 0.30)
                                         : VitrailTokens.solid("foreground", 0.14)

    implicitWidth: root.effectiveStyle === "pill"
                   ? Math.min(360, Math.max(168, pillRow.implicitWidth + 2 * root.padX))
                   : (root.size === "sm" ? 236 : (root.size === "lg" ? 320 : 280))
    implicitHeight: root.shown
                    ? ((root.effectiveStyle === "pill" ? pillRow.implicitHeight
                        : (root.effectiveStyle === "ring" ? ringRow.implicitHeight : barCol.implicitHeight))
                       + 2 * root.padY)
                    : 0
    visible: root.shown

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    Rectangle {
        id: cardBg

        objectName: "desktopChargingBg"
        anchors.fill: parent
        visible: opacity > 0.01
        opacity: root.clampedBgOpacity
        radius: root.effectiveStyle === "pill" ? Math.min(height / 2, 36) : VitrailTokens.radius
        color: root.bgColor
        border.width: opacity > 0.05 ? 1 : 0
        border.color: root.borderColor

        Behavior on opacity {
            enabled: !root.monochrome
            NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
        }
    }

    // --- Style: pill --------------------------------------------------------
    RowLayout {
        id: pillRow

        visible: root.effectiveStyle === "pill"
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: root.padX
        anchors.rightMargin: root.padX
        spacing: VitrailTokens.gap("sm")

        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            width: root.size === "sm" ? 28 : (root.size === "lg" ? 36 : 32)
            height: width
            radius: width / 2
            color: root.monochrome
                   ? Qt.rgba(1, 1, 1, 0.14)
                   : Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.20)

            VitrailIcon {
                anchors.centerIn: parent
                icon: root.iconName
                pixelSize: root.size === "sm" ? 16 : (root.size === "lg" ? 20 : 18)
                container: false
                color: root.accentColor
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1

            RowLayout {
                Layout.fillWidth: true
                spacing: VitrailTokens.gap("xs")

                VitrailText {
                    id: pillPct

                    objectName: root.effectiveStyle === "pill" ? "desktopChargingPercent" : ""
                    variant: root.size === "sm" ? "body" : "subtitle"
                    family: root.fontFamily
                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                    italic: root.italic
                    color: root.fgColor
                    text: root.hasPercent ? (root.pct + "%") : "--"
                }

                VitrailText {
                    visible: root.powerRate > 0 && root.isCharging
                    variant: "label"
                    color: root.accentColor
                    text: Math.round(root.powerRate) + " W"
                }
            }

            VitrailText {
                objectName: root.effectiveStyle === "pill" ? "desktopChargingState" : ""
                Layout.fillWidth: true
                variant: "label"
                family: root.fontFamily
                fontWeight: root.fontWeight
                italic: root.italic
                color: root.mutedColor
                elide: Text.ElideRight
                maximumLineCount: 1
                text: root.subtitleText
            }
        }
    }

    // --- Style: ring --------------------------------------------------------
    RowLayout {
        id: ringRow

        visible: root.effectiveStyle === "ring"
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: root.padX
        anchors.rightMargin: root.padX
        spacing: VitrailTokens.gap("md")

        Item {
            objectName: "desktopChargingRing"
            Layout.alignment: Qt.AlignVCenter
            width: root.ringDiameter
            height: root.ringDiameter
            implicitWidth: root.ringDiameter
            implicitHeight: root.ringDiameter

            VitrailRing {
                anchors.fill: parent
                visible: !root.monochrome
                startAngle: -90
                sweepSpan: 360
                strokeWidth: root.size === "sm" ? 5 : (root.size === "lg" ? 7 : 6)
                value: root.hasPercent ? root.pct / 100 : 0
                tone: root.toneName
            }

            Shape {
                id: monoRing

                anchors.fill: parent
                visible: root.monochrome
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    fillColor: "transparent"
                    strokeWidth: root.size === "sm" ? 5 : (root.size === "lg" ? 7 : 6)
                    strokeColor: Qt.rgba(1, 1, 1, 0.22)
                    capStyle: ShapePath.RoundCap

                    PathAngleArc {
                        centerX: monoRing.width / 2
                        centerY: monoRing.height / 2
                        radiusX: Math.max(4, monoRing.width / 2 - 4)
                        radiusY: Math.max(4, monoRing.height / 2 - 4)
                        startAngle: -90
                        sweepAngle: 360
                    }
                }

                ShapePath {
                    fillColor: "transparent"
                    strokeWidth: root.size === "sm" ? 5 : (root.size === "lg" ? 7 : 6)
                    strokeColor: "#ffffff"
                    capStyle: ShapePath.RoundCap

                    PathAngleArc {
                        centerX: monoRing.width / 2
                        centerY: monoRing.height / 2
                        radiusX: Math.max(4, monoRing.width / 2 - 4)
                        radiusY: Math.max(4, monoRing.height / 2 - 4)
                        startAngle: -90
                        sweepAngle: (root.hasPercent ? root.pct / 100 : 0) * 360
                    }
                }
            }

            VitrailIcon {
                anchors.centerIn: parent
                icon: root.iconName
                pixelSize: root.size === "sm" ? 20 : (root.size === "lg" ? 26 : 22)
                container: false
                color: root.accentColor
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            RowLayout {
                Layout.fillWidth: true
                spacing: VitrailTokens.gap("xs")

                VitrailText {
                    objectName: root.effectiveStyle === "ring" ? "desktopChargingPercent" : ""
                    variant: root.size === "sm" ? "subtitle" : "title"
                    family: root.fontFamily
                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                    italic: root.italic
                    color: root.fgColor
                    text: root.hasPercent ? (root.pct + "%") : "--"
                }

                VitrailText {
                    visible: root.powerRate > 0 && root.isCharging
                    variant: "label"
                    color: root.accentColor
                    text: Math.round(root.powerRate) + " W"
                }
            }

            VitrailText {
                objectName: root.effectiveStyle === "ring" ? "desktopChargingState" : ""
                Layout.fillWidth: true
                variant: "label"
                family: root.fontFamily
                fontWeight: root.fontWeight
                italic: root.italic
                color: root.mutedColor
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                text: root.subtitleText
            }
        }
    }

    // --- Style: bar ---------------------------------------------------------
    ColumnLayout {
        id: barCol

        visible: root.effectiveStyle === "bar"
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: root.padX
        anchors.rightMargin: root.padX
        spacing: VitrailTokens.gap("xs")

        RowLayout {
            Layout.fillWidth: true
            spacing: VitrailTokens.gap("xs")

            VitrailIcon {
                Layout.alignment: Qt.AlignVCenter
                icon: root.iconName
                pixelSize: root.size === "sm" ? 16 : 18
                container: false
                color: root.accentColor
            }

            VitrailText {
                objectName: root.effectiveStyle === "bar" ? "desktopChargingPercent" : ""
                variant: root.size === "sm" ? "body" : "subtitle"
                family: root.fontFamily
                fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                italic: root.italic
                color: root.fgColor
                text: root.hasPercent ? (root.pct + "%") : "--"
            }

            Item { Layout.fillWidth: true }

            VitrailText {
                visible: root.powerRate > 0 && root.isCharging
                variant: "label"
                color: root.accentColor
                text: Math.round(root.powerRate) + " W"
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: root.size === "sm" ? 6 : (root.size === "lg" ? 10 : 8)
            radius: implicitHeight / 2
            color: root.monochrome ? Qt.rgba(1, 1, 1, 0.22) : VitrailTokens.solid("foreground", 0.12)

            Rectangle {
                objectName: "desktopChargingBarFill"
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: Math.max(0, Math.min(parent.width, parent.width * (root.hasPercent ? root.pct / 100 : 0)))
                radius: parent.radius
                color: root.accentColor

                Behavior on width {
                    enabled: !root.monochrome
                    NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
                }
            }
        }

        VitrailText {
            objectName: root.effectiveStyle === "bar" ? "desktopChargingState" : ""
            Layout.fillWidth: true
            variant: "label"
            family: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            color: root.mutedColor
            elide: Text.ElideRight
            maximumLineCount: 1
            text: root.subtitleText
        }
    }
}
