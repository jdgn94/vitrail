import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"

// media element: bar indicator style and popup/widget defaults, opened in the
// bar editor's Bar tab (bar/desktop/BarEditTab.qml) and Bar -> Elements.
BarElementSection {
    id: mediaSection

    elementId: "media"
    objectName: "mediaSettings"

    Layout.fillWidth: true

    VitrailSettingRow {
        Layout.fillWidth: true
        icon: "style"
        label: mediaSection.t("bar.media.style")
        foreground: mediaSection.colors.foreground
        muted: mediaSection.colors.muted

        VitrailSegmented {
            objectName: "mediaBarStyle"
            options: [
                { key: "icon", label: mediaSection.t("bar.media.style.icon") },
                { key: "pill", label: mediaSection.t("bar.media.style.pill") },
                { key: "controls", label: mediaSection.t("bar.media.style.controls") },
                { key: "nowbar", label: mediaSection.t("bar.media.style.nowbar") }
            ]
            current: mediaSection.prefs.mediaBarStyle || "icon"
            foreground: mediaSection.colors.foreground
            accent: mediaSection.colors.primary
            onSelected: function (key) { mediaSection.prefs.mediaBarStyle = key }
        }
    }

    VitrailSlider {
        objectName: "mediaBarMaxWidth"

        Layout.fillWidth: true
        visible: (mediaSection.prefs.mediaBarStyle || "icon") !== "icon"
        label: mediaSection.t("bar.media.maxWidth")
        suffix: " px"
        from: VitrailTokens.ranges.mediaBarMaxWidth.min
        to: VitrailTokens.ranges.mediaBarMaxWidth.max
        stepSize: VitrailTokens.ranges.mediaBarMaxWidth.step
        value: mediaSection.prefs.mediaBarMaxWidth === undefined
               ? VitrailTokens.ranges.mediaBarMaxWidth.value
               : mediaSection.prefs.mediaBarMaxWidth
        foreground: mediaSection.colors.foreground
        accent: mediaSection.colors.primary
        onMoved: mediaSection.prefs.mediaBarMaxWidth = Math.round(value)
    }

    VitrailSettingRow {
        Layout.fillWidth: true
        icon: "image"
        label: mediaSection.t("bar.media.showArt")
        description: mediaSection.t("bar.media.showArt.help")
        foreground: mediaSection.colors.foreground
        muted: mediaSection.colors.muted

        VitrailSwitch {
            objectName: "mediaBarShowArt"
            checked: mediaSection.prefs.mediaBarShowArt === undefined ? true : mediaSection.prefs.mediaBarShowArt === true
            foreground: mediaSection.colors.foreground
            accent: mediaSection.colors.primary
            onToggled: function (value) { mediaSection.prefs.mediaBarShowArt = value }
        }
    }

    VitrailSettingRow {
        Layout.fillWidth: true
        visible: (mediaSection.prefs.mediaBarStyle || "icon") !== "icon"
        icon: "person"
        label: mediaSection.t("bar.media.showArtist")
        description: mediaSection.t("bar.media.showArtist.help")
        foreground: mediaSection.colors.foreground
        muted: mediaSection.colors.muted

        VitrailSwitch {
            objectName: "mediaBarShowArtist"
            checked: mediaSection.prefs.mediaBarShowArtist === true
            foreground: mediaSection.colors.foreground
            accent: mediaSection.colors.primary
            onToggled: function (value) { mediaSection.prefs.mediaBarShowArtist = value }
        }
    }

    VitrailSettingRow {
        Layout.fillWidth: true
        icon: "auto_awesome"
        label: mediaSection.t("bar.media.adaptive")
        description: mediaSection.t("bar.media.adaptive.help")
        foreground: mediaSection.colors.foreground
        muted: mediaSection.colors.muted

        VitrailSwitch {
            objectName: "mediaBarAdaptive"
            checked: mediaSection.prefs.mediaBarAdaptive === undefined ? true : mediaSection.prefs.mediaBarAdaptive === true
            foreground: mediaSection.colors.foreground
            accent: mediaSection.colors.primary
            onToggled: function (value) { mediaSection.prefs.mediaBarAdaptive = value }
        }
    }

    VitrailSettingRow {
        Layout.fillWidth: true
        icon: "mouse"
        label: mediaSection.t("bar.media.scrollAction")
        foreground: mediaSection.colors.foreground
        muted: mediaSection.colors.muted

        VitrailSegmented {
            objectName: "mediaBarScrollAction"
            options: [
                { key: "volume", label: mediaSection.t("bar.media.scrollAction.volume") },
                { key: "track", label: mediaSection.t("bar.media.scrollAction.track") },
                { key: "none", label: mediaSection.t("bar.media.scrollAction.none") }
            ]
            current: mediaSection.prefs.mediaBarScrollAction || "volume"
            foreground: mediaSection.colors.foreground
            accent: mediaSection.colors.primary
            onSelected: function (key) { mediaSection.prefs.mediaBarScrollAction = key }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.topMargin: VitrailTokens.gap("xs")
        Layout.bottomMargin: VitrailTokens.gap("xs")
        implicitHeight: 1
        color: VitrailTokens.solid("foreground", 0.14)
    }

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        color: mediaSection.colors.primary
        text: mediaSection.t("media.section.widget")
    }

    VitrailSelect {
        objectName: "mediaStyle"

        Layout.fillWidth: true
        label: mediaSection.t("plugins.mediaStyle")
        options: [
            { key: "disc", label: mediaSection.t("plugins.mediaStyle.disc") },
            { key: "cassette", label: mediaSection.t("plugins.mediaStyle.cassette") },
            { key: "cover", label: mediaSection.t("plugins.mediaStyle.cover") },
            { key: "backdrop", label: mediaSection.t("plugins.mediaStyle.backdrop") },
            { key: "minimal", label: mediaSection.t("plugins.mediaStyle.minimal") }
        ]
        current: mediaSection.prefs.mediaStyle || "disc"
        foreground: mediaSection.colors.foreground
        accent: mediaSection.colors.primary
        panel: mediaSection.colors.surfaceHigh
        onSelected: function (key) { mediaSection.prefs.mediaStyle = key }
    }

    VitrailSelect {
        objectName: "mediaSliderStyle"

        Layout.fillWidth: true
        label: mediaSection.t("media.sliderStyle")
        options: [
            { key: "wave", label: mediaSection.t("media.sliderStyle.wave") },
            { key: "bar", label: mediaSection.t("media.sliderStyle.bar") },
            { key: "bars", label: mediaSection.t("media.sliderStyle.bars") },
            { key: "dots", label: mediaSection.t("media.sliderStyle.dots") },
            { key: "glow", label: mediaSection.t("media.sliderStyle.glow") },
            { key: "oneui", label: mediaSection.t("media.sliderStyle.oneui") }
        ]
        current: mediaSection.prefs.mediaSliderStyle || "wave"
        foreground: mediaSection.colors.foreground
        accent: mediaSection.colors.primary
        panel: mediaSection.colors.surfaceHigh
        onSelected: function (key) { mediaSection.prefs.mediaSliderStyle = key }
    }

    VitrailSettingRow {
        Layout.fillWidth: true
        icon: "palette"
        label: mediaSection.t("media.adaptiveColors")
        description: mediaSection.t("media.adaptiveColors.help")
        foreground: mediaSection.colors.foreground
        muted: mediaSection.colors.muted

        VitrailSwitch {
            objectName: "mediaAdaptiveColors"
            checked: mediaSection.prefs.mediaAdaptiveColors === true
            foreground: mediaSection.colors.foreground
            accent: mediaSection.colors.primary
            onToggled: function (value) { mediaSection.prefs.mediaAdaptiveColors = value }
        }
    }

    VitrailSettingRow {
        Layout.fillWidth: true
        icon: "visibility"
        label: mediaSection.t("media.idleMode")
        foreground: mediaSection.colors.foreground
        muted: mediaSection.colors.muted

        VitrailSegmented {
            objectName: "mediaIdleMode"
            options: [
                { key: "show", label: mediaSection.t("media.idleMode.show") },
                { key: "compact", label: mediaSection.t("media.idleMode.compact") },
                { key: "hide", label: mediaSection.t("media.idleMode.hide") }
            ]
            current: mediaSection.prefs.mediaIdleMode || "show"
            foreground: mediaSection.colors.foreground
            accent: mediaSection.colors.primary
            onSelected: function (key) { mediaSection.prefs.mediaIdleMode = key }
        }
    }
}
