import QtQuick
import QtQuick.Layouts
import "../../kit"

// Terminal category: kitty's tab bar and typography.
// Values land in terminal.ini; apply-settings.sh turns them into
// ~/.config/vitrail/header.conf and ~/.config/vitrail/kitty-user.conf.
Item {
    id: page

    property var palette
    property var prefs
    property var strings
    property string tab: "tabs"

    onTabChanged: scroller.contentY = 0

    function t(key) {
        var value = page.strings[key]
        return value === undefined ? key : value
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: VitrailTokens.gap("lg")

        VitrailTabs {
            Layout.fillWidth: true
            variant: "pills"
            tabs: [
                { key: "tabs", icon: "tab", label: page.t("terminal.section.tabs") },
                { key: "look", icon: "terminal", label: page.t("terminal.section.look") }
            ]
            current: page.tab
            foreground: page.palette.foreground
            accent: page.palette.primary
            onSelected: page.tab = key
        }

        Flickable {
            id: scroller

            Layout.fillWidth: true
            Layout.fillHeight: true
            contentHeight: column.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            ColumnLayout {
                id: column

                width: parent.width
                spacing: VitrailTokens.gap("xl")

                Section {
                    Layout.fillWidth: true
                    visible: page.tab === "tabs"
                    icon: "tab"
                    title: page.t("terminal.section.tabs")
                    foreground: page.palette.foreground
                    accent: page.palette.primary

                    VitrailSettingRow {
                        icon: "style"
                        label: page.t("terminal.tabStyle")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSegmented {
                            options: [
                                { key: "capsule", icon: "crop_16_9", label: page.t("terminal.capsule") },
                                { key: "tonal", icon: "tonality", label: page.t("terminal.tonal") },
                                { key: "minimal", icon: "minimize", label: page.t("terminal.minimal") }
                            ]
                            current: page.prefs.tabStyle
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onSelected: page.prefs.tabStyle = key
                        }
                    }

                    VitrailSettingRow {
                        icon: "apps"
                        label: page.t("terminal.icons")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSwitch {
                            checked: page.prefs.tabIcons
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onToggled: function (value) { page.prefs.tabIcons = value }
                        }
                    }

                    VitrailSettingRow {
                        icon: "format_list_numbered"
                        label: page.t("terminal.numbers")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSwitch {
                            checked: page.prefs.tabNumbers
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onToggled: function (value) { page.prefs.tabNumbers = value }
                        }
                    }
                }

                Section {
                    Layout.fillWidth: true
                    visible: page.tab === "look"
                    icon: "terminal"
                    title: page.t("terminal.section.look")
                    foreground: page.palette.foreground
                    accent: page.palette.primary

                    VitrailSettingRow {
                        icon: "palette"
                        label: page.t("terminal.scheme")
                        foreground: page.palette.foreground
                        muted: page.palette.muted

                        VitrailSegmented {
                            options: [
                                { key: "system", icon: "computer", label: page.t("terminal.system") },
                                { key: "light", icon: "light_mode", label: page.t("theme.light") },
                                { key: "dark", icon: "dark_mode", label: page.t("theme.dark") }
                            ]
                            current: page.prefs.terminalScheme
                            foreground: page.palette.foreground
                            accent: page.palette.primary
                            onSelected: page.prefs.terminalScheme = key
                        }
                    }

                    VitrailSlider {
                        Layout.fillWidth: true
                        label: page.t("terminal.fontSize")
                        suffix: " px"
                        from: 8
                        to: 20
                        stepSize: 1
                        value: page.prefs.fontSize
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onMoved: page.prefs.fontSize = value
                    }

                    VitrailSlider {
                        Layout.fillWidth: true
                        label: page.t("terminal.padding")
                        suffix: " px"
                        from: 0
                        to: 24
                        stepSize: 1
                        value: page.prefs.terminalPadding
                        foreground: page.palette.foreground
                        accent: page.palette.primary
                        onMoved: page.prefs.terminalPadding = value
                    }

                    Text {
                        Layout.fillWidth: true
                        text: page.t("terminal.help")
                        color: page.palette.muted
                        font.pixelSize: 12
                        font.family: VitrailTokens.fontFamily
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }
}
