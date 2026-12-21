import QtQuick

// The panel's widgets placed on the desktop (the player, the quick toggles and
// the notes). They are the panel's own components, so they pull in the shell's
// services (Quickshell); the desktop host loads this file only for those ids,
// which keeps the rest of the desktop free of that dependency.
Item {
    id: root

    // The DesktopWidget that placed this one: its live state and signals.
    property var host: null

    implicitWidth: panel.implicitWidth
    implicitHeight: panel.implicitHeight

    PanelWidget {
        id: panel

        anchors.fill: parent
        widgetId: root.host ? root.host.widgetId : ""
        size: root.host ? root.host.size : "md"
        // The player falls back to mediaOptions / the bar's mediaStyle, as the panel does.
        style: root.host && root.host.widgetId === "media" && root.host.style === ""
               ? (root.host.mediaOptions && root.host.mediaOptions.style
                  ? String(root.host.mediaOptions.style) : root.host.mediaStyle)
               : (root.host ? root.host.style : "")
        fontFamily: root.host ? root.host.fontFamily : ""
        fontWeight: root.host ? root.host.fontWeight : ""
        italic: root.host ? root.host.italic : false
        strings: root.host ? root.host.strings : ({})
        mediaPlayer: root.host ? root.host.mediaPlayer : null
        mediaPlayers: root.host ? root.host.mediaPlayers : []
        mediaIndex: root.host ? root.host.mediaIndex : 0
        mediaOptions: root.host ? root.host.mediaOptions : ({})
        mediaFramed: root.host ? root.host.mediaFramed : false
        mediaAllowIdleHide: root.host ? root.host.mediaAllowIdleHide : false
        mediaSliderStyle: root.host ? root.host.mediaSliderStyle : ""
        mediaAdaptiveColors: root.host ? root.host.mediaAdaptiveColors : null
        mediaIdleMode: root.host ? root.host.mediaIdleMode : ""
        mediaShowShuffleLoop: root.host ? root.host.mediaShowShuffleLoop : null
        mediaShowTime: root.host ? root.host.mediaShowTime : null
        mediaShowAppChip: root.host ? root.host.mediaShowAppChip : null
        mediaShowArtist: root.host ? root.host.mediaShowArtist : null
        mediaAnimateArt: root.host ? root.host.mediaAnimateArt : null
        mediaMarquee: root.host ? root.host.mediaMarquee : null
        mediaBgOpacity: root.host ? root.host.bgOpacity : -1
        wifiOn: root.host ? root.host.wifiOn : false
        bluetoothOn: root.host ? root.host.bluetoothOn : false
        bluetoothPresent: root.host ? root.host.bluetoothPresent : false
        micMuted: root.host ? root.host.micMuted : false
        airplaneOn: root.host ? root.host.airplaneOn : false
        dnd: root.host ? root.host.dnd : false
        caffeineOn: root.host ? root.host.caffeineOn : false
        darkOn: root.host ? root.host.darkOn : false
        vpnOn: root.host ? root.host.vpnOn : false
        modeActive: root.host ? root.host.modeActive : false
        activeModeName: root.host ? root.host.activeModeName : ""
        togglesFramed: true
        togglesBgOpacity: root.host && root.host.bgOpacity >= 0 ? root.host.bgOpacity : 1.0
        toggleItems: root.host ? root.host.toggleItems : null
        togglesColumns: root.host && root.host.togglesColumns >= 2 ? root.host.togglesColumns : -1
        togglesShowLabels: root.host ? root.host.togglesShowLabels !== false : true
        notes: root.host ? root.host.notes : ""
        notesFramed: true
        notesBgOpacity: root.host && root.host.bgOpacity >= 0 ? root.host.bgOpacity : 1.0
        notesVisibleCount: root.host && root.host.notesVisibleCount > 0 ? root.host.notesVisibleCount : 4
        notesShowInput: root.host ? root.host.notesShowInput !== false : true
        notesShowCounter: root.host ? root.host.notesShowCounter !== false : true
        notesStickyTone: root.host && root.host.notesStickyTone !== "" ? root.host.notesStickyTone : "warning"
        onPlayerChosen: function (index) { if (root.host) root.host.playerChosen(index) }
        onFocusPlayerRequested: function (desktopEntry, identity) {
            if (root.host) root.host.focusPlayerRequested(desktopEntry, identity)
        }
        onQuickToggled: function (key) { if (root.host) root.host.quickToggled(key) }
        onNoteAdded: function (note) { if (root.host) root.host.noteAdded(note) }
        onNoteRemoved: function (index) { if (root.host) root.host.noteRemoved(index) }
        onNoteToggled: function (index) { if (root.host) root.host.noteToggled(index) }
        onCompletedCleared: { if (root.host) root.host.completedCleared() }
    }
}
