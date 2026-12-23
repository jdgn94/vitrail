pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"

// Lockscreen & AOD exclusive widget L1 (ownerInfo): customizable short owner or
// lost-device contact message in three M3E styles (pill, plain, card), with
// pure monochrome rendering on Always-On Display and Studio sample preview.
Item {
    id: root

    property string ownerText: ""
    property string ownerIcon: "info"
    property var strings: ({})
    property string size: "md"
    property string variant: ""
    property real bgOpacity: 1.0
    property bool monochrome: false
    property bool previewSample: false
    property string fontFamily: ""
    property string fontWeight: ""
    property bool italic: false

    readonly property string effectiveStyle: (root.variant === "plain" || root.variant === "card") ? root.variant : "pill"
    readonly property string effectiveIcon: (["info", "person", "shield_lock", "star"].indexOf(root.ownerIcon) >= 0)
                                            ? root.ownerIcon : "info"
    readonly property string trimmedText: String(root.ownerText || "").trim()
    readonly property bool hasText: root.trimmedText !== ""
    readonly property bool usingSample: root.previewSample && !root.hasText
    readonly property bool shown: root.hasText || root.usingSample
    readonly property string displayText: root.hasText ? root.trimmedText : (root.usingSample ? root.t("ownerInfo.sample") : "")
    readonly property real clampedBgOpacity: Math.max(0, Math.min(1, root.bgOpacity))
    readonly property real padX: root.effectiveStyle === "plain" ? VitrailTokens.gap("xs")
                               : (root.size === "sm" ? VitrailTokens.gap("sm")
                                  : (root.size === "lg" ? VitrailTokens.gap("lg") : VitrailTokens.gap("md")))
    readonly property real padY: root.effectiveStyle === "plain" ? VitrailTokens.gap("xs")
                               : (root.size === "sm" ? VitrailTokens.gap("xs")
                                  : (root.size === "lg" ? VitrailTokens.gap("md") : VitrailTokens.gap("sm")))
    readonly property color fgColor: root.monochrome
                                     ? "#ffffff"
                                     : VitrailTokens.color("foreground", "#e2e2e9")
    readonly property color mutedColor: root.monochrome
                                        ? Qt.rgba(1, 1, 1, 0.72)
                                        : VitrailTokens.color("muted", "#9aa0a6")
    readonly property color iconColor: root.monochrome
                                       ? "#ffffff"
                                       : VitrailTokens.color("primary", "#a8c7fa")
    readonly property color bgColor: root.monochrome
                                     ? "#000000"
                                     : VitrailTokens.color("surface", "#1d2024")
    readonly property color borderColor: root.monochrome
                                         ? Qt.rgba(1, 1, 1, 0.30)
                                         : VitrailTokens.solid("foreground", 0.14)

    implicitWidth: root.effectiveStyle === "card"
                   ? (root.size === "sm" ? 270 : (root.size === "lg" ? 360 : 320))
                   : Math.min(420, Math.max(120, contentCol.implicitWidth + 2 * root.padX))
    implicitHeight: root.shown ? (contentCol.implicitHeight + 2 * root.padY) : 0
    visible: root.shown

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    Rectangle {
        id: cardBg

        objectName: "desktopOwnerInfoBg"
        anchors.fill: parent
        visible: root.effectiveStyle !== "plain" && opacity > 0.01
        opacity: root.clampedBgOpacity
        radius: root.effectiveStyle === "pill" ? Math.min(height / 2, 32) : VitrailTokens.radius
        color: root.bgColor
        border.width: opacity > 0.05 ? 1 : 0
        border.color: root.borderColor

        Behavior on opacity {
            enabled: !root.monochrome
            NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
        }
    }

    ColumnLayout {
        id: contentCol

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: root.padX
        anchors.rightMargin: root.padX
        spacing: VitrailTokens.gap("xs")

        // Header shown only in `card` style
        RowLayout {
            id: headerRow

            objectName: "desktopOwnerInfoHeader"
            Layout.fillWidth: true
            visible: root.effectiveStyle === "card"
            spacing: VitrailTokens.gap("xs")

            VitrailIcon {
                Layout.alignment: Qt.AlignVCenter
                icon: root.effectiveIcon
                pixelSize: root.size === "sm" ? 15 : 17
                container: false
                color: root.iconColor
            }

            VitrailText {
                Layout.fillWidth: true
                variant: "label"
                family: root.fontFamily
                fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                italic: root.italic
                color: root.mutedColor
                elide: Text.ElideRight
                maximumLineCount: 1
                text: root.t("ownerInfo.title")
            }
        }

        // Body row (icon inline for pill/plain, text wrapped for all styles)
        RowLayout {
            Layout.fillWidth: true
            spacing: VitrailTokens.gap("xs")

            VitrailIcon {
                Layout.alignment: Qt.AlignVCenter
                visible: root.effectiveStyle !== "card"
                icon: root.effectiveIcon
                pixelSize: root.size === "sm" ? 14 : (root.size === "lg" ? 18 : 16)
                container: false
                color: root.iconColor
            }

            VitrailText {
                id: messageText

                objectName: "desktopOwnerInfoText"
                Layout.fillWidth: true
                variant: root.size === "sm" ? "label" : "body"
                family: root.fontFamily
                fontWeight: root.fontWeight
                italic: root.italic
                color: root.fgColor
                horizontalAlignment: root.effectiveStyle === "card" ? Text.AlignLeft : Text.AlignHCenter
                wrapMode: Text.WordWrap
                maximumLineCount: 4
                elide: Text.ElideRight
                text: root.displayText
            }
        }
    }
}
