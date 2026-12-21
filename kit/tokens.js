// Design tokens: the only place with literal numbers.
//
// Every value the user can tune declares min / max / step so the settings
// panel can build a slider from it without hardcoding ranges in QML.
.pragma library

var ranges = {
    spacing: { min: 0, max: 32, step: 1, value: 12 },
    radius: { min: 0, max: 32, step: 1, value: 14 },
    blur: { min: 0, max: 12, step: 1, value: 6 },
    opacity: { min: 0.30, max: 1.00, step: 0.01, value: 0.90 },
    // Screen frame thickness, system bar thickness and notification panel depth.
    frame: { min: 0, max: 24, step: 1, value: 6 },
    bar: { min: 24, max: 64, step: 1, value: 36 },
    panel: { min: 240, max: 720, step: 8, value: 384 },
    // Notifications on screen at once; the rest wait their turn.
    notifications: { min: 1, max: 10, step: 1, value: 5 },
    // The workspace pills: the least numbers a block shows (a block never
    // exceeds ten) and the total navigable range, in steps of ten.
    workspacesMin: { min: 5, max: 10, step: 1, value: 5 },
    workspacesMax: { min: 10, max: 1000, step: 10, value: 50 },
    // The OSD: how long a media key keeps its slider up, how far past the
    // frame its hot zone reaches, and the percent a key or wheel notch moves.
    osdKey: { min: 500, max: 5000, step: 250, value: 2000 },
    osdHot: { min: 0, max: 24, step: 1, value: 5 },
    osdStep: { min: 1, max: 20, step: 1, value: 5 },
    osdBrightnessStep: { min: 1, max: 20, step: 1, value: 5 },
    // The volume bar element: the percent one wheel notch on its button moves.
    volumeStep: { min: 1, max: 25, step: 1, value: 5 },
    // The peripherals battery element: the level below which the icon warns.
    peripheralLow: { min: 5, max: 50, step: 5, value: 20 },
    // The brightness bar element: the percent one wheel notch moves a display.
    brightnessStep: { min: 1, max: 20, step: 1, value: 5 },
    healthDisk: { min: 1, max: 50, step: 1, value: 5 },
    // The market bar element: how often it polls CoinGecko (minutes), never
    // below the data module's 5-minute cache.
    marketInterval: { min: 5, max: 720, step: 5, value: 15 },
    // The resources bar element: seconds between two readings.
    resourcesInterval: { min: 1, max: 10, step: 1, value: 2 },
    // The downloads element: how many finished downloads its popup keeps.
    downloadsRecent: { min: 0, max: 20, step: 1, value: 5 },
    // The clipboard bar element: how many of the newest copies its popup lists.
    clipboardbarRecent: { min: 1, max: 10, step: 1, value: 5 },
    // The colour picker element: how many recent colours its popup lists.
    colorpickerRecent: { min: 4, max: 24, step: 1, value: 12 },
    // The dock's magnification: how many neighbouring icons the planet falloff
    // reaches, and the largest scale it gives the icon under the pointer.
    dockMagnifyRange: { min: 1, max: 5, step: 1, value: 2 },
    dockMagnifyScale: { min: 1.1, max: 2.0, step: 0.05, value: 1.32 },
    // The percent one wheel notch moves an app's own volume.
    soundStep: { min: 1, max: 20, step: 1, value: 5 },
    // How many colours the capture overlay's palette shows.
    capturePalette: { min: 3, max: 10, step: 1, value: 6 },
    // The dashboard's clock widgets: the pomodoro's work and break periods
    // (minutes), the rounds before it is over, and the timer's default length.
    pomodoroWork: { min: 1, max: 120, step: 1, value: 25 },
    pomodoroRest: { min: 1, max: 60, step: 1, value: 5 },
    pomodoroCycles: { min: 1, max: 12, step: 1, value: 4 },
    timerMinutes: { min: 1, max: 180, step: 1, value: 10 },
    // The notes bar element: how many notes its popup lists (the store keeps
    // up to 20).
    notesPopupMax: { min: 1, max: 20, step: 1, value: 5 },
    // The audio visualiser's strip: how tall it is in the background.
    visualiserHeight: { min: 48, max: 320, step: 8, value: 120 },
    // The wallpaper's change animation: its length, in milliseconds. The
    // slider snaps to the step, from a flick to a slow ten-second dissolve.
    transition: { min: 200, max: 10000, step: 100, value: 1600 },
    // The pointer's size in pixels.
    cursor: { min: 16, max: 64, step: 2, value: 24 },
    // The lock screen, Always-On Display (AOD), and display power-off sliders.
    lockscreenBlur: { min: 0, max: 12, step: 1, value: 6 },
    lockscreenDim: { min: 0, max: 0.85, step: 0.05, value: 0.30 },
    lockscreenTimeout: { min: 60, max: 3600, step: 60, value: 600 },
    aodBrightness: { min: 0.25, max: 1.0, step: 0.05, value: 0.70 },
    aodTimeout: { min: 5, max: 120, step: 5, value: 15 },
    displayOffTimeout: { min: 60, max: 3600, step: 60, value: 900 },
    // Per-monitor static-aware screensaver timeout (seconds) and animation speed.
    screensaverTimeout: { min: 30, max: 1800, step: 30, value: 300 },
    screensaverSpeed: { min: 0.5, max: 2.0, step: 0.25, value: 1.0 },
    // Maximum width of the bar's media element (px) when showing track text.
    mediaBarMaxWidth: { min: 120, max: 360, step: 10, value: 200 }
}

// Typography is a scale over the base size the user picks.
var font = {
    // Material: Roboto for text, Material Symbols for icons (by ligature
    // name, e.g. "wifi").
    family: "Roboto",
    icons: "Material Symbols Rounded",
    // The three families the shell may draw its ligatures from; any other
    // value falls back to `icons`.
    iconVariants: {
        rounded: "Material Symbols Rounded",
        sharp: "Material Symbols Sharp",
        outlined: "Material Symbols Outlined"
    },
    min: 10,
    max: 22,
    step: 1,
    base: 13,
    scale: {
        display: 2.40,
        title: 1.70,
        subtitle: 1.30,
        body: 1.00,
        content: 0.95,
        label: 0.85
    }
}

// The variant key a stored preference names; an unknown key keeps the default
// so a stale preference never asks for a family that would draw plain text.
// Own keys only: "constructor" and "__proto__" exist on every object and are
// not variants.
font.iconVariantOf = function (key) {
    if (Object.prototype.hasOwnProperty.call(font.iconVariants, key))
        return key
    return "rounded"
}

// The family for a stored variant key.
font.iconFamilyOf = function (key) {
    return font.iconVariants[font.iconVariantOf(key)]
}

// Meters and graphs (VitrailMeter, VitrailSparkline): the share of the tone a
// graph's area keeps under its line, the line's width and the track's share of
// the foreground. Their colours are palette roles, never literals.
var graph = {
    fill: 0.22,
    fillTop: 0.28,
    fillBottom: 0.0,
    line: 2.2,
    track: 0.18,
    // Gridlines of a graph's third marks and live endpoint dot.
    grid: 0.07,
    dotRadius: 3,
    dotHaloRadius: 6,
    dotHaloAlpha: 0.24,
    dashOn: 2,
    dashOff: 4,
    padY: 6
}

// The container icon style: the glyph sits inside a circular badge that keeps
// the icon's outlined footprint, so nothing reflows when the style changes.
// `scale` is the glyph's share of the full size, `badge` the circle's colour
// role and `ink` the glyph's (an explicit glyph colour is ignored there).
// The badge is a shape, not a Material Symbols fill: the FILL axis stays 0.
var icon = {
    scale: 0.6,
    badge: "primary",
    ink: "accentForeground"
}

// Corner badges on small bar icons: scaled down from the `label` size so a
// count pill hugs the corner instead of dwarfing the button.
var badge = {
    sm: { scale: 0.75, padY: 1, padX: "xs", minFont: 8 }
}

// Motion travels with the variant, not with the component.
var motion = {
    fast: 120,
    base: 180,
    slow: 260,
    // Caret blink, one turn of a busy indicator, and how long it keeps a shape.
    blink: 530,
    spin: 2400,
    cycle: 650,
    // Hover time before a tooltip appears.
    tooltip: 500,
    // How often the bell re-reads a silence that has an end, so the tooltip's
    // "X min left" follows the clock.
    minute: 60000,
    // How long the pointer must rest on a hot zone before its panel opens.
    dwell: 150,
    // How long typing in a menu keeps building the same search.
    typeahead: 800,
    // How often the Connection page looks for the answer to a request, and how
    // long it waits for one before it gives up. `probe` is how often the VPN
    // tab measures its connections while it is open and `probeWait` how long a
    // request made meanwhile waits for it; `settle` how long a
    // password file gets to reach the disk before the request that names it.
    poll: 1500,
    patience: 90000,
    probe: 60000,
    probeWait: 20000,
    settle: 150,
    // Typing pauses this long before a search runs; a search that never
    // answers is given up after `timeout`.
    debounce: 220,
    timeout: 6000,
    easing: "outCubic"
}

// How popups and the notification stack open (see frame.js liquid / smooth).
// Glass: a drop of liquid. open / close are ms for the whole timeline; the
// rest are fractions of it (spreadEnd, swellEnd, snapAt, contentAt) or
// ratios: overshoot of the spring, swell of the fillets, pull of a floating
// card in gaps, stretch of a card gliding to another button.
motion.liquid = {
    open: 460,
    close: 280,
    overshoot: 1.1,
    spreadEnd: 0.7,
    swellEnd: 0.8,
    swell: 0.9,
    pull: 0.9,
    snapAt: 0.45,
    contentAt: 0.55,
    stretch: 0.12
}

// Solid: a short fade and slide from the bar, no overshoot (shift in px).
motion.smooth = {
    open: motion.base,
    close: motion.fast,
    contentAt: 0.4,
    scale: 0.96,
    shift: 6,
    stretch: 0
}

// Text field: box height per size, the password shape as a fraction of the
// font size, and the search look's lift (a shadow's blur and drop below the
// bar, and its ink alpha at rest, under the pointer and focused).
var field = {
    height: { sm: 40, md: 52, lg: 64 },
    shape: 0.9,
    lift: { blur: 14, offset: 4, rest: 0.10, hover: 0.16, focus: 0.24 }
}

// Slider track thickness per size; the handle and the gaps around it.
var slider = {
    // A hairline progress track.
    thin: 3,
    sm: 8,
    md: 16,
    lg: 28,
    handle: 4,
    // The handle grows taller while the pointer holds it or the wheel turns;
    // the keyboard makes it thicker and accent-coloured: focus is never a
    // ring around the track.
    grow: 1.4,
    focusWidth: 1.75,
    gap: 4,
    // How tall a vertical slider is when nothing sizes it.
    length: 160,
    // Wheel scrolling: angle units and touchpad pixels that make one notch.
    wheelAngle: 120,
    wheelPixels: 60
}

// The colour picker (kit/composed/VitrailColorPicker). Per size: the wheel's
// `wheel` diameter, the tone track's `track` thickness and the `marker` that
// sits on both (the colour it holds, inside a `ring`). The marker grows by
// `grow` while the pointer holds it. `lightness` is the lightness the wheel is
// drawn at, `edge` px the soft rim of the wheel, `step` how far an arrow key
// moves the tone (0..1), `dialog` the width of a dialog that holds the picker.
var colorPicker = {
    wheel: { sm: 132, md: 176, lg: 224 },
    track: { sm: 12, md: 16, lg: 20 },
    marker: { sm: 20, md: 24, lg: 28 },
    ring: 3,
    grow: 1.15,
    lightness: 0.5,
    edge: 1.5,
    step: 0.02,
    dialog: 320
}

// Colour scheme swatches and Appearance hero layout.
var swatch = {
    diameter: 48,
    ring: 2.5,
    ringGap: 3,
    tileWidth: 96,
    tileHeight: 88,
    namedTileHeight: 94,
    heroHeight: 188,
    badge: 38,
    headerBadge: 42,
    dot: 15,
    modePill: 38,
    filterPill: 32
}

// Cohesive settings cards, scalloped badges and pill tabs.
var card = {
    radiusFactor: 1.15,
    fillAlpha: 0.05,
    badgeAlpha: 0.22,
    pillFillAlpha: 0.22,
    pillHoverAlpha: 0.06,
    dashAlpha: 0.22,
    sectionBadge: 36,
    headerBadge: 40,
    railBadge: 30
}

// Unified M3E bar popup geometry, badges, borders and compact list rows.
var popup = {
    headerBadge: 28,
    headerIcon: 16,
    cardBadge: 28,
    cardIcon: 16,
    cardPadY: 8,
    cardRadiusFactor: 0.85,
    cardGap: 6,
    rowGap: 3,
    rowRadiusOuter: 12,
    rowRadiusInner: 4,
    rowBadge: 28,
    rowIcon: 16,
    rowHeight: 40,
    dividerAlpha: 0.10,
    cardFillAlpha: 0.055,
    cardHoverAlpha: 0.10,
    cardActiveAlpha: 0.14,
    cardActiveHoverAlpha: 0.19,
    cardBorderAlpha: 0.11,
    cardHoverBorderAlpha: 0.22,
    cardActiveBorderAlpha: 0.34,
    badgeAlpha: 0.18,
    badgeInactiveAlpha: 0.08,
    pillHeight: 22,
    pillPadX: 8
}

// The OSD of volume, microphone and brightness (bar/osd). `size` is the
// slider's, `length` how long each is, `hot` how far the invisible hot zone
// reaches past the frame border, `hide` and `extension` the pointer's grace
// before the panel and its device card go, `key` how long a media key keeps
// its slider up, `step` the percent a key press (or a wheel notch) moves, `write` how long a
// slider drag waits before it reaches the monitor, `card` the device card's
// width, `stale` how long a brightness reading is trusted.
var osd = {
    size: "md",
    length: 120,
    hot: 5,
    hide: 600,
    extension: 250,
    key: 2000,
    step: 5,
    write: 150,
    stale: 10000,
    card: 300
}

// The badge the settings window leaves on every output while it is open: the
// output's name at the top of each screen, and the card's width and distance
// from the top edge.
var monitorEdit = {
    label: 320,
    top: "xl"
}

// The Monitors canvas's alignment guides while an output is dragged: a line
// across the canvas where its edges or centre line up with another output's
// (`guide`), and a stronger one where it lies flush against another's edge
// (`flush`). `width` px of the primary colour at `alpha`.
var monitorCanvas = {
    guide: { width: 1, alpha: 0.55 },
    flush: { width: 2, alpha: 1 }
}

// The in-place desktop editor: the right-click menu's width, the palette's
// height, the card heights per registry size and the resize handle.
var desktopEdit = {
    menu: 284,
    menuPad: 8,
    menuRadius: 20,
    menuRow: { height: 48, gap: 3, radiusOuter: 14, radiusInner: 4, badge: 32, icon: 17 },
    // The wallpaper carousel above the menu's rows: wide active hero + slimmer peeking tiles.
    strip: { height: 112, activeWidth: 142, tile: 76, gap: 6, radius: 14 },
    // How many preset rows the menu shows before it scrolls.
    presetList: { height: 300 },
    cardSm: 64,
    cardMd: 84,
    cardLg: 104,
    handle: 18
}

// The capture overlay: the selection's handles, its border, the guides that
// follow the pointer, how dark the rest of the screen gets and the outline of
// the window the window mode would take.
// liquid: how the drawn area follows the exact selection. Each of its four
// edges is a spring integrated by hand every frame (`spring` stiffness in
// 1/s^2 per unit `mass`, `damping` ratio 0..1 with 1 critical, `epsilon` px at
// which it rests) toward the exact edge, so a dragged edge overshoots and
// wobbles to rest while trailing the pointer by only about 2 x damping x
// speed / sqrt(spring) px. `rest` is the corner radius when still, `swell` px of extra
// radius per px the widest edge still has to travel (surface tension), capped
// at `max`. `bow` is how far (as a fraction of the px an edge still has to
// travel) the middle of that edge bulges, at most `bowMax` px and a fifth of
// the area's shorter side. `drop` px is the drop it is born as at the pointer;
// `glide` ms is the timeline of that birth and of a jump (how long the neck
// lasts: about 45% of it).
// ask: `width` of the question field of "Ask AI". card: `width` of the result
// card (translation, code, palette) and the `lines` of text it shows; the
// palette's `swatch` tiles are `columns` per row, `height` px tall, with an
// outline of `edge` alpha. detect: ms the selection must rest before it is
// searched for text and codes. pin: the floating copy of an area: wheel
// `zoomStep` per notch between `zoomMin` and `zoomMax`, `opacityStep` per
// Ctrl+wheel notch down to `opacityMin`.
// editor: the screenshot editor (bar/capture/Editor*.qml). Lengths are px of
// the picture unless noted. window: the card's `width` and `height` at least
// (canvas included), and the `share` of the screen it may take at most.
// color: the six `swatches` (annotation marks are the same on any wallpaper,
// so they are not palette roles), the `swatch` diameter and `ring` of the
// chosen one, `ink` the two colours a text background is chosen from (the one
// that contrasts with the text), `start` the first colour. backdrop: the
// share of the foreground tinting the canvas behind the picture. scrim: the
// share of the foreground that dims the card under a dialog; dialog: its
// `width`. zoom: the view's multiplier of the fit (`min`..`max`, `step` per
// press). drag: the `least` a shape or arrow must be dragged to count, and
// the `smooth` distance between pen points. slider: the width of an option's
// slider. Per tool: pen / shape / arrow `width`, pen `opacity` and text
// `size` are ranges like `ranges`; `highlighter` widens the pen by `width`
// and caps its opacity at `opacity`; `fill` is the translucent fill's alpha;
// `head` the arrow head's length per px of line width, at least `headMin`,
// opening `angle` degrees each side; `dash` the dash and the gap in line
// widths; `pad` the solid text background's padding, as a share of the size.
var capture = {
    handle: 12,
    ask: { width: 360 },
    card: { width: 360, lines: 12, swatch: { columns: 3, height: 44, edge: 0.25 } },
    detect: 300,
    pin: { zoomMin: 0.1, zoomMax: 8, zoomStep: 1.1, opacityStep: 0.05, opacityMin: 0.2 },
    editor: {
        window: { width: 860, height: 460, share: 0.9 },
        color: {
            swatches: ["#F44336", "#FFC107", "#4CAF50", "#2196F3", "#FFFFFF", "#000000"],
            swatch: 24,
            ring: 2,
            ink: { light: "#FFFFFF", dark: "#000000" },
            start: "#F44336"
        },
        backdrop: 0.1,
        scrim: 0.5,
        dialog: { width: 380 },
        zoom: { min: 0.25, max: 8, step: 1.25 },
        drag: { least: 3, smooth: 1.5 },
        slider: 120,
        pen: {
            width: { min: 1, max: 48, step: 1, value: 4 },
            opacity: { min: 0.1, max: 1, step: 0.05, value: 1 },
            highlighter: { width: 3, opacity: 0.4 }
        },
        text: { size: { min: 10, max: 160, step: 2, value: 32 }, pad: 0.25 },
        shape: { width: { min: 1, max: 40, step: 1, value: 4 }, fill: 0.3 },
        arrow: { width: { min: 1, max: 40, step: 1, value: 4 }, head: 4, headMin: 14, angle: 28, dash: [3, 2] }
    },
    border: 2,
    guide: { width: 1, alpha: 0.6 },
    dim: 0.55,
    window: 3,
    liquid: {
        spring: 16000, damping: 0.65, mass: 1, epsilon: 0.25,
        rest: 6, swell: 0.3, max: 40, bow: 0.4, bowMax: 48, drop: 14, glide: 240
    }
}

// The clipboard panel's hover preview: the card shows a copy with its own style
// (or its image) beside the hovered row. `width` and `height` bound the card,
// `lines` the text it shows, `maxFont` the biggest font a copied style may use
// (bigger ones are scaled down to it), `gap` px from the panel and `margin`
// px kept from the screen's edge. `rowWidth`, `rowHeight` and `rowLines` bound
// the same preview when the bar's clipboard popup draws it as a compact row.
var clipboard = {
    preview: { width: 420, height: 340, lines: 14, maxFont: 28, gap: 12, margin: 12, paper: 14,
               rowWidth: 348, rowHeight: 96, rowLines: 2 }
}

// The media player (bar/media). Lengths are px, times ms.
// disc: `size` of the cover, `pad` of room around it for the ring, `marks`
// dashes in the ring, `gap` from the cover to the ring, `dot` the mark's
// thickness and its length when paused (a dotted border), `longest` how far a
// mark grows while playing, `idle` / `low` the mark opacity when paused / at
// its shortest while playing, `settle` how long the ring takes to change
// between dots and bars, `bounce` one bounce of the bars, `turn` one revolution
// of the record, `hole` the spindle hole, `label` the label circle's diameter
// and `labelMin` the smallest text in it. The record is `vinyl` times darker
// than the theme's dark tone, with `grooves` (radii in px) drawn at the
// `groove` opacity of the light tone and an `edge` outline `edgeWidth` px
// wide. The tonearm has its pivot at `armAngle` degrees around the record,
// `armReach` of the radius out, and its head at `headAngle` / `headReach`;
// `arm` is its thickness, `pivot` the base's diameter, `headLength` /
// `headWidth` the head and `armTone` its opacity.
// cassette: every number is px of a tape 80 wide (the preview scales it).
// progress: the wave drawn over the shell slider's filled part (the slider's
// own size sets the thickness): `amplitude` and `wavelength`, `period` ms a wave
// takes to travel one wavelength (calm), `settle` ms the wave takes to fade
// and ease in or out when playback changes, `step` px between wave samples.
// panel: the card's content `width`.
// chip: the application chip and its list: `icon` / `rowIcon` app icon sizes,
// `nameMax` the widest a name gets before it scrolls (a shorter one takes its
// own width), `padY` vertical padding of the chip, `row` height of a list
// entry, `rest` / `open` / `current` the fill opacity of the chip, of
// the open chip and of the current entry, `listRadius` / `rowRadius` the list's
// and an entry's corners as a fraction of the shell radius, `listGap` between
// entries.
// preview: the settings tile's room for a look, and how much it is scaled.
var media = {
    disc: {
        size: 68,
        pad: 13,
        marks: 36,
        gap: 2,
        dot: 3,
        longest: 11,
        idle: 0.6,
        low: 0.4,
        settle: 420,
        bounce: 1200,
        turn: 8000,
        hole: 6,
        label: 40,
        labelMin: 6,
        vinyl: 6,
        grooves: [32, 29, 26, 23],
        groove: 0.14,
        edge: 0.35,
        edgeWidth: 1,
        armAngle: -48,
        armReach: 0.92,
        headAngle: 22,
        headReach: 0.7,
        arm: 2,
        pivot: 6,
        headLength: 8,
        headWidth: 4,
        armTone: 0.9
    },
    cassette: {
        width: 80,
        height: 52,
        radius: 5,
        deepen: 1.5,
        textMin: 5,
        edge: 0.2,
        edgeWidth: 1,
        screwTone: 0.6,
        lineTone: 0.45,
        screw: 3,
        screwAt: 3,
        labelX: 9,
        labelY: 5,
        labelWidth: 62,
        labelHeight: 30,
        labelRadius: 2,
        letter: 13,
        letterX: 2,
        letterY: -1,
        lineX: 17,
        lineY: 3,
        lineStep: 3,
        lineWidth: 36,
        lineShort: 24,
        bandPrimary: 3,
        bandSecondary: 1,
        windowX: 18,
        windowY: 16,
        windowWidth: 44,
        windowHeight: 14,
        windowRadius: 4,
        reel: 11,
        hub: 6,
        teeth: 6,
        tooth: 1.5,
        stripHeight: 1.5,
        taper: 2,
        turn: 2500,
        baseY: 37,
        baseInset: 12,
        baseTaper: 5,
        baseHeight: 13,
        hole: 4,
        holeAt: 21,
        slot: 3,
        slotAt: 10
    },
    progress: {
        amplitude: 3,
        wavelength: 30,
        period: 5000,
        settle: 420,
        step: 2
    },
    panel: {
        width: 360
    },
    chip: {
        icon: 14,
        rowIcon: 16,
        nameMax: 96,
        padY: 3,
        row: 26,
        rest: 0.07,
        open: 0.12,
        current: 0.16,
        listRadius: 0.6,
        rowRadius: 0.4,
        listGap: 2
    },
    preview: {
        width: 64,
        height: 56,
        disc: 0.6,
        cassette: 0.75
    },
    cover: {
        size: 78,
        radius: 12
    },
    backdrop: {
        blur: 0.72,
        scrimDark: 0.54,
        scrimLight: 0.36,
        tintAlpha: 0.38
    },
    slider: {
        height: 22,
        barHeight: 4,
        barThumb: 12,
        waveformCount: 28,
        waveformGap: 2,
        waveformMin: 0.18,
        dotsCount: 14,
        dotHeight: 5,
        glowHeight: 4,
        glowHead: 10,
        oneuiHeight: 12,
        oneuiThumbWidth: 4,
        oneuiThumbHeight: 18,
        oneuiTrackAlpha: 0.22,
        oneuiShimmerPeriod: 2800
    },
    bar: {
        artSize: 20,
        nowbarHeight: 28,
        eqBars: 3,
        eqWidth: 2,
        eqGap: 2,
        eqPeriod: 900,
        wheelStep: 0.05
    }
}

// The application launcher, in its two presentations (see the `launcher`
// variants): `popout` is the compact card under the bar, `fullscreen` the
// screen-wide one. Each: size of the card, columns and minimum cell width of
// the app grid, icon sizes, and for fullscreen the widest the content gets
// (`content`), the narrower width of the field and the lists (`narrow`) and
// the margin around it in `gap("lg")` steps. `expand` is the fraction of the
// screen the popout takes when expanded.
var launcher = {
    maxFiles: 30,
    expand: 0.8,
    popout: {
        width: 640,
        height: 560,
        columns: 6,
        tileMin: 104,
        tileIcon: 44,
        rowIcon: 32,
        content: 0,
        narrow: 0,
        margin: 0
    },
    fullscreen: {
        width: 0,
        height: 0,
        columns: 6,
        tileMin: 148,
        tileIcon: 72,
        rowIcon: 40,
        content: 1320,
        narrow: 800,
        margin: 3
    }
}

// The dock (bar/dock): the icon's edge, the padding and gap around it, the
// hot zone that reveals an auto-hidden dock, how long it waits before hiding
// again, the indicator, and the magnification defaults: how many neighbours
// the planet falloff reaches and how large its nearest icon grows.
var dock = {
    icon: 40,
    pad: "sm",
    gap: "xs",
    hot: 4,
    hide: 450,
    indicator: 4,
    indicatorInset: 4,
    magnify: {
        range: ranges.dockMagnifyRange.value,
        scale: ranges.dockMagnifyScale.value
    }
}

// The launch droplet (bar/droplet): how long a launching app gets to map
// before the drop gives up, how long it takes to fade once it does (ms), how
// often the shell looks for the new window, how long a mapped window may keep
// moving before its rect is taken anyway, how often the live rect map refreshes
// (ms), the tint of the shape, and `match` px a mapped window may differ from
// the predicted slot for the drop to hand over to it at once, and `map` ms the
// overlay layer needs to appear before an animation on it can be seen.
var droplet = {
    timeout: 4000,
    fade: 240,
    settle: 60,
    poll: 60,
    stabilize: 250,
    refresh: 1000,
    tint: 0.7,
    match: 24,
    map: 90,
    // Closing: the ring of droplets (the window shrinks natively) leaves the
    // last rect's edge and travels `reach` of its longer side (at least
    // `reachMin` px), each at `size` px, all gone within `duration` ms.
    burst: {
        count: 7,
        duration: 250,
        reach: 0.08,
        reachMin: 36,
        size: 14
    }
}

// The tray (bar/tray): `columns` the most icons per row in the popup style,
// `menu` the width of an app's menu card, `dot` the attention dot, px.
var tray = {
    columns: 4,
    menu: 300,
    dot: 6
}

// The dashboard popup: one card size every tab shares, so switching a tab
// never moves the popup. A tab taller than this scrolls inside the card.
var dashboard = {
    width: 440,
    height: 440
}

// Clock faces and stacked typography: dial sizes per density, ring/surface
// geometry, tick/numeral/hand ratios and stacked line height.
var clock = {
    dial: { sm: 92, md: 128, lg: 168 },
    dashboardDial: 84,
    ringWidth: 1.5,
    ringOpacity: 0.28,
    surfaceOpacity: 0.22,
    filledOpacity: 0.22,
    shapeOpacity: 0.34,
    accentBar: 3,
    tickMajor: { length: 0.14, width: 2.2, inset: 0.08, opacity: 0.9 },
    tickMinor: { length: 0.07, width: 1.2, inset: 0.08, opacity: 0.4 },
    modernDot: 0.036,
    numeralInset: 0.26,
    numeralInsetAll: 0.24,
    numeralScaleAll: 0.105,
    numeralScaleCardinal: 0.13,
    numeralMinSize: 8,
    periodOffset: 0.28,
    hand: {
        hour:   { length: 0.48, width: 3.4, tail: 0.10 },
        minute: { length: 0.72, width: 2.4, tail: 0.14 },
        second: { length: 0.78, width: 1.4, tail: 0.18 }
    },
    materialHand: { hourLength: 0.44, hourWidth: 0.085, minuteLength: 0.68, minuteWidth: 0.085, dotSize: 0.11, dotRadius: 0.78 },
    needleHand: { hourLength: 0.50, hourWidth: 0.048, minuteLength: 0.74, minuteWidth: 0.036, tail: 0.14 },
    lollipopHand: { hourLength: 0.48, minuteLength: 0.72, stemWidth: 2, capsuleWidth: 5, capsuleStart: 0.16, innerWidth: 2 },
    minimalHand: { hourLength: 0.48, hourWidth: 2, minuteLength: 0.74, minuteWidth: 1.5 },
    pivot: 6,
    pivotInner: 3,
    stackedLineHeight: 0.88,
    stacked: { scale: 1.35, compactScale: 1.05, lineHeight: 0.85 },
    overlap: { scale: 1.85, compactScale: 1.30, offsetX: 0.16, offsetY: 0.42, hoursOpacity: 0.42, periodOverlap: 0.72, lineHeight: 0.82 },
    pill: { padX: 28, padY: 16, compactPadX: 22, compactPadY: 10, minWidth: 168 },
    oval: { padX: 28, padY: 22, compactPadX: 22, compactPadY: 10, minWidth: 132, compactMinWidth: 108, digitScale: 1.25, compactDigitScale: 0.85 },
    card: { padX: 22, padY: 16, compactPadX: 18, compactPadY: 10, minWidth: 176 }
}

// The audio visualiser (bar/shell.qml background layer): `bars` is cava's
// count, `coverage` the bar's share of its cell (the rest is the gap), `floor`
// the smallest bar as a fraction of the height, `width` / `maxWidth` the strip
// relative to the screen, and `smoothing` ms each bar takes to follow a new
// level. Reflection stands the bars on `baseline` of the height, mirrors them
// below it at `fade` opacity and `reach` of their height. The panel gives the
// strip a surface with `padding` (a gap step), `radius` times the shell radius
// and `width` of the screen.
// circle: `count` bars around the centre, their `radius` as a share of the
// strip's half height, `inner` where a bar starts and `coverage` its share of
// the angular cell (the rest is the gap).
// waves: `count` samples per line, `lines` of them, their `amplitude` as a
// share of the height, `spread` the distance between lines, `fade` the opacity
// each line loses to the one above it and `thickness` in px.
var visualiser = {
    bars: 64,
    coverage: 0.52,
    floor: 0.04,
    width: 0.66,
    maxWidth: 1280,
    smoothing: 90,
    reflection: { baseline: 0.72, fade: 0.28, reach: 0.62, gap: 2 },
    panel: { padding: "lg", radius: 1.5, width: 0.72 },
    circle: { count: 48, radius: 0.88, inner: 0.36, coverage: 0.5 },
    waves: { count: 48, lines: 3, amplitude: 0.34, spread: 0.16, fade: 0.55, thickness: 2 }
}

// The in-place editor's bar preview (bar/desktop/BarPreview.qml): `target`
// is the share of the primary tint behind the group or chip a drop would land
// in. A hidden element is left out of the strip, as the bar leaves it out.
var barPreview = {
    target: 0.3
}

var space = {
    xs: 0.35,
    sm: 0.6,
    md: 1.0,
    lg: 1.6,
    xl: 2.4
}

// Bar density: the share of each gap a bar keeps. The font never changes.
var density = {
    comfortable: 1,
    compact: 0.55
}

function size(name) {
    return Math.round(font.base * (font.scale[name] || 1))
}

function gap(name) {
    return Math.round(ranges.spacing.value * (space[name] || 1))
}

function duration(name) {
    return motion[name] || motion.base
}
