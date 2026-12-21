import QtQuick
import "../capture"
import "../media"
import "../notes"
import "../session"
import "../toggles"

// One widget of the notification panel, chosen by id from the shared registry
// (bar/widgets.js). The panel document says which ids to draw, in which order,
// with which size and style (bar/layouts.js); this host resolves those to the
// real widget and hands it its live state. No widget is duplicated here.
Item {
    id: root

    property string widgetId: ""
    // sm / md / lg, as the registry lists for the widget; "md" is today's look.
    property string size: "md"
    // The widget's look; empty means the widget's own default (the player uses
    // the bar's mediaStyle preference).
    property string style: ""
    // The widget's own typography (bar/layouts.js); empty values inherit.
    property string fontFamily: ""
    property string fontWeight: ""
    property bool italic: false
    property var strings: ({})

    // The player.
    property var mediaPlayer: null
    property var mediaPlayers: []
    property int mediaIndex: 0
    property var mediaOptions: ({})
    property bool mediaFramed: false
    property bool mediaAllowIdleHide: false
    property string mediaSliderStyle: ""
    property var mediaAdaptiveColors: null
    property string mediaIdleMode: ""
    property var mediaShowShuffleLoop: null
    property var mediaShowTime: null
    property var mediaShowAppChip: null
    property var mediaShowArtist: null
    property var mediaAnimateArt: null
    property var mediaMarquee: null
    property real mediaBgOpacity: -1

    // The quick toggles' state.
    property bool wifiOn: false
    property bool bluetoothOn: false
    property bool bluetoothPresent: false
    property bool micMuted: false
    property bool airplaneOn: false
    property bool dnd: false
    property bool caffeineOn: false
    property bool darkOn: false
    property bool vpnOn: false
    property bool modeActive: false
    property string activeModeName: ""
    property bool togglesFramed: false
    property real togglesBgOpacity: 1.0
    property var toggleItems: null
    property int togglesColumns: -1
    property bool togglesShowLabels: true

    // The notes and the capture row.
    property string notes: ""
    property bool notesFramed: false
    property real notesBgOpacity: 1.0
    property int notesVisibleCount: 3
    property bool notesShowInput: true
    property bool notesShowCounter: true
    property string notesStickyTone: "warning"
    property bool recording: false

    signal playerChosen(int index)
    signal focusPlayerRequested(string desktopEntry, string identity)
    signal quickToggled(string key)
    signal shotRequested(string mode)
    signal recordRequested()
    signal noteAdded(string note)
    signal noteRemoved(int index)
    signal noteToggled(int index)
    signal completedCleared()
    signal sessionRequested(string key)

    function mediaOptBool(overrideVal, key, fallback) {
        if (overrideVal === true || overrideVal === false)
            return overrideVal
        if (root.mediaOptions && (root.mediaOptions[key] === true || root.mediaOptions[key] === false))
            return root.mediaOptions[key]
        return fallback
    }

    readonly property string effectiveMediaStyle: root.style !== ""
                                                  ? root.style
                                                  : (root.mediaOptions && root.mediaOptions.style
                                                     ? String(root.mediaOptions.style) : "disc")
    readonly property string effectiveMediaSliderStyle: root.mediaSliderStyle !== ""
                                                        ? root.mediaSliderStyle
                                                        : (root.mediaOptions && root.mediaOptions.sliderStyle
                                                           ? String(root.mediaOptions.sliderStyle) : "wave")
    readonly property bool effectiveMediaAdaptiveColors: root.mediaOptBool(root.mediaAdaptiveColors, "adaptiveColors", false)
    readonly property string effectiveMediaIdleMode: root.mediaIdleMode !== ""
                                                     ? root.mediaIdleMode
                                                     : (root.mediaOptions && root.mediaOptions.idleMode
                                                        ? String(root.mediaOptions.idleMode) : "show")
    readonly property bool effectiveMediaShowShuffleLoop: root.mediaOptBool(root.mediaShowShuffleLoop, "showShuffleLoop", true)
    readonly property bool effectiveMediaShowTime: root.mediaOptBool(root.mediaShowTime, "showTime", true)
    readonly property bool effectiveMediaShowAppChip: root.mediaOptBool(root.mediaShowAppChip, "showAppChip", true)
    readonly property bool effectiveMediaShowArtist: root.mediaOptBool(root.mediaShowArtist, "showArtist", true)
    readonly property bool effectiveMediaAnimateArt: root.mediaOptBool(root.mediaAnimateArt, "animateArt", true)
    readonly property bool effectiveMediaMarquee: root.mediaOptBool(root.mediaMarquee, "marquee", true)
    readonly property real effectiveMediaBgOpacity: root.mediaBgOpacity >= 0
                                                   ? root.mediaBgOpacity
                                                   : (root.mediaOptions && root.mediaOptions.bgOpacity !== undefined
                                                      && Number(root.mediaOptions.bgOpacity) >= 0
                                                      ? Number(root.mediaOptions.bgOpacity) : 1.0)

    // The player has nothing to say when nothing is playing unless framed
    // with an idle mode other than hide (or idle hide is suppressed).
    visible: root.widgetId !== "media"
             || root.mediaPlayer !== null
             || (root.mediaFramed && (!root.mediaAllowIdleHide || root.effectiveMediaIdleMode !== "hide"))

    implicitWidth: loader.implicitWidth
    implicitHeight: loader.implicitHeight

    Loader {
        id: loader

        width: root.width
        height: root.height
        sourceComponent: root.widgetId === "media" ? mediaWidget
                       : root.widgetId === "toggles" ? togglesWidget
                       : root.widgetId === "capture" ? captureWidget
                       : root.widgetId === "notes" ? notesWidget
                       : root.widgetId === "session" ? sessionWidget
                       : null
    }

    Component {
        id: mediaWidget

        MediaPanel {
            width: loader.width
            height: loader.height
            size: root.size
            fontFamily: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            style: root.effectiveMediaStyle
            sliderStyle: root.effectiveMediaSliderStyle
            adaptiveColors: root.effectiveMediaAdaptiveColors
            idleMode: root.effectiveMediaIdleMode
            showShuffleLoop: root.effectiveMediaShowShuffleLoop
            showTime: root.effectiveMediaShowTime
            showAppChip: root.effectiveMediaShowAppChip
            showArtist: root.effectiveMediaShowArtist
            animateArt: root.effectiveMediaAnimateArt
            marquee: root.effectiveMediaMarquee
            bgOpacity: root.effectiveMediaBgOpacity
            framed: root.mediaFramed
            allowIdleHide: root.mediaAllowIdleHide
            player: root.mediaPlayer
            players: root.mediaPlayers
            index: root.mediaIndex
            strings: root.strings
            onPlayerChosen: function (index) { root.playerChosen(index) }
            onFocusPlayerRequested: function (desktopEntry, identity) {
                root.focusPlayerRequested(desktopEntry, identity)
            }
        }
    }

    Component {
        id: togglesWidget

        QuickToggles {
            width: loader.width
            height: loader.height
            size: root.size
            style: root.style
            fontFamily: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            strings: root.strings
            wifiOn: root.wifiOn
            bluetoothOn: root.bluetoothOn
            bluetoothPresent: root.bluetoothPresent
            micMuted: root.micMuted
            airplaneOn: root.airplaneOn
            dnd: root.dnd
            caffeineOn: root.caffeineOn
            darkOn: root.darkOn
            vpnOn: root.vpnOn
            modeActive: root.modeActive
            activeModeName: root.activeModeName
            framed: root.togglesFramed
            bgOpacity: root.togglesBgOpacity
            items: root.toggleItems
            columns: root.togglesColumns
            showLabels: root.togglesShowLabels
            onToggled: function (key) { root.quickToggled(key) }
        }
    }

    Component {
        id: captureWidget

        CaptureRow {
            width: loader.width
            height: loader.height
            size: root.size
            recording: root.recording
            onShotRequested: function (mode) { root.shotRequested(mode) }
            onRecordRequested: root.recordRequested()
        }
    }

    Component {
        id: notesWidget

        QuickNotes {
            width: loader.width
            height: loader.height
            size: root.size
            style: root.style
            fontFamily: root.fontFamily
            fontWeight: root.fontWeight
            italic: root.italic
            strings: root.strings
            text: root.notes
            framed: root.notesFramed
            bgOpacity: root.notesBgOpacity
            visibleCount: root.notesVisibleCount
            showInput: root.notesShowInput
            showCounter: root.notesShowCounter
            stickyTone: root.notesStickyTone
            onNoteAdded: function (note) { root.noteAdded(note) }
            onNoteRemoved: function (index) { root.noteRemoved(index) }
            onNoteToggled: function (index) { root.noteToggled(index) }
            onCompletedCleared: root.completedCleared()
        }
    }

    Component {
        id: sessionWidget

        SessionRow {
            width: loader.width
            height: loader.height
            size: root.size
            onChosen: function (key) { root.sessionRequested(key) }
        }
    }
}
