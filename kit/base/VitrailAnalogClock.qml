import QtQuick
import QtQuick.Shapes
import ".."
import "../clock.js" as Clock

// Analog dial primitive rendering the four approved clock faces (analogClassic,
// analogClassicMinimal, analogModern, analogMinimal) with configurable
// background shapes and hand styles using tokens from VitrailTokens.clock.
Item {
    id: root

    property date now: new Date()
    property string variant: "analogClassic"
    property string size: "md"
    property real diameter: 0
    property string timeFormat: "24h"
    property bool showAmPm: true
    property string fontFamily: ""
    property string fontWeight: ""
    property bool italic: false
    property string analogBackground: "circle"
    property string analogHands: "classic"
    property real backgroundOpacity: 1
    property real edgeMargin: 0.5
    property bool showSeconds: true

    objectName: "analogClockFace"

    readonly property var look: VitrailStyle.resolve("clock", root.variant)
    readonly property string resolvedBackground: Clock.analogBackground(root.analogBackground)
    readonly property string resolvedHands: Clock.analogHands(root.analogHands)
    readonly property real resolvedBgOpacity: Clock.clampOpacity(root.backgroundOpacity, 1)
    readonly property real resolvedEdgeMargin: Clock.clampMargin(root.edgeMargin, 0.5)
    readonly property real resolvedNumeralInsetAll: Clock.analogNumeralInset(root.resolvedEdgeMargin, true)
    readonly property real resolvedNumeralInsetCardinal: Clock.analogNumeralInset(root.resolvedEdgeMargin, false)
    readonly property real resolvedTickInset: Clock.analogTickInset(root.resolvedEdgeMargin)
    readonly property bool hasSeconds: root.showSeconds && root.look.seconds === true
    readonly property real dialSize: root.diameter > 0
                                     ? root.diameter
                                     : (VitrailTokens.clock.dial[root.size] || VitrailTokens.clock.dial.md)
    readonly property real dialRadius: root.dialSize / 2
    readonly property var angles: Clock.handAngles(root.now)
    readonly property string period: Clock.timeParts(root.now, root.timeFormat, root.showAmPm).period
    readonly property string shapeKind: root.resolvedBackground === "squircle" ? "square"
                                      : root.resolvedBackground === "cookie" ? "cookie12"
                                      : root.resolvedBackground === "clover" ? "cookie4"
                                      : root.resolvedBackground === "flower" ? "cookie6"
                                      : root.resolvedBackground === "sunny" ? "sunny"
                                      : root.resolvedBackground === "gem" ? "gem"
                                      : "circle"
    readonly property var numeralValues: {
        if (root.look.numerals === "all")
            return [
                { text: "12", angle: 0 }, { text: "1", angle: 30 }, { text: "2", angle: 60 },
                { text: "3", angle: 90 }, { text: "4", angle: 120 }, { text: "5", angle: 150 },
                { text: "6", angle: 180 }, { text: "7", angle: 210 }, { text: "8", angle: 240 },
                { text: "9", angle: 270 }, { text: "10", angle: 300 }, { text: "11", angle: 330 }
            ]
        if (root.look.numerals === "cardinal")
            return [
                { text: "12", angle: 0 },
                { text: "3", angle: 90 },
                { text: "6", angle: 180 },
                { text: "9", angle: 270 }
            ]
        return []
    }
    readonly property var tickEntries: {
        var mode = root.look.ticks
        if (mode === "none" || !mode)
            return []
        var list = []
        if (mode === "nonCardinal") {
            var hours = [1, 2, 4, 5, 7, 8, 10, 11]
            for (var i = 0; i < hours.length; i++)
                list.push({ angle: hours[i] * 30, cardinal: false })
            return list
        }
        if (mode === "cardinal") {
            for (var c = 0; c < 4; c++)
                list.push({ angle: c * 90, cardinal: true })
            return list
        }
        if (mode === "modern12") {
            for (var h = 0; h < 12; h++)
                list.push({ angle: h * 30, cardinal: h % 3 === 0 })
            return list
        }
        return []
    }
    readonly property int tickCount: root.tickEntries.length
    readonly property var simpleHands: [
        {
            visible: root.resolvedHands === "classic",
            lengthRatio: VitrailTokens.clock.hand.hour.length,
            tailRatio: VitrailTokens.clock.hand.hour.tail,
            strokeWidth: VitrailTokens.clock.hand.hour.width,
            angle: root.angles.hour,
            color: VitrailTokens.color("foreground", "transparent")
        },
        {
            visible: root.resolvedHands === "classic",
            lengthRatio: VitrailTokens.clock.hand.minute.length,
            tailRatio: VitrailTokens.clock.hand.minute.tail,
            strokeWidth: VitrailTokens.clock.hand.minute.width,
            angle: root.angles.minute,
            color: VitrailTokens.color("foreground", "transparent")
        },
        {
            visible: root.resolvedHands === "minimal",
            lengthRatio: VitrailTokens.clock.minimalHand.hourLength,
            tailRatio: 0,
            strokeWidth: VitrailTokens.clock.minimalHand.hourWidth,
            angle: root.angles.hour,
            color: VitrailTokens.color("foreground", "transparent")
        },
        {
            visible: root.resolvedHands === "minimal",
            lengthRatio: VitrailTokens.clock.minimalHand.minuteLength,
            tailRatio: 0,
            strokeWidth: VitrailTokens.clock.minimalHand.minuteWidth,
            angle: root.angles.minute,
            color: VitrailTokens.color("foreground", "transparent")
        },
        {
            visible: (root.resolvedHands === "classic"
                      || root.resolvedHands === "needle"
                      || root.resolvedHands === "lollipop") && root.hasSeconds,
            lengthRatio: VitrailTokens.clock.hand.second.length,
            tailRatio: VitrailTokens.clock.hand.second.tail,
            strokeWidth: VitrailTokens.clock.hand.second.width,
            angle: root.angles.second,
            color: VitrailTokens.color("primary", "transparent")
        }
    ]

    implicitWidth: root.dialSize
    implicitHeight: root.dialSize

    Item {
        id: dial

        anchors.centerIn: parent
        width: root.dialSize
        height: root.dialSize

        VitrailShape {
            readonly property color baseFill: root.resolvedBackground === "circle"
                                              ? VitrailTokens.solid("surface", VitrailTokens.clock.surfaceOpacity)
                                              : (root.resolvedBackground === "squircle"
                                                 ? VitrailTokens.solid("surfaceHigh", VitrailTokens.clock.shapeOpacity)
                                                 : VitrailTokens.solid("primary", VitrailTokens.clock.filledOpacity))
            readonly property real strokeScale: Math.max(0.25, root.resolvedBgOpacity)

            visible: root.resolvedBackground !== "none"
            anchors.fill: parent
            kind: root.shapeKind
            fill: Qt.alpha(baseFill, root.resolvedBgOpacity)
            stroke: root.resolvedBackground === "filled" || root.resolvedBackground === "none"
                    ? "transparent"
                    : (root.resolvedBackground === "circle"
                       ? Qt.alpha(VitrailTokens.color("primary", "transparent"), VitrailTokens.clock.ringOpacity * 2)
                       : (root.resolvedBackground === "squircle"
                          ? Qt.alpha(VitrailTokens.color("primary", "transparent"), VitrailTokens.clock.ringOpacity * 1.6 * strokeScale)
                          : Qt.alpha(VitrailTokens.color("primary", "transparent"), VitrailTokens.clock.ringOpacity * 1.5 * strokeScale)))
            strokeWidth: root.resolvedBackground === "filled" || root.resolvedBackground === "none"
                         ? 0
                         : VitrailTokens.clock.ringWidth
        }

        Repeater {
            model: root.tickEntries

            delegate: Rectangle {
                required property var modelData

                readonly property real deg: modelData.angle
                readonly property real rad: deg * Math.PI / 180
                readonly property bool cardinal: modelData.cardinal === true
                readonly property bool isModernDot: root.look.face === "modern" && !cardinal
                readonly property real tickLength: isModernDot
                                                   ? root.dialSize * VitrailTokens.clock.modernDot
                                                   : root.dialRadius * (cardinal
                                                                        ? VitrailTokens.clock.tickMajor.length
                                                                        : VitrailTokens.clock.tickMinor.length)
                readonly property real tickWidth: isModernDot
                                                  ? tickLength
                                                  : (cardinal
                                                     ? VitrailTokens.clock.tickMajor.width
                                                     : VitrailTokens.clock.tickMinor.width)
                readonly property real inset: root.dialRadius * root.resolvedTickInset
                readonly property real centerRadius: root.dialRadius - inset - tickLength / 2

                x: root.dialRadius + centerRadius * Math.sin(rad) - width / 2
                y: root.dialRadius - centerRadius * Math.cos(rad) - height / 2
                width: tickWidth
                height: tickLength
                radius: width / 2
                rotation: isModernDot ? 0 : deg
                color: root.look.face === "modern"
                       ? (cardinal
                          ? VitrailTokens.color("primary", "transparent")
                          : VitrailTokens.color("muted", "transparent"))
                       : VitrailTokens.color("foreground", "transparent")
                opacity: cardinal
                         ? VitrailTokens.clock.tickMajor.opacity
                         : VitrailTokens.clock.tickMinor.opacity
            }
        }

        Repeater {
            model: root.numeralValues

            delegate: VitrailText {
                required property var modelData

                readonly property bool twelveNumerals: root.numeralValues.length === 12
                readonly property real rad: modelData.angle * Math.PI / 180
                readonly property real numeralRadius: root.dialRadius * (1 - (twelveNumerals
                                                                              ? root.resolvedNumeralInsetAll
                                                                              : root.resolvedNumeralInsetCardinal))

                variant: "label"
                family: root.fontFamily
                fontWeight: root.fontWeight
                italic: root.italic
                color: VitrailTokens.color("foreground", "transparent")
                font.pixelSize: Math.max(VitrailTokens.clock.numeralMinSize,
                                         Math.round(root.dialSize * (twelveNumerals
                                                                     ? VitrailTokens.clock.numeralScaleAll
                                                                     : VitrailTokens.clock.numeralScaleCardinal)))
                text: modelData.text
                x: root.dialRadius + numeralRadius * Math.sin(rad) - width / 2
                y: root.dialRadius - numeralRadius * Math.cos(rad) - height / 2
            }
        }

        VitrailText {
            visible: root.period !== ""
            variant: "label"
            family: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            color: VitrailTokens.color("muted", "transparent")
            text: root.period
            x: root.dialRadius - width / 2
            y: root.dialRadius + root.dialRadius * VitrailTokens.clock.periodOffset - height / 2
        }

        // Material hands + orbiting second dot
        Repeater {
            model: [
                {
                    lengthRatio: VitrailTokens.clock.materialHand.hourLength,
                    widthRatio: VitrailTokens.clock.materialHand.hourWidth,
                    angle: root.angles.hour,
                    color: VitrailTokens.color("foreground", "transparent")
                },
                {
                    lengthRatio: VitrailTokens.clock.materialHand.minuteLength,
                    widthRatio: VitrailTokens.clock.materialHand.minuteWidth,
                    angle: root.angles.minute,
                    color: VitrailTokens.color("primary", "transparent")
                }
            ]

            delegate: Rectangle {
                id: matHand

                required property var modelData

                readonly property real tipLength: root.dialRadius * modelData.lengthRatio

                visible: root.resolvedHands === "material"
                width: Math.max(VitrailTokens.clock.pivot, root.dialSize * modelData.widthRatio)
                height: tipLength + width / 2
                radius: width / 2
                x: root.dialRadius - width / 2
                y: root.dialRadius - tipLength
                color: modelData.color

                transform: Rotation {
                    origin.x: matHand.width / 2
                    origin.y: matHand.tipLength
                    angle: matHand.modelData.angle
                }
            }
        }

        Rectangle {
            objectName: "analogMaterialSecondDot"
            visible: root.resolvedHands === "material" && root.hasSeconds

            readonly property real rad: root.angles.second * Math.PI / 180
            readonly property real orbit: root.dialRadius * VitrailTokens.clock.materialHand.dotRadius

            width: Math.max(VitrailTokens.clock.pivotInner, root.dialSize * VitrailTokens.clock.materialHand.dotSize)
            height: width
            radius: width / 2
            x: root.dialRadius + orbit * Math.sin(rad) - width / 2
            y: root.dialRadius - orbit * Math.cos(rad) - height / 2
            color: VitrailTokens.color("info", VitrailTokens.color("primary", "transparent"))
        }

        // Needle (tapered lance/diamond) hands
        Repeater {
            model: [
                {
                    lengthRatio: VitrailTokens.clock.needleHand.hourLength,
                    widthRatio: VitrailTokens.clock.needleHand.hourWidth,
                    angle: root.angles.hour
                },
                {
                    lengthRatio: VitrailTokens.clock.needleHand.minuteLength,
                    widthRatio: VitrailTokens.clock.needleHand.minuteWidth,
                    angle: root.angles.minute
                }
            ]

            delegate: Shape {
                id: needle

                required property var modelData

                readonly property real tipLength: root.dialRadius * modelData.lengthRatio
                readonly property real tailLength: root.dialRadius * VitrailTokens.clock.needleHand.tail
                readonly property real halfWidth: Math.max(VitrailTokens.clock.ringWidth, root.dialSize * modelData.widthRatio / 2)

                visible: root.resolvedHands === "needle"
                x: root.dialRadius - halfWidth
                y: root.dialRadius - tipLength
                width: halfWidth * 2
                height: tipLength + tailLength
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    fillColor: VitrailTokens.color("foreground", "transparent")
                    strokeColor: "transparent"
                    strokeWidth: 0

                    PathMove { x: needle.halfWidth; y: 0 }
                    PathLine { x: needle.halfWidth * 2; y: needle.tipLength }
                    PathLine { x: needle.halfWidth; y: needle.tipLength + needle.tailLength }
                    PathLine { x: 0; y: needle.tipLength }
                    PathLine { x: needle.halfWidth; y: 0 }
                }

                transform: Rotation {
                    origin.x: needle.halfWidth
                    origin.y: needle.tipLength
                    angle: needle.modelData.angle
                }
            }
        }

        // Lollipop (watchmaker luminous capsule) hands
        Repeater {
            model: [
                {
                    lengthRatio: VitrailTokens.clock.lollipopHand.hourLength,
                    angle: root.angles.hour
                },
                {
                    lengthRatio: VitrailTokens.clock.lollipopHand.minuteLength,
                    angle: root.angles.minute
                }
            ]

            delegate: Item {
                id: lolli

                required property var modelData

                readonly property real tipLength: root.dialRadius * modelData.lengthRatio
                readonly property real stemWidth: VitrailTokens.clock.lollipopHand.stemWidth
                readonly property real capsuleWidth: VitrailTokens.clock.lollipopHand.capsuleWidth
                readonly property real innerWidth: VitrailTokens.clock.lollipopHand.innerWidth
                readonly property real capsuleHeight: Math.max(capsuleWidth, tipLength * (1 - VitrailTokens.clock.lollipopHand.capsuleStart))

                visible: root.resolvedHands === "lollipop"
                x: root.dialRadius - capsuleWidth / 2
                y: root.dialRadius - tipLength
                width: capsuleWidth
                height: tipLength

                Rectangle {
                    x: (lolli.width - width) / 2
                    y: lolli.capsuleWidth / 2
                    width: lolli.stemWidth
                    height: Math.max(0, lolli.tipLength - y)
                    radius: width / 2
                    color: VitrailTokens.color("foreground", "transparent")
                }

                Rectangle {
                    id: capsule

                    x: 0
                    y: 0
                    width: lolli.capsuleWidth
                    height: lolli.capsuleHeight
                    radius: width / 2
                    color: VitrailTokens.color("foreground", "transparent")

                    Rectangle {
                        readonly property real inset: (capsule.width - lolli.innerWidth) / 2

                        x: inset
                        y: inset
                        width: lolli.innerWidth
                        height: Math.max(0, capsule.height - inset * 2)
                        radius: width / 2
                        color: VitrailTokens.color("surface", "transparent")
                    }
                }

                transform: Rotation {
                    origin.x: lolli.width / 2
                    origin.y: lolli.tipLength
                    angle: lolli.modelData.angle
                }
            }
        }

        // Classic, minimal, and shared stick second hands
        Repeater {
            model: root.simpleHands

            delegate: Rectangle {
                id: hand

                required property var modelData

                readonly property real tipLength: root.dialRadius * modelData.lengthRatio
                readonly property real tailLength: root.dialRadius * modelData.tailRatio

                visible: modelData.visible
                x: root.dialRadius - width / 2
                y: root.dialRadius - tipLength
                width: modelData.strokeWidth
                height: tipLength + tailLength
                radius: width / 2
                color: modelData.color

                transform: Rotation {
                    origin.x: hand.width / 2
                    origin.y: hand.tipLength
                    angle: hand.modelData.angle
                }
            }
        }

        // Center pivot
        Rectangle {
            visible: root.resolvedHands !== "material"
            x: root.dialRadius - width / 2
            y: root.dialRadius - height / 2
            width: root.resolvedHands === "minimal" ? VitrailTokens.clock.pivotInner : VitrailTokens.clock.pivot
            height: width
            radius: width / 2
            color: root.resolvedHands !== "minimal" && root.hasSeconds
                   ? VitrailTokens.color("primary", "transparent")
                   : VitrailTokens.color("foreground", "transparent")

            Rectangle {
                visible: root.resolvedHands === "lollipop" || (root.resolvedHands !== "minimal" && root.look.face === "modern")
                anchors.centerIn: parent
                width: VitrailTokens.clock.pivotInner
                height: VitrailTokens.clock.pivotInner
                radius: width / 2
                color: VitrailTokens.color("surface", "transparent")
            }
        }
    }
}
