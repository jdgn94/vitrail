pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../notifications/groups.js" as Groups

// Lockscreen & AOD exclusive widget L6 (lockNotifications): mirrors the system
// notification panel's visual hierarchy (raised surfaceHigh app-group cards,
// nested tinted notification entries, 1 px error border on urgent items,
// circular app icons/avatars, relative age, and clear_all/dismiss controls).
// Supports independent detail policies for important vs. normal notifications
// (full / minimal / hidden), onlyImportant filtering, privacy override,
// monochrome AOD, and Studio sample preview.
Item {
    id: root

    property date now: new Date()
    property var rows: []
    property var strings: ({})
    property string size: "md"
    property string variant: ""
    property real bgOpacity: 1.0
    property string contentMode: "minimal"
    property string importantMode: "full"
    property bool onlyImportant: false
    property bool groupByApp: true
    property int maxItems: 3
    property bool showBody: true
    property bool showDismiss: true
    property bool privacyMasked: false
    property bool monochrome: false
    property bool previewSample: false
    property string fontFamily: ""
    property string fontWeight: ""
    property bool italic: false

    signal dismissRequested(string nid)
    signal clearGroupRequested(string groupKey)

    readonly property var surface: VitrailStyle.resolve("surface", VitrailTokens.surfaceMode)
    readonly property string effectiveStyle: (root.variant === "compact" || root.variant === "icons")
                                           ? root.variant : "stack"
    readonly property string effectiveContentMode: (root.contentMode === "full" || root.contentMode === "hidden")
                                                 ? root.contentMode : "minimal"
    readonly property string effectiveImportantMode: (root.importantMode === "minimal" || root.importantMode === "hidden")
                                                   ? root.importantMode : "full"
    readonly property int clampedMax: Math.max(1, Math.min(8, Math.round(Number(root.maxItems) || 3)))
    readonly property real clampedBgOpacity: Math.max(0, Math.min(1, root.bgOpacity))
    readonly property real pad: root.size === "sm" ? VitrailTokens.gap("sm")
                              : (root.size === "lg" ? VitrailTokens.gap("lg") : VitrailTokens.gap("md"))
    readonly property real padY: root.size === "sm" ? VitrailTokens.gap("xs")
                               : (root.size === "lg" ? VitrailTokens.gap("md") : VitrailTokens.gap("sm"))
    readonly property real badgePx: root.size === "sm" ? 26 : (root.size === "lg" ? 34 : 30)
    readonly property real cardRadius: VitrailTokens.radius * 0.85
    readonly property color fgColor: root.monochrome
                                     ? "#ffffff"
                                     : VitrailTokens.color("foreground", "#e2e2e9")
    readonly property color mutedColor: root.monochrome
                                        ? Qt.rgba(1, 1, 1, 0.72)
                                        : VitrailTokens.color("muted", "#9aa0a6")
    readonly property color accentColor: root.monochrome
                                         ? "#ffffff"
                                         : VitrailTokens.color("primary", "#a8c7fa")
    readonly property color urgentColor: root.monochrome
                                         ? "#ffffff"
                                         : VitrailTokens.color("error", "#ffb4ab")
    readonly property color bgColor: root.monochrome
                                     ? "#000000"
                                     : VitrailTokens.color("surfaceHigh", "#282a2f")
    readonly property real raisedAlpha: root.monochrome
                                        ? root.clampedBgOpacity
                                        : ((root.surface && root.surface.raised !== undefined ? root.surface.raised : 0.92) * root.clampedBgOpacity)
    readonly property color borderColor: root.monochrome
                                         ? Qt.rgba(1, 1, 1, 0.28)
                                         : VitrailTokens.solid("foreground", 0.10)

    readonly property var normalizedRealRows: {
        var out = []
        var src = root.rows && root.rows.length !== undefined ? root.rows : []
        for (var i = 0; i < src.length; i++) {
            var r = src[i]
            if (!r)
                continue
            if (root.onlyImportant && r.urgent !== true)
                continue
            out.push({
                nid: String(r.nid !== undefined && r.nid !== null ? r.nid : i),
                appName: String(r.appName || "").trim(),
                desktopEntry: String(r.desktopEntry || "").trim(),
                summary: String(r.summary || "").trim(),
                body: String(r.body || "").trim(),
                icon: String(r.icon || ""),
                iconPath: String(r.iconPath || ""),
                image: String(r.image || ""),
                conversation: String(r.conversation || ""),
                arrived: Number(r.arrived) || 0,
                urgent: r.urgent === true
            })
        }
        return out
    }

    readonly property var sampleRows: {
        var baseMs = root.now.getTime()
        var list = [
            {
                nid: "sample-1",
                appName: root.t("lockNotifications.sampleUrgentApp"),
                desktopEntry: "",
                summary: root.t("lockNotifications.sampleUrgentSummary"),
                body: root.t("lockNotifications.sampleUrgentBody"),
                icon: "shield_lock",
                iconPath: "",
                image: "",
                conversation: "",
                arrived: baseMs - 120000,
                urgent: true
            },
            {
                nid: "sample-2",
                appName: root.t("lockNotifications.sampleApp1"),
                desktopEntry: "",
                summary: root.t("lockNotifications.sampleSummary1"),
                body: root.t("lockNotifications.sampleBody1"),
                icon: "notifications_active",
                iconPath: "",
                image: "",
                conversation: "",
                arrived: baseMs - 480000,
                urgent: false
            },
            {
                nid: "sample-3",
                appName: root.t("lockNotifications.sampleApp2"),
                desktopEntry: "",
                summary: root.t("lockNotifications.sampleSummary2"),
                body: root.t("lockNotifications.sampleBody2"),
                icon: "notifications",
                iconPath: "",
                image: "",
                conversation: "",
                arrived: baseMs - 2400000,
                urgent: false
            }
        ]
        return root.onlyImportant ? [list[0]] : list
    }

    readonly property bool hasRealRows: root.rows && root.rows.length !== undefined && root.rows.length > 0
    readonly property bool usingSample: root.previewSample && !root.hasRealRows
    readonly property var activeRows: root.usingSample ? root.sampleRows : root.normalizedRealRows
    readonly property int totalCount: root.activeRows.length

    function resolvedModeFor(isUrgent) {
        if (root.privacyMasked)
            return "hidden"
        return isUrgent ? root.effectiveImportantMode : root.effectiveContentMode
    }

    function ageText(arrivedMs) {
        var ms = Number(arrivedMs) || 0
        if (ms <= 0)
            return ""
        var diffMin = Math.floor((root.now.getTime() - ms) / 60000)
        if (diffMin < 1)
            return ""
        if (diffMin < 60)
            return diffMin + "m"
        var diffH = Math.floor(diffMin / 60)
        if (diffH < 24)
            return diffH + "h"
        return Math.floor(diffH / 24) + "d"
    }

    function safeGlyph(iconName) {
        var known = ["shield_lock", "notifications_active", "notifications", "priority_high", "info"]
        if (known.indexOf(iconName) >= 0)
            return iconName
        return "info"
    }

    readonly property var displayItems: {
        var out = []
        var unknown = root.t("lockNotifications.unknownApp")
        if (root.groupByApp) {
            var groups = Groups.groupRows(root.activeRows, unknown)
            for (var g = 0; g < groups.length && out.length < root.clampedMax; g++) {
                var grp = groups[g]
                var first = grp.rows[0]
                var anyUrgent = false
                for (var j = 0; j < grp.rows.length; j++) {
                    if (grp.rows[j].urgent) {
                        anyUrgent = true
                        break
                    }
                }
                var mode = root.resolvedModeFor(anyUrgent)
                out.push({
                    key: grp.key,
                    nid: first.nid,
                    isGroup: true,
                    appName: grp.appName,
                    conversation: grp.conversation || "",
                    desktopEntry: first.desktopEntry || "",
                    icon: root.safeGlyph(first.icon),
                    iconPath: first.iconPath || "",
                    image: mode === "hidden" ? "" : (first.image || ""),
                    age: root.ageText(first.arrived),
                    count: grp.rows.length,
                    urgent: anyUrgent,
                    summaryText: mode === "hidden" ? "" : first.summary,
                    bodyText: (mode === "full" && root.showBody) ? first.body : ""
                })
            }
        } else {
            var sorted = root.activeRows.slice().sort(function (a, b) {
                if (a.urgent !== b.urgent)
                    return a.urgent ? -1 : 1
                return b.arrived - a.arrived
            })
            for (var i = 0; i < sorted.length && out.length < root.clampedMax; i++) {
                var row = sorted[i]
                var rMode = root.resolvedModeFor(row.urgent)
                out.push({
                    key: row.nid,
                    nid: row.nid,
                    isGroup: false,
                    appName: row.appName !== "" ? row.appName : unknown,
                    conversation: row.conversation || "",
                    desktopEntry: row.desktopEntry || "",
                    icon: root.safeGlyph(row.icon),
                    iconPath: row.iconPath || "",
                    image: rMode === "hidden" ? "" : (row.image || ""),
                    age: root.ageText(row.arrived),
                    count: 1,
                    urgent: row.urgent,
                    summaryText: rMode === "hidden" ? "" : row.summary,
                    bodyText: (rMode === "full" && root.showBody) ? row.body : ""
                })
            }
        }
        return out
    }

    readonly property bool shown: root.displayItems.length > 0 || root.previewSample

    implicitWidth: root.effectiveStyle === "icons"
                   ? Math.min(380, Math.max(96, iconsRow.implicitWidth + 2 * root.pad))
                   : (root.size === "sm" ? 300 : (root.size === "lg" ? 420 : 368))
    implicitHeight: !root.shown ? 0
                  : (root.effectiveStyle === "icons" ? iconsRow.implicitHeight + 2 * root.padY
                     : (root.effectiveStyle === "compact" ? compactCol.implicitHeight + 2 * root.padY
                        : stackCol.implicitHeight))
    visible: root.shown

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    // --- Style: stack (mirrors NotificationPanel group card + NotificationEntry) ---
    ColumnLayout {
        id: stackCol

        visible: root.effectiveStyle === "stack"
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: VitrailTokens.gap("sm")

        Repeater {
            model: root.displayItems

            delegate: Rectangle {
                id: groupCard

                required property var modelData
                readonly property bool hasEntryBody: groupCard.modelData.summaryText !== "" || groupCard.modelData.bodyText !== ""
                readonly property bool hasAvatarImg: groupCard.modelData.image !== "" && avatarImg.status === Image.Ready
                readonly property bool hasAppIconImg: groupCard.modelData.iconPath !== "" && headAppIcon.status === Image.Ready

                Layout.fillWidth: true
                implicitHeight: groupInner.implicitHeight + 2 * root.pad
                radius: root.cardRadius
                color: Qt.rgba(root.bgColor.r, root.bgColor.g, root.bgColor.b, root.raisedAlpha)
                border.width: root.monochrome && root.clampedBgOpacity > 0.05 ? 1 : 0
                border.color: root.borderColor

                ColumnLayout {
                    id: groupInner

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: root.pad
                    spacing: VitrailTokens.gap("sm")

                    // Group header (mirrors NotificationPanel.qml header row)
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("sm")

                        Rectangle {
                            Layout.alignment: Qt.AlignVCenter
                            width: root.badgePx
                            height: root.badgePx
                            radius: width / 2
                            color: root.monochrome
                                   ? Qt.rgba(1, 1, 1, 0.14)
                                   : Qt.rgba(root.fgColor.r, root.fgColor.g, root.fgColor.b, 0.10)

                            Image {
                                id: headAppIcon

                                anchors.centerIn: parent
                                width: Math.round(parent.width * 0.62)
                                height: width
                                visible: groupCard.hasAppIconImg
                                source: groupCard.modelData.iconPath
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true
                                opacity: root.monochrome ? 0.85 : 1.0
                            }

                            VitrailIcon {
                                anchors.centerIn: parent
                                visible: !groupCard.hasAppIconImg
                                icon: groupCard.modelData.icon
                                pixelSize: Math.round(root.badgePx * 0.56)
                                container: false
                                color: groupCard.modelData.urgent ? root.urgentColor : root.fgColor
                            }
                        }

                        VitrailText {
                            Layout.fillWidth: true
                            variant: "body"
                            family: root.fontFamily
                            fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                            italic: root.italic
                            color: root.fgColor
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            maximumLineCount: 1
                            text: groupCard.modelData.conversation !== ""
                                  ? groupCard.modelData.appName + " · " + groupCard.modelData.conversation
                                  : groupCard.modelData.appName
                        }

                        VitrailText {
                            visible: groupCard.modelData.count > 1
                            variant: "label"
                            color: root.mutedColor
                            text: String(groupCard.modelData.count)
                        }

                        VitrailText {
                            visible: !groupCard.hasEntryBody && groupCard.modelData.age !== ""
                            variant: "content"
                            opacity: 0.7
                            color: root.fgColor
                            text: groupCard.modelData.age
                        }

                        VitrailButton {
                            visible: root.showDismiss && !root.monochrome && !root.usingSample
                            variant: "plain"
                            size: "sm"
                            tone: "secondary"
                            icon: groupCard.modelData.isGroup ? "clear_all" : "close"
                            onClicked: {
                                if (groupCard.modelData.isGroup)
                                    root.clearGroupRequested(groupCard.modelData.key)
                                else
                                    root.dismissRequested(groupCard.modelData.nid)
                            }
                        }
                    }

                    // Nested notification card (mirrors NotificationEntry.qml card)
                    Rectangle {
                        Layout.fillWidth: true
                        visible: groupCard.hasEntryBody
                        implicitHeight: entryCol.implicitHeight + 2 * root.padY
                        radius: root.cardRadius
                        color: Qt.rgba(root.bgColor.r, root.bgColor.g, root.bgColor.b, root.raisedAlpha)
                        border.width: groupCard.modelData.urgent && root.clampedBgOpacity > 0.05 ? 1 : 0
                        border.color: root.urgentColor

                        // Subtle 6% foreground sheen matching NotificationEntry.qml
                        Rectangle {
                            anchors.fill: parent
                            visible: !root.monochrome && root.clampedBgOpacity > 0.05
                            radius: parent.radius
                            color: root.fgColor
                            opacity: 0.06
                        }

                        ColumnLayout {
                            id: entryCol

                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: root.pad
                            anchors.rightMargin: root.pad
                            spacing: VitrailTokens.gap("xs")

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: VitrailTokens.gap("sm")

                                // Circular avatar when provided and allowed
                                Item {
                                    Layout.alignment: Qt.AlignVCenter
                                    visible: groupCard.hasAvatarImg
                                    width: root.badgePx
                                    height: root.badgePx
                                    implicitWidth: root.badgePx
                                    implicitHeight: root.badgePx

                                    Item {
                                        id: avatarSrc

                                        anchors.fill: parent
                                        visible: false
                                        layer.enabled: groupCard.hasAvatarImg

                                        Image {
                                            id: avatarImg

                                            anchors.fill: parent
                                            source: groupCard.modelData.image
                                            fillMode: Image.PreserveAspectCrop
                                            asynchronous: true
                                        }
                                    }

                                    Item {
                                        id: avatarMask

                                        anchors.fill: parent
                                        visible: false
                                        layer.enabled: groupCard.hasAvatarImg

                                        Rectangle {
                                            anchors.fill: parent
                                            radius: width / 2
                                            color: "white"
                                        }
                                    }

                                    MultiEffect {
                                        anchors.fill: avatarSrc
                                        source: avatarSrc
                                        maskEnabled: true
                                        maskSource: avatarMask
                                    }
                                }

                                VitrailIcon {
                                    visible: groupCard.modelData.urgent
                                    icon: "priority_high"
                                    pixelSize: 16
                                    container: false
                                    color: root.urgentColor
                                }

                                VitrailText {
                                    Layout.fillWidth: true
                                    visible: groupCard.modelData.summaryText !== ""
                                    variant: root.size === "sm" ? "label" : "body"
                                    family: root.fontFamily
                                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                                    italic: root.italic
                                    color: root.fgColor
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    maximumLineCount: 1
                                    text: groupCard.modelData.summaryText
                                }

                                VitrailText {
                                    visible: groupCard.modelData.age !== ""
                                    variant: "content"
                                    opacity: 0.7
                                    color: root.fgColor
                                    text: groupCard.modelData.age
                                }
                            }

                            VitrailText {
                                Layout.fillWidth: true
                                visible: groupCard.modelData.bodyText !== ""
                                variant: "content"
                                family: root.fontFamily
                                fontWeight: root.fontWeight
                                italic: root.italic
                                color: root.mutedColor
                                textFormat: Text.PlainText
                                wrapMode: Text.WordWrap
                                elide: Text.ElideRight
                                maximumLineCount: 2
                                text: groupCard.modelData.bodyText
                            }
                        }
                    }
                }
            }
        }
    }

    // --- Style: compact (single raised panel card with tight rows) ----------
    Rectangle {
        visible: root.effectiveStyle === "compact"
        anchors.fill: parent
        radius: root.cardRadius
        color: Qt.rgba(root.bgColor.r, root.bgColor.g, root.bgColor.b, root.raisedAlpha)
        border.width: root.monochrome && root.clampedBgOpacity > 0.05 ? 1 : 0
        border.color: root.borderColor

        ColumnLayout {
            id: compactCol

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: root.pad
            anchors.rightMargin: root.pad
            spacing: VitrailTokens.gap("xs")

            Repeater {
                model: root.displayItems

                delegate: Rectangle {
                    id: crowBox

                    required property var modelData
                    readonly property bool hasIconImg: crowBox.modelData.iconPath !== "" && crowIconImg.status === Image.Ready

                    Layout.fillWidth: true
                    implicitHeight: crow.implicitHeight + 8
                    radius: Math.round(root.cardRadius * 0.7)
                    color: root.monochrome ? "transparent" : Qt.rgba(root.fgColor.r, root.fgColor.g, root.fgColor.b, 0.06)
                    border.width: crowBox.modelData.urgent && root.clampedBgOpacity > 0.05 ? 1 : 0
                    border.color: root.urgentColor

                    RowLayout {
                        id: crow

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: VitrailTokens.gap("xs")
                        anchors.rightMargin: VitrailTokens.gap("xs")
                        spacing: VitrailTokens.gap("xs")

                        Item {
                            width: 18
                            height: 18
                            implicitWidth: 18
                            implicitHeight: 18

                            Image {
                                id: crowIconImg

                                anchors.fill: parent
                                visible: crowBox.hasIconImg
                                source: crowBox.modelData.iconPath
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true
                                opacity: root.monochrome ? 0.85 : 1.0
                            }

                            VitrailIcon {
                                anchors.centerIn: parent
                                visible: !crowBox.hasIconImg
                                icon: crowBox.modelData.icon
                                pixelSize: 15
                                container: false
                                color: crowBox.modelData.urgent ? root.urgentColor : root.fgColor
                            }
                        }

                        VitrailIcon {
                            visible: crowBox.modelData.urgent
                            icon: "priority_high"
                            pixelSize: 13
                            container: false
                            color: root.urgentColor
                        }

                        VitrailText {
                            variant: "label"
                            fontWeight: "medium"
                            color: root.fgColor
                            textFormat: Text.PlainText
                            text: crowBox.modelData.appName
                        }

                        VitrailText {
                            Layout.fillWidth: true
                            visible: crowBox.modelData.summaryText !== ""
                            variant: "label"
                            color: root.mutedColor
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            maximumLineCount: 1
                            text: crowBox.modelData.summaryText
                        }

                        Item {
                            Layout.fillWidth: crowBox.modelData.summaryText === ""
                            visible: crowBox.modelData.summaryText === ""
                        }

                        VitrailText {
                            visible: crowBox.modelData.count > 1
                            variant: "label"
                            fontWeight: "bold"
                            color: crowBox.modelData.urgent ? root.urgentColor : root.mutedColor
                            text: String(crowBox.modelData.count)
                        }
                    }
                }
            }
        }
    }

    // --- Style: icons (ideal for monochrome AOD) ----------------------------
    Rectangle {
        id: iconsBg

        objectName: "desktopLockNotifIcons"
        visible: root.effectiveStyle === "icons"
        anchors.fill: parent
        radius: Math.min(height / 2, 28)
        color: Qt.rgba(root.bgColor.r, root.bgColor.g, root.bgColor.b, root.raisedAlpha)
        border.width: root.monochrome && root.clampedBgOpacity > 0.05 ? 1 : 0
        border.color: root.borderColor

        RowLayout {
            id: iconsRow

            anchors.centerIn: parent
            spacing: VitrailTokens.gap("sm")

            Repeater {
                model: root.displayItems

                delegate: RowLayout {
                    id: iitem

                    required property var modelData
                    readonly property bool hasIconImg: iitem.modelData.iconPath !== "" && iitemIconImg.status === Image.Ready
                    readonly property real iconPx: root.size === "sm" ? 15 : (root.size === "lg" ? 20 : 17)

                    spacing: 3

                    Item {
                        width: iitem.iconPx
                        height: iitem.iconPx
                        implicitWidth: iitem.iconPx
                        implicitHeight: iitem.iconPx

                        Image {
                            id: iitemIconImg

                            anchors.fill: parent
                            visible: iitem.hasIconImg
                            source: iitem.modelData.iconPath
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                            opacity: root.monochrome ? 0.85 : 1.0
                        }

                        VitrailIcon {
                            anchors.centerIn: parent
                            visible: !iitem.hasIconImg
                            icon: iitem.modelData.icon
                            pixelSize: iitem.iconPx
                            container: false
                            color: iitem.modelData.urgent ? root.urgentColor : root.fgColor
                        }
                    }

                    VitrailText {
                        visible: iitem.modelData.count > 1
                        variant: "label"
                        fontWeight: "bold"
                        color: iitem.modelData.urgent ? root.urgentColor : root.mutedColor
                        text: String(iitem.modelData.count)
                    }
                }
            }
        }
    }
}
