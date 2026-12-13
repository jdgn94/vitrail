import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../elements.js" as Elements

// One bar element's block in the Bar tab's Elements sub-tab: its glyph and title,
// the "only while active" switch every element has, and (as children) its own
// options (settings/<Id>Settings.qml). `elementId` is the element's id in
// bar/widgets.js and the one its popup's gear opens; the glyph is the
// registry's.
Section {
    id: section

    property string elementId: ""
    property var colors
    property var prefs
    property var strings
    // ~/.cache/vitrail: the Disks block reads the bar's drive list from it.
    property string cacheDir: ""
    // The block sits under the element's row in the editor, which already
    // names it: no second heading there.
    property bool titled: true
    // The "only while active" row applies to the elements that carry an
    // active state (bar/widgets.js). The workspaces are always live, so their
    // block hides it.
    property bool showMode: true

    // A block may send the user to the page that owns a shared setting (the
    // Do Not Disturb apps live on Bar → Notifications).
    signal openCategory(string category, string tab)

    readonly property var activeOnly: Elements.activeOnly(section.prefs.barActiveOnly)

    function t(key) {
        var value = section.strings[key]
        return value === undefined ? key : value
    }

    icon: section.titled ? Elements.icon(section.elementId) : ""
    title: section.titled ? section.t("bar.widget." + section.elementId) : ""
    foreground: section.colors.foreground
    accent: section.colors.primary

    VitrailSettingRow {
        Layout.fillWidth: true
        visible: section.showMode
        label: section.t("bar.elements.showMode")
        foreground: section.colors.foreground
        muted: section.colors.muted

        VitrailSegmented {
            objectName: "showMode"
            options: [
                { key: "always", label: section.t("bar.elements.showMode.always") },
                { key: "active", label: section.t("bar.elements.showMode.active") }
            ]
            current: Elements.showMode(section.activeOnly, section.elementId)
            foreground: section.colors.foreground
            accent: section.colors.primary
            onSelected: function (key) {
                section.prefs.barActiveOnly = Elements.withShowMode(section.activeOnly, section.elementId, key)
            }
        }
    }
}
