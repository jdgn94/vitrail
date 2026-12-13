import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../kit/presets.js" as Presets

// The desktop's right-click menu: the wallpaper queue on top, then the quick
// colour controls, the saved looks, the in-place editor and the settings
// window. The layer around it closes the menu on an outside click.
Item {
    id: root

    property var strings: ({})
    // The merged preference map the bar reads (shell.prefs).
    property var prefs: ({})
    property string cacheDir: ""
    // main / colors / presets: one card, the sub-pages replace its rows.
    property string page: "main"
    property bool saving: false
    property string draftName: ""
    // Values changed here but not yet read back from the preference files:
    // the controls follow the click instead of snapping back for a frame.
    property var pending: ({})

    signal editRequested()
    signal dismissed()
    signal prefChanged(string key, var value)
    signal wallpaperPicked(string path)
    signal presetApplied(var values)
    signal settingsRequested(string category, string tab)

    implicitWidth: VitrailTokens.desktopEdit.menu
    implicitHeight: card.implicitHeight + 2 * VitrailTokens.desktopEdit.menuPad
    width: implicitWidth
    height: implicitHeight
    focus: true

    // Dark/light split-aware wallpaper queue; a single old wallpaper still counts as one.
    readonly property bool usingLightQueue: String(root.prefs.wallpaperSplit || "").toLowerCase() === "true"
                                            && !VitrailTokens.dark
                                            && (String(root.prefs.wallpaperLightSelection || "") !== ""
                                                || String(root.prefs.wallpaperLight || "") !== "")
    readonly property string activeWallpaper: root.usingLightQueue
                                              ? String(root.prefs.wallpaperLight || "")
                                              : String(root.prefs.wallpaper || "")
    readonly property var selection: {
        var raw = root.usingLightQueue ? root.prefs.wallpaperLightSelection : root.prefs.wallpaperSelection
        var list = String(raw || "").split("|").filter(function (path) {
            return path !== "" && !/\.svg$/i.test(path)
        })
        return list.length === 0 && root.activeWallpaper && !/\.svg$/i.test(root.activeWallpaper)
               ? [root.activeWallpaper] : list
    }
    readonly property var factory: Presets.factory()
    readonly property var saved: Presets.decode(root.prefs.lookPresets)
    readonly property var stripTokens: VitrailTokens.desktopEdit.strip
    readonly property var rowTokens: VitrailTokens.desktopEdit.menuRow
    readonly property real contentWidth: VitrailTokens.desktopEdit.menu - 2 * VitrailTokens.desktopEdit.menuPad
    readonly property color inkColor: VitrailTokens.color("foreground", "#e2e2e9")
    readonly property color rowBase: VitrailTokens.color("surfaceHigh", "#282a2f")
    readonly property color hoverBorder: Qt.rgba(root.inkColor.r, root.inkColor.g, root.inkColor.b, 0.12)

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    function reset() {
        root.page = "main"
        root.saving = false
        root.draftName = ""
        root.pending = ({})
        strip.contentX = 0
    }

    // A preference through the optimistic overlay.
    function current(key, fallback) {
        if (root.pending[key] !== undefined)
            return root.pending[key]
        var value = root.prefs[key]
        return value === undefined || value === "" ? fallback : value
    }

    function choose(key, value) {
        var next = Object.assign({}, root.pending)
        next[key] = value
        root.pending = next
        root.prefChanged(key, String(value))
    }

    // The files caught up: drop the optimistic value, it is now the real one.
    onPrefsChanged: {
        var next = Object.assign({}, root.pending)
        var changed = false
        for (var key in next) {
            if (String(next[key]) === String(root.prefs[key])) {
                delete next[key]
                changed = true
            }
        }
        if (changed)
            root.pending = next
    }

    function act(action) {
        if (action === "colors")
            root.page = "colors"
        else if (action === "presets")
            root.page = "presets"
        else if (action === "edit")
            root.editRequested()
        else if (action === "settings")
            root.settingsRequested("appearance", "")
    }

    function saveLook() {
        var next = Presets.add(root.saved, root.draftName, Presets.capture(root.prefs))
        if (next === root.saved)
            return
        root.prefChanged("lookPresets", Presets.encode(next))
        root.saving = false
        root.draftName = ""
    }

    function scrollStripBlock(direction) {
        var maxX = Math.max(0, strip.contentWidth - strip.width)
        if (maxX <= 0)
            return
        var items = []
        for (var i = 0; i < row.children.length; i++) {
            var child = row.children[i]
            if (child && child.visible && child.width > 0)
                items.push(child)
        }
        if (direction > 0) {
            var rightEdge = strip.contentX + strip.width
            for (var j = 0; j < items.length; j++) {
                if (items[j].x + items[j].width > rightEdge + 1) {
                    strip.contentX = Math.min(maxX, items[j].x)
                    return
                }
            }
            strip.contentX = maxX
        } else {
            var target = Math.max(0, strip.contentX - strip.width)
            if (target <= 1) {
                strip.contentX = 0
                return
            }
            for (var k = 0; k < items.length; k++) {
                if (items[k].x >= target - 1) {
                    strip.contentX = items[k].x
                    return
                }
            }
            strip.contentX = 0
        }
    }

    Keys.onEscapePressed: {
        if (root.saving)
            root.saving = false
        else if (root.page !== "main")
            root.page = "main"
        else
            root.dismissed()
    }

    VitrailSurface {
        anchors.fill: parent
        radius: VitrailTokens.desktopEdit.menuRadius
        tint: VitrailTokens.color("surface", "#1a1b20")
    }

    Rectangle {
        anchors.fill: parent
        radius: VitrailTokens.desktopEdit.menuRadius
        color: "transparent"
        border.width: 1
        border.color: VitrailTokens.color("outline", "#3a3d44")
    }

    ColumnLayout {
        id: card

        anchors.fill: parent
        anchors.margins: VitrailTokens.desktopEdit.menuPad
        spacing: VitrailTokens.desktopEdit.menuPad

        // --- the wallpaper queue ---------------------------------------------
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: root.stripTokens.height
            visible: root.page === "main"

            HoverHandler { id: stripHover }

            Flickable {
                id: strip
                objectName: "desktopMenuStrip"

                anchors.fill: parent
                contentWidth: row.width
                contentHeight: height
                flickableDirection: Flickable.HorizontalFlick
                boundsBehavior: Flickable.StopAtBounds
                clip: true

                Behavior on contentX {
                    enabled: !strip.dragging && !strip.flicking
                    NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
                }

                Row {
                    id: row

                    height: parent.height
                    spacing: root.stripTokens.gap

                    Repeater {
                        model: root.selection

                        delegate: DesktopWallpaperTile {
                            required property string modelData
                            required property int index

                            objectName: "desktopMenuWallpaper" + index
                            path: modelData
                            cacheDir: root.cacheDir
                            current: modelData === root.activeWallpaper
                            onPicked: root.wallpaperPicked(modelData)
                        }
                    }

                    // The end of the strip: the library in the settings window.
                    Item {
                        objectName: "desktopMenuMore"

                        width: root.stripTokens.tile
                        height: root.stripTokens.height

                        HoverHandler {
                            id: moreHover
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: Math.min(root.stripTokens.radius, width / 2)
                            color: VitrailTokens.color("surfaceHigh", "#282a2f")
                            border.width: moreHover.hovered ? 1.5 : 1
                            border.color: moreHover.hovered ? VitrailTokens.color("primary", "#a8c7fa")
                                                            : Qt.rgba(1, 1, 1, 0.08)

                            Behavior on border.color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                        }

                        VitrailIcon {
                            anchors.centerIn: parent
                            icon: "add"
                            size: "lg"
                            tone: moreHover.hovered ? "primary" : "muted"
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.settingsRequested("wallpaper", "")
                        }
                    }
                }
            }

            WheelHandler {
                acceptedDevices: PointerDevice.Mouse
                onWheel: function (event) {
                    strip.contentX = Math.max(0, Math.min(strip.contentWidth - strip.width,
                                                          strip.contentX - event.angleDelta.y))
                }
            }

            VitrailButton {
                objectName: "desktopMenuStripPrev"
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                z: 2
                visible: stripHover.hovered && strip.contentX > 0
                variant: "elevated"
                size: "sm"
                icon: "chevron_left"
                onClicked: root.scrollStripBlock(-1)
            }

            VitrailButton {
                objectName: "desktopMenuStripNext"
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                z: 2
                visible: stripHover.hovered && strip.contentX < strip.contentWidth - strip.width - 1
                variant: "elevated"
                size: "sm"
                icon: "chevron_right"
                onClicked: root.scrollStripBlock(1)
            }
        }

        // --- the menu's rows ---------------------------------------------------
        ColumnLayout {
            Layout.fillWidth: true
            visible: root.page === "main"
            spacing: root.rowTokens.gap

            Repeater {
                id: mainRows

                model: [
                    { id: "Colors", icon: "palette", label: root.t("desktop.menu.colors"), chevron: true, action: "colors" },
                    { id: "Presets", icon: "auto_awesome", label: root.t("desktop.menu.presets"), chevron: true, action: "presets" },
                    { id: "Edit", icon: "edit", label: root.t("desktop.menu.edit"), chevron: false, action: "edit" },
                    { id: "Settings", icon: "settings", label: root.t("desktop.menu.settings"), chevron: false, action: "settings" }
                ]

                delegate: Item {
                    required property var modelData
                    required property int index

                    Layout.fillWidth: true
                    Layout.preferredHeight: root.rowTokens.height
                    implicitWidth: root.contentWidth
                    implicitHeight: root.rowTokens.height
                    objectName: "desktopMenu" + modelData.id

                    HoverHandler {
                        id: rowHover
                    }

                    Rectangle {
                        objectName: "rowBg"
                        anchors.fill: parent

                        readonly property real rTop: index === 0 ? root.rowTokens.radiusOuter : root.rowTokens.radiusInner
                        readonly property real rBot: index === mainRows.count - 1
                                                     ? root.rowTokens.radiusOuter : root.rowTokens.radiusInner

                        topLeftRadius: rTop
                        topRightRadius: rTop
                        bottomLeftRadius: rBot
                        bottomRightRadius: rBot
                        color: VitrailTokens.solid("foreground", rowHover.hovered ? 0.12 : 0.055, root.rowBase)
                        border.width: rowHover.hovered ? 1 : 0
                        border.color: root.hoverBorder

                        Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 12
                        spacing: 12

                        Rectangle {
                            Layout.preferredWidth: root.rowTokens.badge
                            Layout.preferredHeight: root.rowTokens.badge
                            radius: width / 2
                            color: VitrailTokens.solid("foreground", rowHover.hovered ? 0.14 : 0.08, root.rowBase)

                            VitrailIcon {
                                anchors.centerIn: parent
                                icon: modelData.icon
                                pixelSize: root.rowTokens.icon
                                color: root.inkColor
                            }
                        }

                        VitrailText {
                            Layout.fillWidth: true
                            variant: "body"
                            fontWeight: "medium"
                            color: root.inkColor
                            elide: Text.ElideRight
                            text: modelData.label
                        }

                        VitrailIcon {
                            visible: modelData.chevron
                            icon: "chevron_right"
                            size: "sm"
                            tone: "muted"
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.act(modelData.action)
                    }
                }
            }
        }

        // --- colors & themes ---------------------------------------------------
        ColumnLayout {
            Layout.fillWidth: true
            visible: root.page === "colors"
            spacing: root.rowTokens.gap

            Item {
                objectName: "desktopMenuBack"

                Layout.fillWidth: true
                Layout.preferredHeight: root.rowTokens.height
                implicitWidth: root.contentWidth
                implicitHeight: root.rowTokens.height

                HoverHandler {
                    id: colorsBackHover
                }

                Rectangle {
                    objectName: "rowBg"
                    anchors.fill: parent
                    topLeftRadius: root.rowTokens.radiusOuter
                    topRightRadius: root.rowTokens.radiusOuter
                    bottomLeftRadius: root.rowTokens.radiusInner
                    bottomRightRadius: root.rowTokens.radiusInner
                    color: VitrailTokens.solid("foreground", colorsBackHover.hovered ? 0.12 : 0.055, root.rowBase)
                    border.width: colorsBackHover.hovered ? 1 : 0
                    border.color: root.hoverBorder

                    Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 12
                    spacing: 12

                    Rectangle {
                        Layout.preferredWidth: root.rowTokens.badge
                        Layout.preferredHeight: root.rowTokens.badge
                        radius: width / 2
                        color: VitrailTokens.solid("foreground", colorsBackHover.hovered ? 0.14 : 0.08, root.rowBase)

                        VitrailIcon {
                            anchors.centerIn: parent
                            icon: "arrow_back"
                            pixelSize: root.rowTokens.icon
                            color: root.inkColor
                        }
                    }

                    VitrailText {
                        Layout.fillWidth: true
                        variant: "body"
                        fontWeight: "medium"
                        color: root.inkColor
                        elide: Text.ElideRight
                        text: root.t("desktop.menu.back")
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.page = "main"
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: colorsContent.implicitHeight + 20
                implicitWidth: root.contentWidth
                implicitHeight: colorsContent.implicitHeight + 20

                Rectangle {
                    anchors.fill: parent
                    topLeftRadius: root.rowTokens.radiusInner
                    topRightRadius: root.rowTokens.radiusInner
                    bottomLeftRadius: root.rowTokens.radiusOuter
                    bottomRightRadius: root.rowTokens.radiusOuter
                    color: VitrailTokens.solid("foreground", 0.055, root.rowBase)
                }

                ColumnLayout {
                    id: colorsContent

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 10
                    spacing: VitrailTokens.gap("sm")

                    VitrailText {
                        Layout.leftMargin: VitrailTokens.gap("xs")
                        variant: "label"
                        text: root.t("theme.mode")
                    }

                    VitrailSegmented {
                        objectName: "desktopMenuTheme"

                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        Layout.preferredWidth: 1
                        options: [
                            { key: "light", icon: "light_mode", label: root.t("theme.light") },
                            { key: "dark", icon: "dark_mode", label: root.t("theme.dark") },
                            { key: "auto", icon: "contrast", label: root.t("theme.auto") }
                        ]
                        current: String(root.current("appearance", "auto"))
                        onSelected: function (chosen) { root.choose("appearance", chosen) }
                    }

                    VitrailText {
                        Layout.leftMargin: VitrailTokens.gap("xs")
                        variant: "label"
                        text: root.t("palette.scheme")
                    }

                    VitrailSegmented {
                        objectName: "desktopMenuScheme"

                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        Layout.preferredWidth: 1
                        options: ["tonal", "content", "expressive", "fidelity", "vibrant",
                                  "neutral", "monochrome", "rainbow", "fruit-salad", "smart"]
                                 .map(function (key) {
                                     return { key: key, label: root.t("palette.scheme." + key) }
                                 })
                        current: String(root.current("colorScheme", "tonal"))
                        onSelected: function (chosen) { root.choose("colorScheme", chosen) }
                    }

                    VitrailText {
                        Layout.leftMargin: VitrailTokens.gap("xs")
                        variant: "label"
                        text: root.t("palette.contrast")
                    }

                    VitrailSegmented {
                        objectName: "desktopMenuContrast"

                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        Layout.preferredWidth: 1
                        options: [
                            { key: "-1", label: root.t("palette.contrast.low") },
                            { key: "0", label: root.t("palette.contrast.standard") },
                            { key: "1", label: root.t("palette.contrast.high") }
                        ]
                        current: String(Number(root.current("colorContrast", 0)))
                        onSelected: function (chosen) { root.choose("colorContrast", chosen) }
                    }

                    VitrailText {
                        Layout.leftMargin: VitrailTokens.gap("xs")
                        variant: "label"
                        text: root.t("surface.material")
                    }

                    VitrailSegmented {
                        objectName: "desktopMenuSurface"

                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        Layout.preferredWidth: 1
                        options: [
                            { key: "solid", icon: "square", label: root.t("surface.solid") },
                            { key: "glass", icon: "blur_on", label: root.t("surface.glass") }
                        ]
                        current: String(root.current("surfaceStyle", "glass"))
                        onSelected: function (chosen) { root.choose("surfaceStyle", chosen) }
                    }
                }
            }
        }

        // --- presets -----------------------------------------------------------
        ColumnLayout {
            Layout.fillWidth: true
            visible: root.page === "presets"
            spacing: root.rowTokens.gap

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: root.rowTokens.height
                implicitWidth: root.contentWidth
                implicitHeight: root.rowTokens.height

                HoverHandler {
                    id: presetsBackHover
                }

                Rectangle {
                    objectName: "rowBg"
                    anchors.fill: parent
                    topLeftRadius: root.rowTokens.radiusOuter
                    topRightRadius: root.rowTokens.radiusOuter
                    bottomLeftRadius: root.rowTokens.radiusInner
                    bottomRightRadius: root.rowTokens.radiusInner
                    color: VitrailTokens.solid("foreground", presetsBackHover.hovered ? 0.12 : 0.055, root.rowBase)
                    border.width: presetsBackHover.hovered ? 1 : 0
                    border.color: root.hoverBorder

                    Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 12
                    spacing: 12

                    Rectangle {
                        Layout.preferredWidth: root.rowTokens.badge
                        Layout.preferredHeight: root.rowTokens.badge
                        radius: width / 2
                        color: VitrailTokens.solid("foreground", presetsBackHover.hovered ? 0.14 : 0.08, root.rowBase)

                        VitrailIcon {
                            anchors.centerIn: parent
                            icon: "arrow_back"
                            pixelSize: root.rowTokens.icon
                            color: root.inkColor
                        }
                    }

                    VitrailText {
                        Layout.fillWidth: true
                        variant: "body"
                        fontWeight: "medium"
                        color: root.inkColor
                        elide: Text.ElideRight
                        text: root.t("desktop.menu.back")
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.page = "main"
                }
            }

            Flickable {
                id: presetScroll

                Layout.fillWidth: true
                Layout.preferredHeight: implicitHeight
                implicitWidth: root.contentWidth
                implicitHeight: Math.min(presetColumn.implicitHeight, VitrailTokens.desktopEdit.presetList.height)
                contentHeight: presetColumn.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                clip: true

                ColumnLayout {
                    id: presetColumn

                    width: presetScroll.width > 0 ? presetScroll.width : root.contentWidth
                    spacing: root.rowTokens.gap

                    Repeater {
                        model: root.factory.map(function (item) {
                            return {
                                id: item.id,
                                icon: "auto_awesome",
                                label: root.t(item.nameKey),
                                values: item.values,
                                raw: item
                            }
                        }).concat(root.saved.map(function (item) {
                            return {
                                id: item.id,
                                icon: "star",
                                label: item.name,
                                values: item.values,
                                raw: item
                            }
                        }))

                        delegate: Item {
                            required property var modelData

                            Layout.fillWidth: true
                            Layout.preferredHeight: root.rowTokens.height
                            implicitWidth: root.contentWidth
                            implicitHeight: root.rowTokens.height
                            objectName: "desktopMenuPreset-" + modelData.id

                            HoverHandler {
                                id: presetHover
                            }

                            Rectangle {
                                objectName: "rowBg"
                                anchors.fill: parent
                                radius: root.rowTokens.radiusInner
                                color: VitrailTokens.solid("foreground", presetHover.hovered ? 0.12 : 0.055, root.rowBase)
                                border.width: presetHover.hovered ? 1 : 0
                                border.color: root.hoverBorder

                                Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 12
                                spacing: 12

                                Rectangle {
                                    Layout.preferredWidth: root.rowTokens.badge
                                    Layout.preferredHeight: root.rowTokens.badge
                                    radius: width / 2
                                    color: VitrailTokens.solid("foreground", presetHover.hovered ? 0.14 : 0.08, root.rowBase)

                                    VitrailIcon {
                                        anchors.centerIn: parent
                                        icon: modelData.icon
                                        pixelSize: root.rowTokens.icon
                                        color: root.inkColor
                                    }
                                }

                                VitrailText {
                                    Layout.fillWidth: true
                                    variant: "body"
                                    fontWeight: "medium"
                                    color: root.inkColor
                                    elide: Text.ElideRight
                                    text: modelData.label
                                }

                                VitrailIcon {
                                    visible: Presets.matches(modelData.raw, root.prefs)
                                    icon: "check"
                                    size: "sm"
                                    tone: "primary"
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.presetApplied(modelData.values)
                            }
                        }
                    }
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: root.rowTokens.height
                implicitWidth: root.contentWidth
                implicitHeight: root.rowTokens.height
                visible: !root.saving

                HoverHandler {
                    id: saveRowHover
                }

                Rectangle {
                    objectName: "rowBg"
                    anchors.fill: parent
                    topLeftRadius: root.rowTokens.radiusInner
                    topRightRadius: root.rowTokens.radiusInner
                    bottomLeftRadius: root.rowTokens.radiusOuter
                    bottomRightRadius: root.rowTokens.radiusOuter
                    color: VitrailTokens.solid("foreground", saveRowHover.hovered ? 0.12 : 0.055, root.rowBase)
                    border.width: saveRowHover.hovered ? 1 : 0
                    border.color: root.hoverBorder

                    Behavior on color { ColorAnimation { duration: VitrailTokens.duration("fast") } }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 12
                    spacing: 12

                    Rectangle {
                        Layout.preferredWidth: root.rowTokens.badge
                        Layout.preferredHeight: root.rowTokens.badge
                        radius: width / 2
                        color: VitrailTokens.solid("foreground", saveRowHover.hovered ? 0.14 : 0.08, root.rowBase)

                        VitrailIcon {
                            anchors.centerIn: parent
                            icon: "save"
                            pixelSize: root.rowTokens.icon
                            color: root.inkColor
                        }
                    }

                    VitrailText {
                        Layout.fillWidth: true
                        variant: "body"
                        fontWeight: "medium"
                        color: root.inkColor
                        elide: Text.ElideRight
                        text: root.t("desktop.menu.preset.save")
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.saving = true
                        Qt.callLater(function () { presetName.forceActiveFocus() })
                    }
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: saveFormContent.implicitHeight + 20
                implicitWidth: root.contentWidth
                implicitHeight: saveFormContent.implicitHeight + 20
                visible: root.saving

                Rectangle {
                    anchors.fill: parent
                    topLeftRadius: root.rowTokens.radiusInner
                    topRightRadius: root.rowTokens.radiusInner
                    bottomLeftRadius: root.rowTokens.radiusOuter
                    bottomRightRadius: root.rowTokens.radiusOuter
                    color: VitrailTokens.solid("foreground", 0.055, root.rowBase)
                }

                ColumnLayout {
                    id: saveFormContent

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 10
                    spacing: VitrailTokens.gap("xs")

                    VitrailField {
                        id: presetName

                        objectName: "desktopMenuPresetName"

                        Layout.fillWidth: true
                        variant: "outline"
                        size: "sm"
                        label: root.t("desktop.menu.preset.name")
                        text: root.draftName
                        onTextChanged: root.draftName = text
                        onAccepted: root.saveLook()
                        onEscaped: root.saving = false
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: VitrailTokens.gap("xs")

                        VitrailButton {
                            Layout.fillWidth: true
                            variant: "tonal"
                            size: "sm"
                            icon: "save"
                            text: root.t("presets.save")
                            onClicked: root.saveLook()
                        }

                        VitrailButton {
                            variant: "text"
                            size: "sm"
                            text: root.t("dialog.cancel")
                            onClicked: root.saving = false
                        }
                    }
                }
            }
        }
    }
}
