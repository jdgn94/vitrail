import QtQuick
import QtQuick.Layouts
import "../../../kit"
import "../../../kit/base"
import "../../../bar/market/market.js" as Market

// market element: its own settings, opened on the page in the bar
// editor's Bar tab (bar/desktop/BarEditTab.qml).
BarElementSection {
    id: marketSection

    elementId: "market"

    Layout.fillWidth: true

    VitrailSelect {
        objectName: "marketCurrency"

        Layout.fillWidth: true
        label: marketSection.t("bar.market.currency")
        options: Market.currencyOptions()
        current: Market.currencyOf(prefs.marketCurrency)
        foreground: palette.foreground
        accent: palette.primary
        panel: palette.surfaceHigh
        onSelected: function (key) { prefs.marketCurrency = key }
    }

    VitrailSelect {
        objectName: "marketInterval"

        Layout.fillWidth: true
        label: marketSection.t("bar.market.interval")
        options: {
            var minutes = Market.INTERVALS.slice()
            var now = Market.intervalMinutes(prefs.marketInterval)
            if (minutes.indexOf(now) < 0)
                minutes.push(now)
            minutes.sort(function (a, b) { return a - b })
            return minutes.map(function (value) {
                return { key: String(value),
                         label: marketSection.t("bar.market.intervalOption").replace("%1", value) }
            })
        }
        current: String(Market.intervalMinutes(prefs.marketInterval))
        foreground: palette.foreground
        accent: palette.primary
        panel: palette.surfaceHigh
        onSelected: function (key) { prefs.marketInterval = Number(key) }
    }

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        text: marketSection.t("bar.market.symbols")
    }

    VitrailText {
        Layout.fillWidth: true
        variant: "label"
        opacity: 0.7
        wrapMode: Text.WordWrap
        text: marketSection.t("bar.market.symbols.help")
    }

    Repeater {
        model: Market.symbolsOf(prefs.marketSymbols)

        delegate: VitrailSettingRow {
            id: symbolRow

            required property string modelData

            objectName: "marketSymbolEntry"

            Layout.fillWidth: true
            icon: "monitoring"
            label: symbolRow.modelData
            foreground: palette.foreground
            muted: palette.muted

            VitrailButton {
                objectName: "marketSymbolRemove"

                variant: "text"
                tone: "error"
                icon: "delete"
                onClicked: prefs.marketSymbols =
                    Market.withSymbol(prefs.marketSymbols, symbolRow.modelData, false)
            }
        }
    }

    VitrailText {
        Layout.fillWidth: true
        visible: Market.symbolsOf(prefs.marketSymbols).length === 0
        variant: "label"
        text: marketSection.t("bar.market.symbols.empty")
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: VitrailTokens.gap("sm")

        VitrailField {
            id: symbolField

            Layout.fillWidth: true
            label: marketSection.t("bar.market.symbols.add")
        }

        VitrailButton {
            objectName: "marketSymbolAdd"

            Layout.alignment: Qt.AlignBottom
            variant: "tonal"
            icon: "add"
            text: marketSection.t("action.add")
            enabled: Market.normalizeSymbol(symbolField.text) !== ""
            onClicked: {
                prefs.marketSymbols =
                    Market.withSymbol(prefs.marketSymbols, symbolField.text, true)
                symbolField.text = ""
            }
        }
    }
}
