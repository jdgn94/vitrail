import QtQuick
import QtTest
import "../../bar"
import "../../bar/kit"
import "../../bar/kit/base"
import "../../bar/keyboard"

// PopupCard: the one item card every bar popup list shares (the disks card's
// shell). The header shows what it is given, the glyph follows `active` unless
// a `tone` is set, the body takes the caller's rows, and a clickable card is
// picked by the pointer and the keyboard.
TestCase {
    id: testCase

    name: "PopupCard"
    when: windowShown
    visible: true
    width: 500
    height: 500

    VitrailPalette {
        id: palette
    }

    Component {
        id: plainCard

        PopupCard {
            width: 360
            icon: "deployed_code"
            title: "postgres"
            caption: "postgres:16 · Exited"

            VitrailText {
                objectName: "row"
                text: "0.0.0.0:5432->5432/tcp"
            }
        }
    }

    Component {
        id: choiceCard

        PopupCard {
            width: 360
            icon: "language"
            title: "English (US)"
            clickable: true
        }
    }

    Component {
        id: headerComponent

        PopupHeader {
            width: 360
            icon: "wifi"
            title: "Wi-Fi"
            subtitle: "Connected to home network"
            badge: "On"

            VitrailText {
                objectName: "headerTrailing"
                text: "Action"
            }
        }
    }

    Component {
        id: keyboardPanel

        KeyboardPanel {
            width: 340
        }
    }

    SignalSpy {
        id: chosen

        signalName: "chosen"
    }

    SignalSpy {
        id: layouts

        signalName: "layoutRequested"
    }

    function initTestCase() {
        VitrailTokens.configure(palette, true, "glass", ({}))
    }

    function find(item, name) {
        var out = []
        function walk(node) {
            if (node.objectName === name)
                out.push(node)
            var kids = node.children || []
            for (var i = 0; i < kids.length; i++)
                walk(kids[i])
        }
        walk(item)
        return out
    }

    function test_the_header_shows_the_icon_title_and_caption() {
        var card = createTemporaryObject(plainCard, testCase)
        compare(find(card, "cardIcon")[0].icon, "deployed_code")
        compare(find(card, "cardTitle")[0].text, "postgres")
        compare(find(card, "cardCaption")[0].text, "postgres:16 · Exited")
        verify(find(card, "cardCaption")[0].visible)
        card.caption = ""
        verify(!find(card, "cardCaption")[0].visible)
    }

    function test_the_glyph_follows_active_unless_a_tone_is_set() {
        var card = createTemporaryObject(plainCard, testCase)
        compare(find(card, "cardIcon")[0].tone, "muted")
        card.active = true
        compare(find(card, "cardIcon")[0].tone, "primary")
        card.tone = "error"
        compare(find(card, "cardIcon")[0].tone, "error")
    }

    function test_the_body_takes_the_rows_inside_the_padding() {
        var card = createTemporaryObject(plainCard, testCase)
        waitForRendering(card)
        var row = find(card, "row")[0]
        verify(row.visible)
        var at = row.mapToItem(card, 0, 0)
        verify(at.x >= VitrailTokens.gap("md"))
        verify(at.y > find(card, "cardTitle")[0].mapToItem(card, 0, 0).y)
        verify(card.implicitHeight > row.height + 2 * VitrailTokens.gap("md"))
    }

    function test_a_plain_card_is_not_a_choice() {
        var card = createTemporaryObject(plainCard, testCase)
        chosen.target = card
        chosen.clear()
        mouseClick(card, card.width / 2, card.height / 2)
        compare(chosen.count, 0)
        verify(!card.activeFocusOnTab)
    }

    function test_a_clickable_card_is_chosen_by_click_and_by_key() {
        var card = createTemporaryObject(choiceCard, testCase)
        waitForRendering(card)
        chosen.target = card
        chosen.clear()
        mouseClick(card, card.width / 2, card.height / 2)
        compare(chosen.count, 1)
        card.forceActiveFocus()
        keyClick(Qt.Key_Return)
        keyClick(Qt.Key_Space)
        compare(chosen.count, 3)
    }

    function test_a_keyboard_layout_card_asks_for_its_layout() {
        var panel = createTemporaryObject(keyboardPanel, testCase)
        panel.keyboards = [{ name: "kb", main: true, layout: "us,es", variant: ",",
                             active_keymap: "English (US)", active_layout_index: 0 }]
        layouts.target = panel
        layouts.clear()
        waitForRendering(panel)
        var cards = find(panel, "layoutCard")
        compare(cards.length, 2)
        mouseClick(cards[1], 20, 10)
        compare(layouts.count, 1)
        compare(layouts.signalArguments[0][0], "es")
    }

    function test_popup_card_badge_and_active_state() {
        var card = createTemporaryObject(plainCard, testCase)
        var badge = find(card, "cardBadge")[0]
        verify(!badge.visible)

        var inactiveColor = card.color
        var inactiveBorder = card.border.color
        compare(inactiveColor, VitrailTokens.solid("foreground", VitrailTokens.popup.cardFillAlpha))
        compare(inactiveBorder, VitrailTokens.solid("foreground", VitrailTokens.popup.cardBorderAlpha))

        card.badge = "Running"
        card.badgeTone = "warning"
        verify(badge.visible)
        compare(badge.color, VitrailTokens.solid("warning", VitrailTokens.popup.badgeAlpha))

        card.active = true
        tryCompare(card, "color", VitrailTokens.solid("primary", VitrailTokens.popup.cardActiveAlpha), 1000)
        tryCompare(card.border, "color", VitrailTokens.solid("primary", VitrailTokens.popup.cardActiveBorderAlpha), 1000)
    }

    function test_popup_header_shows_icon_title_subtitle_badge_divider_and_trailing() {
        var header = createTemporaryObject(headerComponent, testCase)
        waitForRendering(header)

        compare(find(header, "popupHeaderIcon")[0].icon, "wifi")
        compare(find(header, "popupHeaderTitle")[0].text, "Wi-Fi")
        var subtitle = find(header, "popupHeaderSubtitle")[0]
        compare(subtitle.text, "Connected to home network")
        verify(subtitle.visible)

        var badge = find(header, "popupHeaderBadge")[0]
        verify(badge.visible)
        compare(badge.color, VitrailTokens.solid("primary", VitrailTokens.popup.badgeAlpha))

        var divider = find(header, "popupHeaderDivider")[0]
        verify(divider.visible)

        var trailing = find(header, "headerTrailing")[0]
        verify(trailing.visible)

        header.subtitle = ""
        header.badge = ""
        header.divider = false
        verify(!subtitle.visible)
        verify(!badge.visible)
        verify(!divider.visible)
    }
}
