import QtQuick
import QtQuick.Layouts
import "../../../kit"
import "../../../kit/base"
import "../../../bar/elements.js" as Elements

// One bar element's block in the Bar category's Elements tab: its glyph and title,
// the "only while active" switch every element has, and (as children) its own
// options (settings/<Id>Settings.qml). `elementId` is the element's id in
// bar/widgets.js and the one its popup's gear opens; the glyph is the
// registry's.
Section {
    id: section

    property string elementId: ""
    property var palette
    property var prefs
    property var strings
    // ~/.cache/vitrail: the Disks block reads the bar's drive list from it.
    property string cacheDir: ""
    // The block sits under the element's row in the editor, which already
    // names it: no second heading there.
    property bool titled: true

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
    foreground: section.palette.foreground
    accent: section.palette.primary

    VitrailSettingRow {
        Layout.fillWidth: true
        label: section.t("bar.elements.showMode")
        foreground: section.palette.foreground
        muted: section.palette.muted

        VitrailSegmented {
            objectName: "showMode"
            options: [
                { key: "always", label: section.t("bar.elements.showMode.always") },
                { key: "active", label: section.t("bar.elements.showMode.active") }
            ]
            current: Elements.showMode(section.activeOnly, section.elementId)
            foreground: section.palette.foreground
            accent: section.palette.primary
            onSelected: function (key) {
                section.prefs.barActiveOnly = Elements.withShowMode(section.activeOnly, section.elementId, key)
            }
        }
    }
}
