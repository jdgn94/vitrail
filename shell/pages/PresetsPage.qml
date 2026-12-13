import QtQuick
import QtQuick.Layouts
import "../../kit"
import "../../kit/base"
import "../../kit/presets.js" as Presets
import "../../kit/themes.js" as Themes

// Presets category: the looks Vitrail ships and the ones the user saves. A
// preset keeps the look and the picture on screen, never the rotation queue;
// applying it writes the same preference keys the other pages own.
Item {
    id: page

    property var palette
    property var prefs
    property var strings
    property string draftName: ""
    property string renaming: ""
    property string renameDraft: ""

    readonly property var factory: Presets.factory()
    readonly property var saved: Presets.decode(page.prefs.lookPresets)
    readonly property int columns: page.width >= 720 ? 2 : 1

    function t(key) {
        var value = page.strings[key]
        return value === undefined ? key : value
    }

    function summary(values) {
        var colorLabel = page.t("palette.scheme." + values.colorScheme)
        if (values.colorTheme) {
            var preset = Themes.findPreset(values.colorTheme)
            if (preset) {
                colorLabel = preset.name
            } else {
                var custom = Themes.findCustom(
                    Themes.decodeCustom(page.prefs ? page.prefs.customColorThemes : "[]"),
                    values.colorTheme
                )
                if (custom)
                    colorLabel = custom.name
            }
        }
        return page.t("theme." + values.appearance) + " · "
                + colorLabel + " · "
                + page.t("surface." + values.surfaceStyle)
    }

    // The icon inside the swatch: dark ink on a light seed, light ink on a
    // dark one. A look without a fixed seed keeps the palette's accent ink.
    function inkFor(hex) {
        var value = String(hex || "").replace("#", "")
        if (value.length !== 6)
            return page.palette.accentForeground
        var red = parseInt(value.slice(0, 2), 16) / 255
        var green = parseInt(value.slice(2, 4), 16) / 255
        var blue = parseInt(value.slice(4, 6), 16) / 255
        var light = 0.2126 * red + 0.7152 * green + 0.0722 * blue
        return light > 0.55 ? "#1b1f24" : "#f5f7fa"
    }

    function themeIcon(values) {
        return values.appearance === "light" ? "light_mode"
               : values.appearance === "dark" ? "dark_mode" : "contrast"
    }

    function apply(values) {
        var clean = Presets.clean(values)
        for (var key in clean) {
            if (page.prefs && page.prefs[key] !== undefined)
                page.prefs[key] = clean[key]
        }
    }

    function save() {
        var next = Presets.add(page.saved, page.draftName, Presets.capture(page.prefs))
        if (next === page.saved)
            return
        page.prefs.lookPresets = Presets.encode(next)
        page.draftName = ""
    }

    function commitRename() {
        if (page.renaming === "")
            return
        page.prefs.lookPresets = Presets.encode(Presets.rename(page.saved, page.renaming, page.renameDraft))
        page.renaming = ""
        page.renameDraft = ""
    }

    function remove(id) {
        page.prefs.lookPresets = Presets.encode(Presets.remove(page.saved, id))
        if (page.renaming === id) {
            page.renaming = ""
            page.renameDraft = ""
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: VitrailTokens.gap("lg")

        Flickable {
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
                    icon: "save"
                    title: page.t("presets.save.title")
                    foreground: page.palette.foreground
                    accent: page.palette.primary

                    Text {
                        Layout.fillWidth: true
                        text: page.t("presets.save.help")
                        color: page.palette.muted
                        wrapMode: Text.WordWrap
                        font.pixelSize: 12
                        font.family: VitrailTokens.fontFamily
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("sm")

                        VitrailField {
                            objectName: "presetsName"

                            Layout.fillWidth: true
                            label: page.t("presets.name")
                            placeholder: page.t("presets.name.placeholder")
                            text: page.draftName
                            onTextChanged: page.draftName = text
                            onAccepted: page.save()
                        }

                        VitrailButton {
                            objectName: "presetsSave"

                            variant: "tonal"
                            icon: "save"
                            text: page.t("presets.save")
                            enabled: page.draftName.trim() !== ""
                            onClicked: page.save()
                        }
                    }
                }

                Section {
                    Layout.fillWidth: true
                    icon: "auto_awesome"
                    title: page.t("presets.factory.title")
                    foreground: page.palette.foreground
                    accent: page.palette.primary

                    GridLayout {
                        Layout.fillWidth: true
                        columns: page.columns
                        columnSpacing: VitrailTokens.gap("sm")
                        rowSpacing: VitrailTokens.gap("sm")

                        Repeater {
                            model: page.factory

                            delegate: VitrailSurface {
                                required property var modelData

                                Layout.fillWidth: true
                                Layout.preferredHeight: 132
                                radius: VitrailTokens.radius
                                tint: VitrailTokens.color("surfaceHigh", "#282a2f")

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: VitrailTokens.gap("md")
                                    spacing: VitrailTokens.gap("xs")

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: VitrailTokens.gap("sm")

                                        Rectangle {
                                            implicitWidth: 42
                                            implicitHeight: 42
                                            radius: VitrailTokens.radius
                                            color: modelData.values.systemColor !== ""
                                                   ? modelData.values.systemColor : page.palette.primary

                                            VitrailIcon {
                                                anchors.centerIn: parent
                                                icon: page.themeIcon(modelData.values)
                                                color: modelData.values.systemColor
                                                       ? page.inkFor(modelData.values.systemColor)
                                                       : page.palette.accentForeground
                                            }
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 2

                                            Text {
                                                Layout.fillWidth: true
                                                text: page.t(modelData.nameKey)
                                                color: page.palette.foreground
                                                elide: Text.ElideRight
                                                font.pixelSize: 15
                                                font.weight: Font.Medium
                                                font.family: VitrailTokens.fontFamily
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                text: page.summary(modelData.values)
                                                color: page.palette.muted
                                                elide: Text.ElideRight
                                                font.pixelSize: 11
                                                font.family: VitrailTokens.fontFamily
                                            }
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: page.t(modelData.helpKey)
                                        color: page.palette.muted
                                        wrapMode: Text.WordWrap
                                        font.pixelSize: 11
                                        font.family: VitrailTokens.fontFamily
                                    }

                                    Item { Layout.fillHeight: true }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: VitrailTokens.gap("xs")

                                        Item { Layout.fillWidth: true }

                                        VitrailButton {
                                            objectName: "presetApply-" + modelData.id

                                            variant: "tonal"
                                            size: "sm"
                                            icon: "check"
                                            text: page.t("presets.apply")
                                            onClicked: page.apply(modelData.values)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                Section {
                    Layout.fillWidth: true
                    icon: "star"
                    title: page.t("presets.user.title")
                    foreground: page.palette.foreground
                    accent: page.palette.primary

                    RowLayout {
                        Layout.fillWidth: true
                        visible: page.renaming !== ""
                        spacing: VitrailTokens.gap("sm")

                        VitrailField {
                            id: renameField

                            objectName: "presetsRenameName"

                            Layout.fillWidth: true
                            label: page.t("presets.rename.title")
                            text: page.renameDraft
                            onTextChanged: page.renameDraft = text
                            onAccepted: page.commitRename()
                        }

                        VitrailButton {
                            variant: "tonal"
                            size: "sm"
                            icon: "save"
                            text: page.t("presets.save")
                            onClicked: page.commitRename()
                        }

                        VitrailButton {
                            variant: "text"
                            size: "sm"
                            text: page.t("dialog.cancel")
                            onClicked: {
                                page.renaming = ""
                                page.renameDraft = ""
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: page.saved.length === 0
                        text: page.t("presets.empty")
                        color: page.palette.muted
                        wrapMode: Text.WordWrap
                        font.pixelSize: 12
                        font.family: VitrailTokens.fontFamily
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        visible: page.saved.length > 0
                        columns: page.columns
                        columnSpacing: VitrailTokens.gap("sm")
                        rowSpacing: VitrailTokens.gap("sm")

                        Repeater {
                            model: page.saved

                            delegate: VitrailSurface {
                                required property var modelData

                                Layout.fillWidth: true
                                Layout.preferredHeight: 132
                                radius: VitrailTokens.radius
                                tint: VitrailTokens.color("surfaceHigh", "#282a2f")

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: VitrailTokens.gap("md")
                                    spacing: VitrailTokens.gap("xs")

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: VitrailTokens.gap("sm")

                                        Rectangle {
                                            implicitWidth: 42
                                            implicitHeight: 42
                                            radius: VitrailTokens.radius
                                            color: modelData.values.systemColor !== undefined
                                                   && modelData.values.systemColor !== ""
                                                   ? modelData.values.systemColor : page.palette.primary

                                            VitrailIcon {
                                                anchors.centerIn: parent
                                                icon: page.themeIcon(modelData.values)
                                                color: modelData.values.systemColor
                                                       ? page.inkFor(modelData.values.systemColor)
                                                       : page.palette.accentForeground
                                            }
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 2

                                            Text {
                                                Layout.fillWidth: true
                                                text: modelData.name
                                                color: page.palette.foreground
                                                elide: Text.ElideRight
                                                font.pixelSize: 15
                                                font.weight: Font.Medium
                                                font.family: VitrailTokens.fontFamily
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                text: page.summary(modelData.values)
                                                color: page.palette.muted
                                                elide: Text.ElideRight
                                                font.pixelSize: 11
                                                font.family: VitrailTokens.fontFamily
                                            }
                                        }
                                    }

                                    Item { Layout.fillHeight: true }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: VitrailTokens.gap("xs")

                                        VitrailButton {
                                            objectName: "presetApply-" + modelData.id

                                            variant: "tonal"
                                            size: "sm"
                                            icon: "check"
                                            text: page.t("presets.apply")
                                            onClicked: page.apply(modelData.values)
                                        }

                                        Item { Layout.fillWidth: true }

                                        VitrailButton {
                                            objectName: "presetRename-" + modelData.id

                                            variant: "text"
                                            size: "sm"
                                            icon: "edit"
                                            onClicked: {
                                                page.renaming = modelData.id
                                                page.renameDraft = modelData.name
                                                Qt.callLater(function () { renameField.forceActiveFocus() })
                                            }
                                        }

                                        VitrailButton {
                                            objectName: "presetRemove-" + modelData.id

                                            variant: "text"
                                            tone: "error"
                                            size: "sm"
                                            icon: "delete"
                                            onClicked: page.remove(modelData.id)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
