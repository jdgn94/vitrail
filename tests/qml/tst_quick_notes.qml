import QtQuick
import QtTest
import "../../bar/notes/notes.js" as Notes

// How the quick-notes widget keeps its lines. The value is one JSON array on
// a single line, because the bar's preference reader is line based.
TestCase {
    name: "QuickNotes"

    function test_parse_reads_the_json_array() {
        compare(Notes.parse('["uno","dos"]'), ["uno", "dos"])
        compare(Notes.parse(""), [])
        compare(Notes.parse(undefined), [])
    }

    function test_parse_tolerates_a_broken_value() {
        compare(Notes.parse("garbage"), [])
        compare(Notes.parse('["uno", 3]'), ["uno"])
    }

    function test_a_new_note_goes_to_the_top() {
        compare(Notes.add("", "only"), '["only"]')
        compare(Notes.add('["one"]', "two"), '["two","one"]')
    }

    function test_a_note_is_trimmed_and_blank_is_ignored() {
        compare(Notes.add('["one"]', "  two  "), '["two","one"]')
        compare(Notes.add('["one"]', "   "), '["one"]')
    }

    function test_the_same_note_moves_up_instead_of_repeating() {
        compare(Notes.add('["two","one"]', "one"), '["one","two"]')
    }

    function test_the_list_is_capped() {
        var text = ""
        for (var i = 0; i < Notes.LIMIT + 5; i++)
            text = Notes.add(text, "note " + i)
        compare(Notes.parse(text).length, Notes.LIMIT)
        compare(Notes.parse(text)[0], "note " + (Notes.LIMIT + 4))
    }

    function test_remove_drops_one_line() {
        compare(Notes.remove('["one","two","three"]', 1), '["one","three"]')
        compare(Notes.remove('["one"]', 5), '["one"]')
        compare(Notes.remove('["one"]', -1), '["one"]')
    }

    function test_shown_limits_what_the_widget_lists() {
        compare(Notes.shown('["a","b","c","d"]', 2), ["a", "b"])
        compare(Notes.shown("", 3), [])
    }

    function test_done_toggle_clear_stats_and_sample() {
        // Backward compatibility: plain strings and {text, at} default to done: false
        var legacy = '["plain",{"text":"timed","at":12345}]'
        var list = Notes.entries(legacy)
        compare(list.length, 2)
        compare(list[0].done, false)
        compare(list[1].done, false)

        // New notes start with done: false and preserve plain-string / {text, at} storage
        var stored = Notes.add("", "first")
        compare(stored, '["first"]')
        stored = Notes.add(stored, "second", 5000)
        compare(stored, '[{"text":"second","at":5000},"first"]')

        // toggleDone flips done and preserves at when present, omits done when false
        stored = Notes.toggleDone(stored, 0)
        compare(Notes.entries(stored)[0].done, true)
        compare(Notes.entries(stored)[0].at, 5000)
        stored = Notes.toggleDone(stored, 1)
        compare(Notes.entries(stored)[1].done, true)
        compare(Notes.entries(stored)[1].at, 0)

        // stats reflects total, done, pending
        compare(Notes.stats(stored), { total: 2, done: 2, pending: 0 })

        // Toggle back to false drops done flag cleanly
        stored = Notes.toggleDone(stored, 1)
        compare(Notes.stats(stored), { total: 2, done: 1, pending: 1 })
        compare(JSON.parse(stored)[1], "first")

        // Out-of-range toggleDone leaves input unchanged
        compare(Notes.toggleDone(stored, -1), stored)
        compare(Notes.toggleDone(stored, 99), stored)

        // shownEntries returns { text, at, done } slices
        compare(Notes.shownEntries(stored, 1).length, 1)
        compare(Notes.shownEntries(stored, 1)[0].text, "second")
        compare(Notes.shownEntries(stored, 1)[0].done, true)

        // clearCompleted removes only done === true entries
        var cleared = Notes.clearCompleted(stored)
        compare(Notes.parse(cleared), ["first"])
        compare(Notes.stats(cleared), { total: 1, done: 0, pending: 1 })

        // sampleNotes is valid JSON with 3 entries (1 done, 2 pending)
        var sampleStats = Notes.stats(Notes.sampleNotes())
        compare(sampleStats.total, 3)
        compare(sampleStats.done, 1)
        compare(sampleStats.pending, 2)
    }
}
