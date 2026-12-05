#!/usr/bin/env bash
# Smoke test for the Qt/QML settings window.
#
# Runtime QML errors are silent in this environment, so the window renders
# itself offscreen and only writes the marker after every component loaded.
set -uo pipefail

REPO="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
pass=0
fail=0

ok() {
    printf 'ok - %s\n' "$1"
    pass=$((pass + 1))
}

not_ok() {
    printf 'not ok - %s\n' "$1"
    shift
    printf '  %s\n' "$@"
    fail=$((fail + 1))
}

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

# Qt 6's qmllint lives with qt6-declarative; a Qt5 one in PATH would not do.
if [[ -x /usr/lib/qt6/bin/qmllint ]]; then
    QMLLINT=/usr/lib/qt6/bin/qmllint
else
    QMLLINT="$(command -v qmllint || true)"
fi
[[ -n "$QMLLINT" ]] || {
    printf 'qmllint is missing\n' >&2
    exit 1
}

for file in "$REPO"/kit/*.qml "$REPO"/kit/base/*.qml "$REPO"/kit/composed/*.qml \
    "$REPO"/shell/*.qml "$REPO"/shell/pages/*.qml "$REPO"/login/*.qml "$REPO"/lock/*.qml \
    "$REPO"/gallery/*.qml "$REPO"/bar/capture/*.qml "$REPO"/bar/clipboard/*.qml; do
    name="qmllint $(basename "$file")"
    if output="$("$QMLLINT" "$file" 2>&1)"; then
        ok "$name"
    else
        not_ok "$name" "$output"
    fi
done

# The launcher uses Quickshell types, so only a Quickshell process can load it.
# Its fixture sits beside a symlink to bar/ because Quickshell refuses imports
# from outside the config folder. A QML error in the launcher makes
# createObject() return null and the process exit non-zero.
if ! command -v quickshell >/dev/null 2>&1; then
    not_ok "launcher loads in the shell" "quickshell is missing"
else
    mkdir -p "$tmp/launcher" "$tmp/launcher-runtime"
    ln -s "$REPO/bar" "$tmp/launcher/bar"
    cp "$REPO/tests/fixtures/launcher_smoke.qml" "$tmp/launcher/shell.qml"
    if XDG_CONFIG_HOME="$tmp/launcher-config" XDG_CACHE_HOME="$tmp/launcher-cache" \
        XDG_RUNTIME_DIR="$tmp/launcher-runtime" \
        QT_QPA_PLATFORM=offscreen timeout 20 quickshell --path "$tmp/launcher/shell.qml" \
        >"$tmp/launcher.log" 2>&1 && grep -q "launcher smoke: loaded" "$tmp/launcher.log"; then
        ok "launcher loads in the shell"
    else
        not_ok "launcher loads in the shell" \
            "$(grep -E 'ERROR|Failed|did not load|timed out' "$tmp/launcher.log" | head -5)"
    fi
fi

if XDG_CONFIG_HOME="$tmp/config" XDG_CACHE_HOME="$tmp/cache" \
    QT_QPA_PLATFORM=offscreen timeout 25 "$REPO/bin/vitrail-settings" --selftest >/dev/null 2>&1; then
    ok "window loads and exits"
else
    not_ok "window loads and exits" "exit code $?"
fi

settings="$tmp/config/vitrail/misc.ini"
if grep -q '^selftest=' "$settings" 2>/dev/null; then
    ok "settings are persisted"
else
    not_ok "settings are persisted" "no selftest key in $settings"
fi

# The capture toolbar is the overlay's whole UI and loads without a Wayland
# output; the overlay's layer surfaces need a compositor and are checked by
# hand (docs/manual-checks.md).
if ! command -v quickshell >/dev/null 2>&1; then
    not_ok "capture toolbar loads in the shell" "quickshell is missing"
else
    mkdir -p "$tmp/capture" "$tmp/capture-runtime"
    ln -s "$REPO/bar" "$tmp/capture/bar"
    cp "$REPO/tests/fixtures/capture_smoke.qml" "$tmp/capture/shell.qml"
    if XDG_CONFIG_HOME="$tmp/capture-config" XDG_CACHE_HOME="$tmp/capture-cache" \
        XDG_RUNTIME_DIR="$tmp/capture-runtime" \
        QT_QPA_PLATFORM=offscreen timeout 20 quickshell --path "$tmp/capture/shell.qml" \
        >"$tmp/capture.log" 2>&1 && grep -q "capture smoke: loaded" "$tmp/capture.log"; then
        ok "capture toolbar loads in the shell"
    else
        not_ok "capture toolbar loads in the shell" \
            "$(grep -E 'ERROR|Failed|did not load|no size|timed out' "$tmp/capture.log" | head -5)"
    fi
fi

# The editor's Bar tab draws the preview with the shell's own element
# components; a component the shell cannot resolve leaves the strip empty with
# only a console warning, which the QML unit tests (Qt's engine imports the
# folder implicitly) cannot catch.
if ! command -v quickshell >/dev/null 2>&1; then
    not_ok "the editor builds its bar in the shell" "quickshell is missing"
else
    mkdir -p "$tmp/editor" "$tmp/editor-runtime"
    ln -s "$REPO/bar" "$tmp/editor/bar"
    cp "$REPO/tests/fixtures/editor_smoke.qml" "$tmp/editor/shell.qml"
    if XDG_CONFIG_HOME="$tmp/editor-config" XDG_CACHE_HOME="$tmp/editor-cache" \
        XDG_RUNTIME_DIR="$tmp/editor-runtime" \
        QT_QPA_PLATFORM=offscreen timeout 30 quickshell --path "$tmp/editor/shell.qml" \
        >"$tmp/editor.log" 2>&1 && grep -q "editor smoke: loaded" "$tmp/editor.log"; then
        ok "the editor builds its bar in the shell"
    else
        not_ok "the editor builds its bar in the shell" \
            "$(grep -E 'ERROR|not a type|did not load|did not write|timed out' "$tmp/editor.log" | head -5)"
    fi
fi

# The clock popup's extra tabs load a bar panel the host hands over
# (`panelFor`). The dashboard itself imports no Quickshell; only this process
# proves the host, the loader and the tab's data ask agree.
if ! command -v quickshell >/dev/null 2>&1; then
    not_ok "the clock popup loads a bar panel in the shell" "quickshell is missing"
else
    mkdir -p "$tmp/dashboard" "$tmp/dashboard-runtime"
    ln -s "$REPO/bar" "$tmp/dashboard/bar"
    cp "$REPO/tests/fixtures/dashboard_smoke.qml" "$tmp/dashboard/shell.qml"
    if XDG_CONFIG_HOME="$tmp/dashboard-config" XDG_CACHE_HOME="$tmp/dashboard-cache" \
        XDG_RUNTIME_DIR="$tmp/dashboard-runtime" \
        QT_QPA_PLATFORM=offscreen timeout 30 quickshell --path "$tmp/dashboard/shell.qml" \
        >"$tmp/dashboard.log" 2>&1 && grep -q "dashboard smoke: loaded" "$tmp/dashboard.log"; then
        ok "the clock popup loads a bar panel in the shell"
    else
        not_ok "the clock popup loads a bar panel in the shell" \
            "$(grep -E 'ERROR|not a type|did not load|did not come up|timed out' "$tmp/dashboard.log" | head -5)"
    fi
fi

if [[ -s "$tmp/config/vitrail/selftest.png" ]]; then
    ok "settings window renders"
else
    not_ok "settings window renders" "selftest.png missing or empty"
fi

# Pages are built when their category is first shown, so the run above covers
# only the first one: open each category on its own and require it to render.
# A page that fails to build makes the selftest exit non-zero (LazyPage.qml).
categories="$(grep -oP '^\s+\{ key: "\K[\w-]+(?=", group:)' "$REPO/shell/main.qml")"
pages="$(grep -c '^ *LazyPage {' "$REPO/shell/main.qml")"
if [[ "$(wc -w <<<"$categories")" -ne "$pages" ]]; then
    not_ok "every category has a page" "$(wc -w <<<"$categories") categories, $pages pages"
fi
for category in $categories; do
    (
        XDG_CONFIG_HOME="$tmp/config-$category" XDG_CACHE_HOME="$tmp/cache-$category" \
            QT_QPA_PLATFORM=offscreen timeout 25 "$REPO/bin/vitrail-settings" \
            --selftest --category "$category" >/dev/null 2>&1
    ) &
done
wait
for category in $categories; do
    if [[ -s "$tmp/config-$category/vitrail/selftest.png" ]]; then
        ok "category $category renders"
    else
        not_ok "category $category renders" "selftest.png missing: the page did not load"
    fi
done

for screen in login lock; do
    target="$tmp/${screen}.png"
    if QT_QPA_PLATFORM=offscreen timeout 25 "$REPO/bin/vitrail-preview" "$screen" --grab "$target" >/dev/null 2>&1 \
        && [[ -s "$target" ]]; then
        ok "${screen} screen renders"
    else
        not_ok "${screen} screen renders" "render or grab failed"
    fi
done

if QT_QPA_PLATFORM=offscreen timeout 120 /usr/lib/qt6/bin/qmltestrunner -import "$REPO/tests/qml/stubs" -input "$REPO/tests/qml" >"$tmp/qmltest.log" 2>&1; then
    ok "qml unit tests"
else
    not_ok "qml unit tests" "$(grep -E 'FAIL|Totals' "$tmp/qmltest.log")"
fi

for theme in dark light; do
    target="$tmp/gallery-${theme}.png"
    if QT_QPA_PLATFORM=offscreen timeout 25 "$REPO/bin/vitrail-gallery" --theme "$theme" --grab "$target" >/dev/null 2>&1 \
        && [[ -s "$target" ]]; then
        ok "gallery renders (${theme})"
    else
        not_ok "gallery renders (${theme})" "render or grab failed"
    fi
done

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[[ $fail -eq 0 ]]
