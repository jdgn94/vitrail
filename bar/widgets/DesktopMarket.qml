pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../kit"
import "../kit/base"
import "../market"
import "../market/market.js" as Market

// Desktop Market widget: renders live or sample crypto prices across three
// M3E styles (list, cards, ticker) with sparklines, currency cycling,
// refresh button, customizable background opacity, and section toggles.
Item {
    id: root

    property var snapshot: ({})
    property string symbols: ""
    property string currency: "eur"
    property var strings: ({})
    property string size: "md"
    property string variant: ""
    property real bgOpacity: 1.0
    property bool showSparkline: true
    property bool showChange: true
    property bool interactive: true
    property bool previewSample: false
    property string fontFamily: ""
    property string fontWeight: ""
    property bool italic: false

    signal refreshRequested()
    signal currencyRequested(string code)

    readonly property bool hasLivePrices: Market.priceList(root.snapshot).length > 0
    readonly property bool usingSample: root.previewSample && !root.hasLivePrices
    readonly property var effSnapshot: root.usingSample ? Market.sampleSnapshot(root.currency) : root.snapshot
    readonly property string effSymbols: root.usingSample ? Market.sampleSymbols() : root.symbols
    readonly property string effCurrency: Market.currencyOf(
        (root.effSnapshot && root.effSnapshot.currency) || root.currency)
    readonly property var entries: Market.rows(root.effSnapshot, root.effSymbols)
    readonly property string failure: root.usingSample ? "" : Market.errorOf(root.snapshot)
    readonly property string effectiveStyle: (root.variant === "cards" || root.variant === "ticker")
                                           ? root.variant : "list"
    readonly property real clampedBgOpacity: Math.max(0, Math.min(1, root.bgOpacity))
    readonly property real pad: root.size === "sm" ? VitrailTokens.gap("sm")
                              : (root.size === "lg" ? VitrailTokens.gap("lg") : VitrailTokens.gap("md"))
    readonly property color primaryColor: VitrailTokens.color("primary", "#a8c7fa")

    implicitWidth: root.effectiveStyle === "ticker" ? 360 : 340
    implicitHeight: bodyCol.implicitHeight + 2 * root.pad

    function t(key) {
        var value = root.strings[key]
        return value === undefined ? key : value
    }

    function nextCurrency() {
        var list = Market.CURRENCIES
        var idx = list.indexOf(root.effCurrency)
        return list[(idx + 1) % list.length]
    }

    Rectangle {
        id: cardBg

        anchors.fill: parent
        radius: VitrailTokens.radius
        opacity: root.clampedBgOpacity
        visible: opacity > 0.01
        color: VitrailTokens.color("surface", "#1d2024")
        border.width: opacity > 0.05 ? 1 : 0
        border.color: VitrailTokens.solid("foreground", 0.14)

        Behavior on opacity {
            NumberAnimation { duration: VitrailTokens.duration("base"); easing.type: Easing.OutCubic }
        }
    }

    ColumnLayout {
        id: bodyCol

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: root.pad
        spacing: VitrailTokens.gap("sm")

        // Empty state
        RowLayout {
            objectName: "desktopMarketEmpty"
            Layout.fillWidth: true
            visible: root.entries.length === 0
            spacing: VitrailTokens.gap("sm")

            VitrailIcon {
                pixelSize: 18
                container: false
                icon: "monitoring"
                color: VitrailTokens.color("muted", "#9aa0a6")
            }

            VitrailText {
                Layout.fillWidth: true
                variant: "label"
                family: root.fontFamily
                fontWeight: root.fontWeight
                italic: root.italic
                wrapMode: Text.WordWrap
                color: VitrailTokens.color("muted", "#9aa0a6")
                text: root.t("market.widget.empty")
            }
        }

        // Shared header for list & cards styles
        RowLayout {
            Layout.fillWidth: true
            visible: root.entries.length > 0 && (root.effectiveStyle === "list" || root.effectiveStyle === "cards")
            spacing: VitrailTokens.gap("sm")

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 28
                implicitHeight: 28
                radius: 14
                color: Qt.alpha(root.primaryColor, 0.16)

                VitrailIcon {
                    anchors.centerIn: parent
                    pixelSize: 16
                    container: false
                    icon: "monitoring"
                    color: root.primaryColor
                }
            }

            VitrailText {
                Layout.fillWidth: true
                variant: "body"
                family: root.fontFamily
                fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                italic: root.italic
                elide: Text.ElideRight
                maximumLineCount: 1
                text: root.t("panel.widget.market")
            }

            Rectangle {
                objectName: "desktopMarketCurrency"
                Layout.alignment: Qt.AlignVCenter
                implicitHeight: Math.max(20, currencyLabel.implicitHeight + 6)
                implicitWidth: Math.max(36, currencyLabel.implicitWidth + 14)
                radius: height / 2
                color: VitrailTokens.solid("foreground", currencyMouse.containsMouse && root.interactive ? 0.16 : 0.10)
                border.width: 1
                border.color: VitrailTokens.solid("foreground", currencyMouse.containsMouse && root.interactive ? 0.28 : 0.14)

                Behavior on color {
                    ColorAnimation { duration: VitrailTokens.duration("fast") }
                }

                VitrailText {
                    id: currencyLabel

                    anchors.centerIn: parent
                    variant: "label"
                    family: root.fontFamily
                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                    italic: root.italic
                    text: root.effCurrency.toUpperCase()
                }

                MouseArea {
                    id: currencyMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: root.interactive
                    cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: root.currencyRequested(root.nextCurrency())
                }
            }

            VitrailButton {
                objectName: "desktopMarketRefresh"
                Layout.alignment: Qt.AlignVCenter
                visible: root.interactive
                variant: "plain"
                tone: "secondary"
                size: "sm"
                icon: "refresh"
                onClicked: root.refreshRequested()
            }
        }

        // 1. List style (max 6 rows)
        ColumnLayout {
            id: listCol

            objectName: "desktopMarketList"
            Layout.fillWidth: true
            visible: root.entries.length > 0 && root.effectiveStyle === "list"
            spacing: VitrailTokens.popup.cardGap

            Repeater {
                model: root.effectiveStyle === "list" ? root.entries.slice(0, 6) : []

                delegate: Rectangle {
                    id: rowItem

                    required property var modelData

                    readonly property var price: rowItem.modelData.price
                    readonly property var priceVal: rowItem.price ? rowItem.price.price : null
                    readonly property var changeVal: rowItem.price ? rowItem.price.change24hPercent : null
                    readonly property string changeRole: rowItem.price ? Market.colorToken(rowItem.changeVal) : "muted"
                    readonly property color changeColor: VitrailTokens.color(rowItem.changeRole, "#9aa0a6")
                    readonly property var spark: rowItem.price && rowItem.price.sparkline ? rowItem.price.sparkline : []
                    readonly property int sparkLen: rowItem.spark && typeof rowItem.spark.length === "number"
                                                    ? rowItem.spark.length : 0
                    readonly property string tickerCode: Market.symbolOf(rowItem.price) || rowItem.modelData.id.toUpperCase()

                    objectName: "desktopMarketRow-" + rowItem.modelData.id
                    Layout.fillWidth: true
                    implicitHeight: rowContent.implicitHeight + 2 * VitrailTokens.gap("sm")
                    radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                    color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
                    border.width: 1
                    border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                    RowLayout {
                        id: rowContent

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: VitrailTokens.gap("sm")
                        spacing: VitrailTokens.gap("sm")

                        Rectangle {
                            Layout.alignment: Qt.AlignVCenter
                            implicitHeight: Math.max(22, rowSymbolText.implicitHeight + 6)
                            implicitWidth: Math.max(38, rowSymbolText.implicitWidth + 12)
                            radius: Math.round(height / 2)
                            color: Qt.alpha(root.primaryColor, 0.14)

                            VitrailText {
                                id: rowSymbolText

                                anchors.centerIn: parent
                                variant: "label"
                                family: root.fontFamily
                                fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                italic: root.italic
                                color: root.primaryColor
                                text: rowItem.tickerCode
                            }
                        }

                        VitrailText {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            variant: root.size === "sm" ? "label" : "body"
                            family: root.fontFamily
                            fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                            italic: root.italic
                            elide: Text.ElideRight
                            maximumLineCount: 1
                            text: Market.rowTitle(rowItem.modelData)
                        }

                        MarketSparkline {
                            Layout.alignment: Qt.AlignVCenter
                            Layout.preferredWidth: 56
                            Layout.preferredHeight: 22
                            visible: root.showSparkline && rowItem.sparkLen >= 2
                            values: rowItem.spark
                            tone: rowItem.changeRole
                        }

                        ColumnLayout {
                            Layout.alignment: Qt.AlignVCenter
                            spacing: 0

                            VitrailText {
                                Layout.alignment: Qt.AlignRight
                                variant: root.size === "sm" ? "label" : "body"
                                family: root.fontFamily
                                fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                italic: root.italic
                                font.features: ({ "tnum": 1 })
                                text: Market.formatPrice(rowItem.priceVal, root.effCurrency)
                            }

                            RowLayout {
                                Layout.alignment: Qt.AlignRight
                                visible: root.showChange
                                spacing: 2

                                VitrailIcon {
                                    Layout.alignment: Qt.AlignVCenter
                                    icon: rowItem.price ? Market.arrow(rowItem.changeVal) : "remove"
                                    tone: rowItem.changeRole
                                    pixelSize: 13
                                    container: false
                                    color: rowItem.changeColor
                                }

                                VitrailText {
                                    Layout.alignment: Qt.AlignVCenter
                                    variant: "label"
                                    family: root.fontFamily
                                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                                    italic: root.italic
                                    font.features: ({ "tnum": 1 })
                                    color: rowItem.changeColor
                                    text: Market.changeText(rowItem.changeVal)
                                }
                            }
                        }
                    }
                }
            }
        }

        // 2. Cards style (max 4 tiles in 2-column grid)
        GridLayout {
            id: cardsGrid

            objectName: "desktopMarketCards"
            Layout.fillWidth: true
            visible: root.entries.length > 0 && root.effectiveStyle === "cards"
            columns: root.entries.length === 1 ? 1 : 2
            columnSpacing: VitrailTokens.popup.cardGap
            rowSpacing: VitrailTokens.popup.cardGap

            Repeater {
                model: root.effectiveStyle === "cards" ? root.entries.slice(0, 4) : []

                delegate: Rectangle {
                    id: cardTile

                    required property var modelData

                    readonly property var price: cardTile.modelData.price
                    readonly property var priceVal: cardTile.price ? cardTile.price.price : null
                    readonly property var changeVal: cardTile.price ? cardTile.price.change24hPercent : null
                    readonly property string changeRole: cardTile.price ? Market.colorToken(cardTile.changeVal) : "muted"
                    readonly property color changeColor: VitrailTokens.color(cardTile.changeRole, "#9aa0a6")
                    readonly property var spark: cardTile.price && cardTile.price.sparkline ? cardTile.price.sparkline : []
                    readonly property int sparkLen: cardTile.spark && typeof cardTile.spark.length === "number"
                                                    ? cardTile.spark.length : 0
                    readonly property string tickerCode: Market.symbolOf(cardTile.price) || cardTile.modelData.id.toUpperCase()

                    objectName: "desktopMarketCard-" + cardTile.modelData.id
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    implicitHeight: cardTileCol.implicitHeight + 2 * VitrailTokens.gap("sm")
                    radius: Math.round(VitrailTokens.radius * VitrailTokens.popup.cardRadiusFactor)
                    color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha)
                    border.width: 1
                    border.color: VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha)

                    ColumnLayout {
                        id: cardTileCol

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: VitrailTokens.gap("sm")
                        spacing: VitrailTokens.gap("xs")

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: VitrailTokens.gap("xs")

                            VitrailText {
                                Layout.fillWidth: true
                                variant: "label"
                                family: root.fontFamily
                                fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                italic: root.italic
                                elide: Text.ElideRight
                                maximumLineCount: 1
                                text: cardTile.tickerCode
                            }

                            Rectangle {
                                visible: root.showChange
                                implicitHeight: Math.max(18, cardChangeText.implicitHeight + 4)
                                implicitWidth: cardChangeText.implicitWidth + 10
                                radius: height / 2
                                color: Qt.alpha(cardTile.changeColor, 0.16)

                                VitrailText {
                                    id: cardChangeText

                                    anchors.centerIn: parent
                                    variant: "label"
                                    family: root.fontFamily
                                    fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                                    italic: root.italic
                                    font.features: ({ "tnum": 1 })
                                    color: cardTile.changeColor
                                    text: Market.changeText(cardTile.changeVal)
                                }
                            }
                        }

                        VitrailText {
                            Layout.fillWidth: true
                            variant: root.size === "sm" ? "body" : "subtitle"
                            family: root.fontFamily
                            fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                            italic: root.italic
                            font.features: ({ "tnum": 1 })
                            elide: Text.ElideRight
                            maximumLineCount: 1
                            text: Market.formatPrice(cardTile.priceVal, root.effCurrency)
                        }

                        MarketSparkline {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 26
                            visible: root.showSparkline && cardTile.sparkLen >= 2
                            values: cardTile.spark
                            tone: cardTile.changeRole
                        }
                    }
                }
            }
        }

        // 3. Ticker style
        Flow {
            id: tickerFlow

            objectName: "desktopMarketTicker"
            Layout.fillWidth: true
            visible: root.entries.length > 0 && root.effectiveStyle === "ticker"
            spacing: VitrailTokens.gap("xs")

            Repeater {
                model: root.effectiveStyle === "ticker" ? root.entries : []

                delegate: Rectangle {
                    id: tickerPill

                    required property var modelData

                    readonly property var price: tickerPill.modelData.price
                    readonly property var priceVal: tickerPill.price ? tickerPill.price.price : null
                    readonly property var changeVal: tickerPill.price ? tickerPill.price.change24hPercent : null
                    readonly property string changeRole: tickerPill.price ? Market.colorToken(tickerPill.changeVal) : "muted"
                    readonly property color changeColor: VitrailTokens.color(tickerPill.changeRole, "#9aa0a6")
                    readonly property string tickerCode: Market.symbolOf(tickerPill.price) || tickerPill.modelData.id.toUpperCase()

                    objectName: "desktopMarketTickerItem-" + tickerPill.modelData.id
                    implicitHeight: tickerRow.implicitHeight + 2 * VitrailTokens.gap("xs")
                    implicitWidth: tickerRow.implicitWidth + 2 * VitrailTokens.gap("sm")
                    radius: implicitHeight / 2
                    color: Qt.alpha(tickerPill.changeColor, 0.14)
                    border.width: 1
                    border.color: Qt.alpha(tickerPill.changeColor, 0.28)

                    RowLayout {
                        id: tickerRow

                        anchors.centerIn: parent
                        spacing: VitrailTokens.gap("xs")

                        VitrailText {
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                            italic: root.italic
                            text: tickerPill.tickerCode
                        }

                        VitrailText {
                            variant: "label"
                            family: root.fontFamily
                            fontWeight: root.fontWeight !== "" ? root.fontWeight : "bold"
                            italic: root.italic
                            font.features: ({ "tnum": 1 })
                            text: Market.formatPrice(tickerPill.priceVal, root.effCurrency)
                        }

                        RowLayout {
                            visible: root.showChange
                            spacing: 1

                            VitrailIcon {
                                icon: tickerPill.price ? Market.arrow(tickerPill.changeVal) : "remove"
                                tone: tickerPill.changeRole
                                pixelSize: 13
                                container: false
                                color: tickerPill.changeColor
                            }

                            VitrailText {
                                variant: "label"
                                family: root.fontFamily
                                fontWeight: root.fontWeight !== "" ? root.fontWeight : "medium"
                                italic: root.italic
                                font.features: ({ "tnum": 1 })
                                color: tickerPill.changeColor
                                text: Market.changeText(tickerPill.changeVal)
                            }
                        }
                    }
                }
            }
        }

        VitrailText {
            Layout.fillWidth: true
            visible: root.failure !== "" && root.entries.length > 0 && root.effectiveStyle !== "ticker"
            variant: "label"
            family: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            color: VitrailTokens.color("muted", "#9aa0a6")
            elide: Text.ElideRight
            maximumLineCount: 1
            text: root.failure
        }
    }
}
