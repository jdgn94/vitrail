.pragma library

function pad2(value) {
    return value < 10 ? "0" + value : String(value)
}

function elapsedSeconds(startedEpoch, nowMs) {
    var start = Number(startedEpoch)
    if (!(start > 0))
        return 0
    return Math.max(0, Math.floor((Number(nowMs) || 0) / 1000 - start))
}

function formatElapsed(seconds) {
    var total = Math.max(0, Math.floor(Number(seconds) || 0))
    var hours = Math.floor(total / 3600)
    var mins = Math.floor((total % 3600) / 60)
    var secs = total % 60
    if (hours > 0)
        return hours + ":" + pad2(mins) + ":" + pad2(secs)
    return pad2(mins) + ":" + pad2(secs)
}

function tooltipDetail(elapsedText, hasAudio, recordPath, t) {
    var parts = []
    if (elapsedText)
        parts.push(elapsedText)
    parts.push(t(hasAudio ? "bar.widget.recording.audio" : "bar.widget.recording.muted"))
    parts.push(t("bar.widget.recording.clickToStop"))
    return parts.join(" · ")
}
