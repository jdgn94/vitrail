import QtQuick
import QtQuick.Layouts
import ".."
import "../kit"
import "../kit/base"
import "../kit/frame.js" as Frame
import "../layouts.js" as Layouts

// The bar as it hangs on its edge, in the editor: only the strip, nothing
// behind it. It draws what the bar draws on screen — the real element
// components (the shell hands them in through `componentFor`), a chip as the
// bar's own pill around its members (BarChip), a divider as its hairline
// (BarDivider) — with the document's density and the bar's edge, style
// (docked, floating, islands), radius and opacity. It draws the document the
// editor is about to write, so a drag reorders the strip before the pointer is
// released, and the group (or chip) the drop would land in wears the primary
// tint. Only the entries the bar would draw are here: a hidden element, an
// empty chip and an element with nothing to show are left out exactly as the
// bar leaves them out. The strip is inert: the preview's buttons show their
// live faces but take no clicks and no hover.
// The strip shrinks to fit its box when the elements are longer than it.
Item {
    id: root

    property var doc: null
    property var strings: ({})
    // The drop the drag is heading for ({ kind, group, chip }), if any.
    property var target: null
    // The bar's edge and style (bar.ini `barEdge`, `barStyle`), the screen
    // frame's style when it has borders, and the opacity.
    property string edge: "left"
    property string variant: ""
    property string frameVariant: ""
    property real opacityLevel: VitrailTokens.opacity
    // The shell's own element components and visibility rule
    // (bar/shell.qml): the preview wears the bar's live faces, not a stand-in.
    property var componentFor: function (id) { return null }
    property var entryVisible: function (entry) { return true }

    readonly property var style: VitrailStyle.resolve("bar", root.variant)
    readonly property bool centered: !!root.style.centered
    readonly property bool vertical: root.edge === "left" || root.edge === "right"
    readonly property real densityScale: root.doc && VitrailTokens.density[root.doc.density] !== undefined
                                         ? VitrailTokens.density[root.doc.density] : 1
    readonly property int gap: Math.round(VitrailTokens.gap(root.style.gap) * root.densityScale)
    readonly property var frameStyle: VitrailStyle.resolve("frame", root.frameVariant)
    readonly property var layout: Frame.layout(root.frameStyle, root.style, root.edge, {
        frame: VitrailTokens.frame,
        bar: VitrailTokens.bar,
        gap: root.gap,
        radius: VitrailTokens.radius
    })
    // The bar's side of the frame: where the screen edge is for this strip.
    readonly property string side: root.vertical ? (root.edge === "left" ? "left" : "right")
                                                 : (root.edge === "top" ? "top" : "bottom")
    // A docked, non-islands bar IS the frame's thick side; the strip is then
    // the frame itself (one shape, one tint). Anything else leaves the frame
    // as the border band at the edge, with the bar drawn inside it.
    readonly property bool frameIsBar: root.style.docked && !root.style.islands
    readonly property bool frameDrawn: root.frameStyle.border === true || root.frameIsBar
    // What the frame leaves open on the bar's side: the bar itself when it is
    // the frame, the border when the frame stays a border.
    readonly property var frameHole: {
        var hole = { left: 0, top: 0, right: 0, bottom: 0 }
        hole[root.side] = root.frameIsBar ? VitrailTokens.bar : root.layout.hole[root.side]
        return hole
    }
    // The strip's distance from the box (0 docked) and its inner padding.
    readonly property real inset: root.layout.bar.margin
    readonly property real pad: root.layout.bar.padding + root.gap
    readonly property real thickness: VitrailTokens.bar
    // The shortest strip that keeps the three groups apart, with the centre
    // group centred as the bar centres it.
    readonly property real startLen: root.lengthOf(startSlot)
    readonly property real centerLen: root.lengthOf(centerSlot)
    readonly property real endLen: root.lengthOf(endSlot)
    readonly property int activeSlotCount: (root.startLen > 0 ? 1 : 0)
                                           + (root.centerLen > 0 ? 1 : 0)
                                           + (root.endLen > 0 ? 1 : 0)
    readonly property real clusterLen: root.startLen + root.centerLen + root.endLen
                                       + Math.max(0, root.activeSlotCount - 1) * root.gap
    readonly property real naturalLength: root.centered
                                          ? 2 * root.pad + root.clusterLen
                                          : 2 * root.pad + 2 * VitrailTokens.gap("lg")
                                            + root.lengthOf(centerSlot)
                                            + 2 * Math.max(root.lengthOf(startSlot), root.lengthOf(endSlot))
    readonly property real available: Math.max(1, (root.vertical ? root.height : root.width) - 2 * root.inset)
    readonly property real fit: Math.min(1, root.available / Math.max(1, root.naturalLength))
    readonly property real stripLength: Math.max(root.naturalLength, root.available / root.fit)

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    function lengthOf(slot) {
        return root.vertical ? slot.implicitHeight : slot.implicitWidth
    }

    // Every entry of one group the bar would draw: a hidden element, an
    // empty chip and a hidden member are not here (bar/layouts.js).
    function entries(group) {
        if (!root.doc || !root.doc.order)
            return []
        return Layouts.entries(root.doc.order[group] || [], root.doc.hidden || [], "bar",
                               root.doc.chips || {})
    }

    function groupTargeted(group) {
        return root.target !== null && root.target.kind === "group" && root.target.group === group
    }

    function chipTargeted(chip) {
        return root.target !== null && root.target.kind === "chip" && root.target.chip === chip
    }

    implicitWidth: root.vertical ? (root.thickness + 2 * root.inset) * root.fit : 0
    implicitHeight: root.vertical ? 0 : (root.thickness + 2 * root.inset) * root.fit

    // One group's slot: the drop marker behind it, then its entries.
    component Slot: GridLayout {
        id: slot

        // Inline components do not see the file's ids: the preview comes in.
        required property var preview
        property string group: ""

        objectName: "barPreviewGroup-" + slot.group
        flow: slot.preview.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
        rowSpacing: slot.preview.gap
        columnSpacing: slot.preview.gap

        Repeater {
            model: slot.preview.entries(slot.group)

            // One face per entry: the bar's own element, its chip or its
            // divider, loaded from the components the shell hands in.
            delegate: Loader {
                id: cell

                required property var modelData

                Layout.alignment: Qt.AlignCenter
                // The editor is built once and hidden: its elements (and
                // their timers and processes) exist only while the strip is
                // on screen.
                active: slot.preview.visible
                sourceComponent: cell.modelData.divider === true ? dividerPart
                               : (cell.modelData.chip !== undefined ? chipPart : elementPart)

                Component {
                    id: dividerPart

                    BarDivider {
                        objectName: "barPreviewDivider-" + cell.modelData.id
                        vertical: slot.preview.vertical
                    }
                }

                Component {
                    id: chipPart

                    Item {
                        implicitWidth: chip.implicitWidth
                        implicitHeight: chip.implicitHeight

                        // The chip a drop would land in.
                        VitrailSurface {
                            objectName: "barPreviewChipTarget-" + cell.modelData.chip
                            visible: slot.preview.chipTargeted(cell.modelData.chip)
                            anchors.fill: parent
                            anchors.margins: -VitrailTokens.gap("xs")
                            radius: height / 2
                            tint: VitrailTokens.color("primary")
                            opacityLevel: VitrailTokens.barPreview.target
                        }

                        BarChip {
                            id: chip

                            objectName: "barPreviewChip-" + cell.modelData.chip
                            anchors.fill: parent
                            vertical: slot.preview.vertical
                            ids: cell.modelData.ids
                            componentFor: slot.preview.componentFor
                        }
                    }
                }

                Component {
                    id: elementPart

                    BarEntry {
                        objectName: "barPreviewElement-" + cell.modelData.id
                        vertical: slot.preview.vertical
                        contentVisible: slot.preview.entryVisible(cell.modelData)
                        sourceComponent: slot.preview.componentFor(cell.modelData.id)
                    }
                }
            }
        }
    }

    // The strip at its natural size, scaled down only when the box is short.
    // Inert: the preview must not open a popup or a tooltip.
    Item {
        id: box

        objectName: "barPreviewStrip"

        readonly property real along: root.stripLength
        readonly property real across: root.thickness
        readonly property real clusterStart: (box.along - root.clusterLen) / 2
        readonly property real startClusterPos: box.clusterStart
        readonly property real centerClusterPos: box.clusterStart + (root.startLen > 0 ? root.startLen + root.gap : 0)
        readonly property real endClusterPos: box.centerClusterPos + (root.centerLen > 0 ? root.centerLen + root.gap : 0)

        enabled: false
        x: root.inset * root.fit
        y: root.inset * root.fit
        width: root.vertical ? box.across : box.along
        height: root.vertical ? box.along : box.across
        scale: root.fit
        transformOrigin: Item.TopLeft

        // The screen frame at the bar's edge, when it has borders or when the
        // docked bar is its thick side: the strip wears the bar's real frame.
        VitrailFrame {
            objectName: "barPreviewFrame"
            anchors.fill: parent
            visible: root.frameDrawn
            variant: root.frameVariant
            hole: root.frameHole
            radius: root.layout.radius
            fillet: root.layout.fillet
            opacityLevel: root.opacityLevel
        }

        // A floating bar is its own rounded island; a docked one is part of
        // the frame (square, flush); an islands bar draws one per group.
        VitrailSurface {
            objectName: "barPreviewSurface"
            anchors.fill: parent
            visible: !root.style.islands && !root.frameIsBar
            style: VitrailTokens.surfaceMode
            radius: root.style.docked ? 0 : VitrailTokens.radius
            tint: VitrailTokens.color("surface")
            opacityLevel: root.opacityLevel
        }

        Repeater {
            model: root.style.islands && !root.centered ? [startSlot, centerSlot, endSlot] : []

            delegate: VitrailSurface {
                required property Item modelData

                visible: modelData.implicitWidth > 0 && modelData.implicitHeight > 0
                x: root.vertical ? 0 : modelData.x - root.gap
                y: root.vertical ? modelData.y - root.gap : 0
                width: root.vertical ? box.across : modelData.width + 2 * root.gap
                height: root.vertical ? modelData.height + 2 * root.gap : box.across
                style: VitrailTokens.surfaceMode
                radius: VitrailTokens.radius
                tint: VitrailTokens.color("surface")
                opacityLevel: root.opacityLevel
            }
        }

        VitrailSurface {
            objectName: "barPreviewCenteredIsland"
            visible: root.style.islands && root.centered && root.activeSlotCount > 0
            x: root.vertical ? 0 : box.clusterStart - root.gap
            y: root.vertical ? box.clusterStart - root.gap : 0
            width: root.vertical ? box.across : root.clusterLen + 2 * root.gap
            height: root.vertical ? root.clusterLen + 2 * root.gap : box.across
            style: VitrailTokens.surfaceMode
            radius: VitrailTokens.radius
            tint: VitrailTokens.color("surface")
            opacityLevel: root.opacityLevel
        }

        // The group a drop would land in.
        Repeater {
            model: [startSlot, centerSlot, endSlot]

            delegate: VitrailSurface {
                required property Item modelData

                objectName: "barPreviewTarget-" + modelData.group
                visible: root.groupTargeted(modelData.group)
                x: root.vertical ? VitrailTokens.gap("xs") : modelData.x - root.gap
                y: root.vertical ? modelData.y - root.gap : VitrailTokens.gap("xs")
                width: root.vertical ? box.across - 2 * VitrailTokens.gap("xs")
                                     : Math.max(modelData.width, VitrailTokens.size("body")) + 2 * root.gap
                height: root.vertical ? Math.max(modelData.height, VitrailTokens.size("body")) + 2 * root.gap
                                      : box.across - 2 * VitrailTokens.gap("xs")
                radius: Math.min(width, height) / 2
                tint: VitrailTokens.color("primary")
                opacityLevel: VitrailTokens.barPreview.target
            }
        }

        Slot {
            id: startSlot

            preview: root
            group: "start"
            x: root.vertical ? (box.across - width) / 2
                             : (root.centered ? box.startClusterPos : root.pad)
            y: root.vertical ? (root.centered ? box.startClusterPos : root.pad)
                             : (box.across - height) / 2
        }

        Slot {
            id: centerSlot

            preview: root
            group: "center"
            x: root.vertical ? (box.across - width) / 2
                             : (root.centered ? box.centerClusterPos : (box.along - width) / 2)
            y: root.vertical ? (root.centered ? box.centerClusterPos : (box.along - height) / 2)
                             : (box.across - height) / 2
        }

        Slot {
            id: endSlot

            preview: root
            group: "end"
            x: root.vertical ? (box.across - width) / 2
                             : (root.centered ? box.endClusterPos : box.along - width - root.pad)
            y: root.vertical ? (root.centered ? box.endClusterPos : box.along - height - root.pad)
                             : (box.across - height) / 2
        }
    }
}
