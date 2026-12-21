import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "resources.js" as Resources

// One graph of the Resources popup: the name and the current value on top, the
// history below. `second` is an optional second series drawn over the first on
// the same axis (the network's upload over its download). A series with no
// reading at all swaps the graph for one calm line (`missing`), so a machine
// without a thermal zone or a disk is told instead of shown a flat zero.
ColumnLayout {
    id: root

    property string icon: ""
    property string label: ""
    property string hardwareName: ""
    property string hardwareSpecs: ""
    property string valueText: "--"
    property string secondValueText: ""
    property var values: []
    property var second: null
    property real maximum: 100
    property string tone: "primary"
    property string secondTone: "info"
    // What the calm line says when nothing has ever been read.
    property string missing: ""
    property bool tileMode: true
    property string fontFamily: ""
    property string fontWeight: ""
    property bool italic: false
    readonly property var primaryFamily: VitrailVariants.tone[root.tone] || VitrailVariants.tone.primary
    readonly property var secondaryFamily: VitrailVariants.tone[root.secondTone] || VitrailVariants.tone.info
    readonly property color primaryColor: VitrailTokens.color(root.primaryFamily.role, VitrailTokens.color("foreground", "transparent"))
    readonly property color secondaryColor: VitrailTokens.color(root.secondaryFamily.role, VitrailTokens.color("foreground", "transparent"))
    readonly property bool hasData: Resources.hasData({ a: root.values }, "a")
                                    || (root.second !== null && Resources.hasData({ a: root.second }, "a"))

    spacing: 2

    RowLayout {
        Layout.fillWidth: true
        spacing: VitrailTokens.gap("sm")

        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 24
            implicitHeight: 24
            radius: 12
            color: Qt.alpha(root.primaryColor, 0.14)

            VitrailIcon {
                anchors.centerIn: parent
                icon: root.icon
                size: "sm"
                container: false
                tone: root.tone
            }
        }

        VitrailText {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            variant: "label"
            family: root.fontFamily
            font.weight: root.fontWeight === "bold" ? Font.Bold
                         : root.fontWeight === "medium" ? Font.Medium
                         : root.fontWeight === "regular" ? Font.Normal
                         : Font.DemiBold
            italic: root.italic
            elide: Text.ElideRight
            text: root.label
        }

        Rectangle {
            visible: root.secondValueText !== ""
            Layout.alignment: Qt.AlignVCenter
            implicitHeight: Math.max(18, secondValueLabel.implicitHeight + 4)
            implicitWidth: secondValueLabel.implicitWidth + 12
            radius: height / 2
            color: Qt.alpha(root.secondaryColor, 0.14)

            VitrailText {
                id: secondValueLabel
                objectName: "secondValue"

                anchors.centerIn: parent
                variant: "label"
                family: root.fontFamily
                font.weight: root.fontWeight === "bold" ? Font.Bold
                             : root.fontWeight === "medium" ? Font.Medium
                             : root.fontWeight === "regular" ? Font.Normal
                             : Font.DemiBold
                italic: root.italic
                opacity: 1
                color: root.secondaryColor
                font.features: ({ "tnum": 1 })
                text: root.secondValueText
            }
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 0
        visible: root.hardwareName !== "" || root.hardwareSpecs !== ""

        VitrailText {
            objectName: "hardwareName"

            Layout.fillWidth: true
            visible: root.hardwareName !== ""
            variant: "label"
            family: root.fontFamily
            font.weight: root.fontWeight === "bold" ? Font.Bold
                         : root.fontWeight === "medium" ? Font.Medium
                         : root.fontWeight === "regular" ? Font.Normal
                         : Font.Medium
            italic: root.italic
            opacity: 0.88
            elide: Text.ElideRight
            maximumLineCount: 1
            text: root.hardwareName
        }

        VitrailText {
            objectName: "hardwareSpecs"

            Layout.fillWidth: true
            visible: root.hardwareSpecs !== ""
            variant: "label"
            family: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            opacity: 0.62
            elide: Text.ElideRight
            maximumLineCount: 1
            font.features: ({ "tnum": 1 })
            text: root.hardwareSpecs
        }
    }

    VitrailText {
        objectName: "value"

        Layout.fillWidth: true
        variant: "body"
        family: root.fontFamily
        font.weight: root.fontWeight === "bold" ? Font.Bold
                     : root.fontWeight === "medium" ? Font.Medium
                     : root.fontWeight === "regular" ? Font.Normal
                     : Font.Bold
        italic: root.italic
        font.features: ({ "tnum": 1 })
        opacity: 1
        elide: Text.ElideRight
        color: VitrailTokens.color("foreground", "transparent")
        text: root.valueText
    }

    VitrailSparkline {
        objectName: "graph"

        Layout.fillWidth: true
        Layout.fillHeight: root.tileMode
        Layout.minimumHeight: root.tileMode ? 44 : VitrailTokens.size("display") * 1.2
        visible: root.hasData
        values: root.values
        maximum: root.maximum
        capacity: Resources.CAPACITY
        tone: root.tone
        smooth: true
        showEndpoint: true

        VitrailSparkline {
            objectName: "secondGraph"

            anchors.fill: parent
            visible: root.second !== null
            values: root.second || []
            maximum: root.maximum
            capacity: Resources.CAPACITY
            tone: root.secondTone
            showGrid: false
            smooth: true
            showEndpoint: true
        }
    }

    VitrailText {
        objectName: "missing"

        Layout.fillWidth: true
        Layout.fillHeight: root.tileMode
        visible: !root.hasData
        variant: "label"
        family: root.fontFamily
        fontWeight: root.fontWeight
        italic: root.italic
        opacity: 0.7
        verticalAlignment: Text.AlignVCenter
        wrapMode: Text.WordWrap
        text: root.missing
    }
}
