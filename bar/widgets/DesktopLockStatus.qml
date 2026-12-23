pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../layouts.js" as Layouts

// Lockscreen & AOD exclusive widget L3 (lockStatus): discrete live status chips
// for Caps Lock, keyboard layout, Wi-Fi/Ethernet, VPN, active system mode, and
// microphone/camera/screen privacy alerts across pills, compact, and minimal styles.
Item {
    id: root

    property bool capsLock: false
    property string keyboardLayout: "en"
    property string networkKind: "wifi"
    property bool vpnOn: false
    property string activeModeName: ""
    property var privacySnapshot: ({})
    property var statusItems: []
    property bool showInactive: false
    property var strings: ({})
    property string size: "md"
    property string variant: ""
    property real bgOpacity: 1.0
    property bool monochrome: false
    property bool previewSample: false
    property string fontFamily: ""
    property string fontWeight: ""
    property bool italic: false

    readonly property string effectiveStyle: (root.variant === "compact" || root.variant === "minimal")
                                           ? root.variant : "pills"
    readonly property var enabledItems: (root.statusItems && root.statusItems.length > 0)
                                        ? root.statusItems : Layouts.LOCK_STATUS_ITEMS
    readonly property real clampedBgOpacity: Math.max(0, Math.min(1, root.bgOpacity))
    readonly property real padX: root.size === "sm" ? VitrailTokens.gap("sm")
                               : (root.size === "lg" ? VitrailTokens.gap("lg") : VitrailTokens.gap("md"))
    readonly property real padY: root.size === "sm" ? VitrailTokens.gap("xs")
                               : (root.size === "lg" ? VitrailTokens.gap("md") : VitrailTokens.gap("sm"))
    readonly property color fgColor: root.monochrome
                                     ? "#ffffff"
                                     : VitrailTokens.color("foreground", "#e2e2e9")
    readonly property color mutedColor: root.monochrome
                                        ? Qt.rgba(1, 1, 1, 0.56)
                                        : VitrailTokens.color("muted", "#9aa0a6")
    readonly property color bgColor: root.monochrome
                                     ? "#000000"
                                     : VitrailTokens.color("surface", "#1d2024")
    readonly property color borderColor: root.monochrome
                                         ? Qt.rgba(1, 1, 1, 0.28)
                                         : VitrailTokens.solid("foreground", 0.14)

    readonly property var privacyKinds: {
        var uses = (root.privacySnapshot && root.privacySnapshot.uses && root.privacySnapshot.uses.length !== undefined)
                   ? root.privacySnapshot.uses : []
        var out = []
        for (var i = 0; i < uses.length; i++) {
            var kind = uses[i] ? String(uses[i].kind || "") : ""
            if ((kind === "microphone" || kind === "camera" || kind === "screen") && out.indexOf(kind) < 0)
                out.push(kind)
        }
        return out
    }

    readonly property var chips: {
        var allowed = root.enabledItems
        var list = []
        var has = function (key) { return allowed.indexOf(key) >= 0 }
        var sampleActive = root.previewSample && !root.capsLock && !root.vpnOn
                           && String(root.activeModeName || "") === "" && root.privacyKinds.length === 0

        if (has("caps") && (root.capsLock || root.showInactive)) {
            list.push({
                key: "caps",
                icon: "keyboard_tab",
                label: root.t("lockStatus.caps"),
                tone: root.capsLock ? "warning" : "muted",
                active: root.capsLock
            })
        }

        if (has("layout")) {
            var code = String(root.keyboardLayout || "en").trim().slice(0, 4).toUpperCase()
            list.push({
                key: "layout",
                icon: "keyboard",
                label: code !== "" ? code : "EN",
                tone: "fg",
                active: true
            })
        }

        if (has("network")) {
            var net = String(root.networkKind || "offline")
            if (net === "ethernet") {
                list.push({ key: "network", icon: "lan", label: root.t("lockStatus.ethernet"), tone: "primary", active: true })
            } else if (net === "wifi") {
                list.push({ key: "network", icon: "wifi", label: root.t("lockStatus.wifi"), tone: "primary", active: true })
            } else {
                list.push({ key: "network", icon: "wifi_off", label: root.t("lockStatus.offline"), tone: "muted", active: false })
            }
        }

        if (has("vpn") && (root.vpnOn || sampleActive || root.showInactive)) {
            var vpnActive = root.vpnOn || sampleActive
            list.push({
                key: "vpn",
                icon: "vpn_key",
                label: root.t("lockStatus.vpn"),
                tone: vpnActive ? "primary" : "muted",
                active: vpnActive
            })
        }

        if (has("mode")) {
            var modeText = String(root.activeModeName || "").trim()
            if (modeText !== "") {
                list.push({ key: "mode", icon: "auto_awesome", label: modeText, tone: "primary", active: true })
            } else if (sampleActive) {
                list.push({ key: "mode", icon: "auto_awesome", label: root.t("lockStatus.sampleMode"), tone: "primary", active: true })
            }
        }

        if (has("privacy")) {
            var kinds = root.privacyKinds
            for (var i = 0; i < kinds.length; i++) {
                var k = kinds[i]
                var ic = k === "microphone" ? "mic" : (k === "camera" ? "videocam" : "screen_share")
                var lk = k === "microphone" ? "lockStatus.mic" : (k === "camera" ? "lockStatus.camera" : "lockStatus.screen")
                list.push({ key: "privacy-" + k, icon: ic, label: root.t(lk), tone: "error", active: true })
            }
        }

        return list
    }

    readonly property bool shown: root.chips.length > 0

    implicitWidth: Math.min(root.size === "sm" ? 300 : (root.size === "lg" ? 440 : 360),
                            Math.max(96, chipFlow.implicitWidth + (root.effectiveStyle === "compact" ? 2 * root.padX : 0)))
    implicitHeight: root.shown
                    ? (chipFlow.implicitHeight + (root.effectiveStyle === "compact" ? 2 * root.padY : 0))
                    : 0
    visible: root.shown

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    function toneColor(tone) {
        if (root.monochrome)
            return tone === "muted" ? root.mutedColor : "#ffffff"
        if (tone === "error")
            return VitrailTokens.color("error", "#ffb4ab")
        if (tone === "warning")
            return VitrailTokens.color("warning", "#f6c96c")
        if (tone === "primary")
            return VitrailTokens.color("primary", "#a8c7fa")
        if (tone === "muted")
            return root.mutedColor
        return root.fgColor
    }

    Rectangle {
        id: compactBg

        objectName: "desktopLockStatusBg"
        anchors.fill: parent
        visible: root.effectiveStyle === "compact" && opacity > 0.01
        opacity: root.clampedBgOpacity
        radius: Math.min(height / 2, VitrailTokens.radius * 1.5)
        color: root.bgColor
        border.width: opacity > 0.05 ? 1 : 0
        border.color: root.borderColor

        Behavior on opacity {
            enabled: !root.monochrome
            NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
        }
    }

    Flow {
        id: chipFlow

        anchors.centerIn: parent
        width: Math.min(parent.width > 0 ? parent.width - (root.effectiveStyle === "compact" ? 2 * root.padX : 0) : 360,
                        root.size === "sm" ? 300 : (root.size === "lg" ? 440 : 360))
        spacing: root.size === "sm" ? 4 : VitrailTokens.gap("xs")

        Repeater {
            model: root.chips

            delegate: Rectangle {
                id: chip

                required property var modelData
                readonly property color ink: root.toneColor(chip.modelData.tone)

                implicitWidth: chipRow.implicitWidth + (root.effectiveStyle === "pills" ? (root.size === "sm" ? 14 : 18) : (root.effectiveStyle === "compact" ? 8 : 4))
                implicitHeight: chipRow.implicitHeight + (root.effectiveStyle === "pills" ? (root.size === "sm" ? 6 : 8) : 4)
                radius: height / 2
                color: root.effectiveStyle === "pills"
                       ? (root.monochrome ? Qt.rgba(1, 1, 1, chip.modelData.active ? 0.14 : 0.06)
                                          : Qt.alpha(root.bgColor, root.clampedBgOpacity * (chip.modelData.active ? 0.90 : 0.55)))
                       : "transparent"
                border.width: root.effectiveStyle === "pills" && root.clampedBgOpacity > 0.05 ? 1 : 0
                border.color: root.monochrome
                              ? Qt.rgba(1, 1, 1, chip.modelData.active ? 0.34 : 0.16)
                              : (chip.modelData.tone === "error" || chip.modelData.tone === "warning"
                                 ? Qt.rgba(chip.ink.r, chip.ink.g, chip.ink.b, 0.55)
                                 : root.borderColor)

                RowLayout {
                    id: chipRow

                    anchors.centerIn: parent
                    spacing: 4

                    VitrailIcon {
                        icon: chip.modelData.icon
                        pixelSize: root.size === "sm" ? 13 : (root.size === "lg" ? 16 : 14)
                        container: false
                        color: chip.ink
                    }

                    VitrailText {
                        variant: root.size === "lg" ? "body" : "label"
                        family: root.fontFamily
                        fontWeight: root.fontWeight !== "" ? root.fontWeight : (chip.modelData.active ? "medium" : "normal")
                        italic: root.italic
                        color: root.effectiveStyle === "pills" ? chip.ink : (chip.modelData.tone === "muted" ? root.mutedColor : root.fgColor)
                        text: chip.modelData.label
                    }
                }
            }
        }
    }
}
