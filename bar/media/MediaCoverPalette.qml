import QtQuick
import "../kit"
import "media.js" as Media

// Extracts a readable accent, foreground ink, secondary tone, and surface tint
// from the current album art URL (file:// or http(s)://) via a tiny 16x16
// offscreen Canvas sampler. Falls back smoothly to theme tokens when inactive,
// empty, or failed.
Item {
    id: root

    property string coverUrl: ""
    property bool active: false
    property bool dark: VitrailTokens.dark
    property color fallbackAccent: VitrailTokens.color("primary", "#a8c7fa")
    property color fallbackAccentForeground: VitrailTokens.color("accentForeground", "#002f65")
    property color fallbackSurface: VitrailTokens.color("surface", "#13161a")
    property color fallbackSecondary: VitrailTokens.color("info", "#8ab4f8")

    property bool _extractedValid: false
    property color _extractedAccent: fallbackAccent
    property color _extractedAccentFg: fallbackAccentForeground
    property color _extractedSurface: fallbackSurface
    property color _extractedSecondary: fallbackSecondary
    property string _loadedUrl: ""

    readonly property bool adapted: root.active && root._extractedValid
    property color accent: root.adapted ? root._extractedAccent : root.fallbackAccent
    property color accentForeground: root.adapted ? root._extractedAccentFg : root.fallbackAccentForeground
    property color surfaceTint: root.adapted ? root._extractedSurface : root.fallbackSurface
    property color secondary: root.adapted ? root._extractedSecondary : root.fallbackSecondary

    Behavior on accent { ColorAnimation { duration: VitrailTokens.duration("base") } }
    Behavior on accentForeground { ColorAnimation { duration: VitrailTokens.duration("base") } }
    Behavior on surfaceTint { ColorAnimation { duration: VitrailTokens.duration("base") } }
    Behavior on secondary { ColorAnimation { duration: VitrailTokens.duration("base") } }

    width: 0
    height: 0

    function triggerSample() {
        if (!root.active || root.coverUrl === "") {
            root._extractedValid = false
            return
        }
        const url = root.coverUrl
        if (root._loadedUrl !== "" && root._loadedUrl !== url) {
            sampler.unloadImage(root._loadedUrl)
            root._loadedUrl = ""
        }
        if (sampler.isImageLoaded(url)) {
            sampler.requestPaint()
        } else {
            root._loadedUrl = url
            sampler.loadImage(url)
        }
    }

    onDarkChanged: root.triggerSample()
    onActiveChanged: {
        if (!root.active)
            root._extractedValid = false
        else
            root.triggerSample()
    }
    onCoverUrlChanged: {
        if (root.coverUrl === "")
            root._extractedValid = false
        else if (root.active)
            root.triggerSample()
    }

    Image {
        id: probe

        width: 32
        height: 32
        visible: false
        asynchronous: true
        cache: true
        sourceSize: Qt.size(32, 32)
        source: (root.active && root.coverUrl !== "") ? root.coverUrl : ""

        onStatusChanged: {
            if (status === Image.Ready && root.active)
                root.triggerSample()
            else if (status === Image.Error || status === Image.Null)
                root._extractedValid = false
        }
    }

    Canvas {
        id: sampler

        width: 16
        height: 16
        opacity: 0.001
        enabled: false
        renderTarget: Canvas.Image

        onImageLoaded: {
            if (!root.active || root.coverUrl === "") {
                root._extractedValid = false
                return
            }
            if (sampler.isImageError(root.coverUrl)) {
                root._extractedValid = false
                return
            }
            if (sampler.isImageLoaded(root.coverUrl))
                sampler.requestPaint()
        }

        onPaint: {
            if (!root.active || root.coverUrl === "") {
                root._extractedValid = false
                return
            }
            const url = root.coverUrl
            if (!sampler.isImageLoaded(url) && probe.status !== Image.Ready)
                return
            try {
                const ctx = getContext("2d")
                ctx.reset()
                if (sampler.isImageLoaded(url))
                    ctx.drawImage(url, 0, 0, 16, 16)
                else
                    ctx.drawImage(probe, 0, 0, 16, 16)
                const imgData = ctx.getImageData(0, 0, 16, 16)
                const res = Media.extractAccentFromPixels(imgData ? imgData.data : null, root.dark)
                if (res && res.valid) {
                    root._extractedAccent = res.accent
                    root._extractedAccentFg = res.accentForeground
                    root._extractedSurface = res.surface
                    root._extractedSecondary = res.secondary
                    root._extractedValid = true
                } else {
                    root._extractedValid = false
                }
            } catch (e) {
                root._extractedValid = false
            }
        }
    }
}
