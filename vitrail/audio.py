"""The sound card's graph: sinks, sources and the applications playing on them.

    python3 -m vitrail.audio state

`pw-dump` prints the whole PipeWire graph as one JSON document, so the snapshot
is one call and no third-party package. A node's `channelVolumes` are cubic
gains: the cube root is the 0-100 the OSD and `wpctl` show. Default devices come
from PipeWire's `default` metadata (the configured one is the fallback).

A stream's sink is the input node of its links, not a property of the stream, so
the links are grouped by their output node. Each stream keeps the PipeWire node
id (`id`, what `wpctl` changes) and the object serial (`serial`, what `pactl`
calls the sink input and needs to move it).

Actions use `wpctl` for volume, mute and the default device. WirePlumber has no
way to move a stream, so a move uses `pactl` (libpulse) and reports itself as
unsupported when the program is missing rather than pretending it worked. The
command line runs one action per process (`state`, `volume`, `mute`,
`default`, `move`), which is how the bar calls them. Everything that parses or
decides is a pure function; the subprocess lives in one injectable runner.
"""

from __future__ import annotations

import json
import re
import shutil
import subprocess
import time
import sys
from collections.abc import Callable

Runner = Callable[[list[str]], "str | None"]

# WirePlumber answers at once; a daemon that hangs must not hold the bar.
READ_TIMEOUT = 5
DEFAULT_SINK = "@DEFAULT_AUDIO_SINK@"
DEFAULT_SOURCE = "@DEFAULT_AUDIO_SOURCE@"
# PipeWire's own names, as they appear in `media.class` and the object types.
NODE = "PipeWire:Interface:Node"
LINK = "PipeWire:Interface:Link"
DEVICE = "PipeWire:Interface:Device"
METADATA = "PipeWire:Interface:Metadata"
SINK_CLASS = "Audio/Sink"
SOURCE_CLASS = "Audio/Source"
DEVICE_CLASS = "Audio/Device"
STREAM_CLASS = "Stream/Output/Audio"
INPUT_STREAM_CLASS = "Stream/Input/Audio"
# The default metadata keys: the live choice first, the saved one as a fallback.
DEFAULT_KEYS = {
    "default.audio.sink": "sink",
    "default.audio.source": "source",
    "default.configured.audio.sink": "configured",
}
VOLUME_TEXT = re.compile(r"Volume:\s*([0-9]+(?:\.[0-9]+)?)")
MUTED_TEXT = re.compile(r"\[MUTED\]", re.IGNORECASE)


def run_text(argv: list[str]) -> str | None:
    """Standard output of a command; None when it is missing, fails or hangs."""
    if shutil.which(argv[0]) is None:
        return None
    try:
        done = subprocess.run(argv, capture_output=True, text=True, check=False, timeout=READ_TIMEOUT)
    except (OSError, subprocess.SubprocessError):
        return None
    return done.stdout if done.returncode == 0 else None


def parse_get_volume(text: str) -> dict:
    """`wpctl get-volume` as `{"volume": 0-100 | None, "muted": bool}`.

    The program prints `Volume: 0.50` and adds `[MUTED]` when the node is
    muted; the number is already the OSD's scale, not PipeWire's cubic gain.
    """
    found = VOLUME_TEXT.search(text or "")
    return {
        "volume": clamp_percent(float(found.group(1)) * 100) if found else None,
        "muted": MUTED_TEXT.search(text or "") is not None,
    }


def clamp_percent(value: float) -> int:
    """A number on the 0-100 scale, rounded."""
    return max(0, min(100, round(value)))


def level_percent(level: float) -> int:
    """A PipeWire channel volume (a cubic gain) as the OSD's 0-100."""
    if level <= 0:
        return 0
    return clamp_percent(100 * level ** (1.0 / 3.0))


def _props(obj: dict) -> dict:
    info = obj.get("info")
    props = info.get("props") if isinstance(info, dict) else None
    return props if isinstance(props, dict) else {}


def _params(obj: dict) -> dict:
    info = obj.get("info")
    params = info.get("params") if isinstance(info, dict) else None
    return params if isinstance(params, dict) else {}


def _volume_props(obj: dict) -> dict:
    """The first `Props` entry that carries volume or mute; the later ones are routes."""
    entries = _params(obj).get("Props")
    if isinstance(entries, list):
        for entry in entries:
            if isinstance(entry, dict) and ({"volume", "mute", "channelVolumes"} & set(entry)):
                return entry
    return {}


def _volume_mute(obj: dict) -> tuple[int, bool]:
    entry = _volume_props(obj)
    level = 1.0
    volumes = entry.get("channelVolumes")
    if isinstance(volumes, list) and volumes:
        numbers = [value for value in volumes if isinstance(value, (int, float)) and not isinstance(value, bool)]
        if numbers:
            level = sum(numbers) / len(numbers)
    elif isinstance(entry.get("volume"), (int, float)) and not isinstance(entry.get("volume"), bool):
        level = float(entry["volume"])
    return level_percent(level), bool(entry.get("mute", False))


def _serial(obj: dict, props: dict) -> object:
    value = props.get("object.serial", obj.get("id"))
    return value if isinstance(value, int) and not isinstance(value, bool) else obj.get("id")


def _device(obj: dict, media_class: str) -> dict | None:
    if obj.get("type") != NODE:
        return None
    props = _props(obj)
    if props.get("media.class") != media_class:
        return None
    name = str(props.get("node.name") or "")
    volume, muted = _volume_mute(obj)
    return {
        "id": obj.get("id"),
        "serial": _serial(obj, props),
        "name": name,
        "description": str(props.get("node.description") or props.get("node.nick") or name),
        "nickname": str(props.get("node.nick") or ""),
        "profile": str(props.get("device.profile.name") or ""),
        "card": str(props.get("api.alsa.card.name") or props.get("alsa.card_name") or ""),
        "volume": volume,
        "muted": muted,
    }


def _route_info(route: dict) -> dict:
    """A `pw-dump` route's `info`: [count, key, value, ...] as a dict."""
    info = route.get("info")
    found = {}
    if isinstance(info, list) and info and isinstance(info[0], int):
        for index in range(1, len(info) - 1, 2):
            key = info[index]
            if isinstance(key, str):
                found[key] = info[index + 1]
    return found


def _profile_suffix(name: str) -> str:
    """`output:hdmi-stereo-extra1` -> `hdmi-stereo-extra1`: the sink name's end.

    A duplex profile names its input after the output
    (`output:analog-stereo+input:analog-stereo`); the sink only carries the
    output part.
    """
    name = name.split(":", 1)[1] if ":" in name else name
    return name.split("+", 1)[0]


def _profile_classes(profile: dict) -> list:
    classes = profile.get("classes")
    return classes if isinstance(classes, list) else []


def _class_devices(profile: dict, kind: str) -> list:
    """The card devices one class of a profile covers (`Audio/Sink`,
    `Audio/Source`), from `[kind, n, "card.profile.devices", [ids]]`."""
    for entry in _profile_classes(profile)[1:]:
        if isinstance(entry, list) and entry and entry[0] == kind and len(entry) >= 4 and isinstance(entry[3], list):
            return entry[3]
    return []


def _best_profile(route: dict, by_index: dict, current_index: object) -> object:
    """The profile a route should switch to.

    A card with an input keeps it: the duplex profile of that port wins (the
    same input port when the card already had one), so choosing an output
    never takes the microphone away. A card with no input on the route takes
    its output-only profile.
    """
    indexes = [index for index in route.get("profiles") or [] if index in by_index]
    if not indexes:
        return None
    current = by_index.get(current_index) or {}
    current_input = _class_devices(current, "Audio/Source")
    duplex = [index for index in indexes if _class_devices(by_index[index], "Audio/Source")]
    if duplex:
        if current_input:
            for index in duplex:
                if _class_devices(by_index[index], "Audio/Source") == current_input:
                    return index
        return duplex[0]
    if current_index in indexes:
        return current_index
    return indexes[0]


def _port_type(route: dict) -> str:
    return str(_route_info(route).get("port.type") or "").lower()


def _is_video(route: dict) -> bool:
    """An HDMI/DisplayPort port: one monitor each, so each is its own output."""
    kind = _port_type(route)
    words = (str(route.get("name") or "") + " " + str(route.get("description") or "")).lower()
    return kind in ("hdmi", "dp", "displayport") or "hdmi-output" in words or "displayport" in words


def _form(props: dict, routes: list, active_output: dict | None) -> str:
    """What the device is, for its glyph: a monitor, headphones, Bluetooth or
    speakers. Read from the port the device is on, its own hints, and its
    headset input (a card with a headset microphone is a headset)."""
    icon = str(props.get("device.icon_name") or "").lower()
    form = str(props.get("device.form-factor") or "").lower()
    if "headset" in icon or "headphone" in icon or form in ("headset", "headphones", "headphone"):
        return "headphones"
    if active_output is not None and _is_video(active_output):
        return "monitor"
    if active_output is not None:
        words = (
            str(active_output.get("name") or "")
            + " "
            + str(active_output.get("description") or "")
            + " "
            + _port_type(active_output)
        ).lower()
        if "headphone" in words or "headset" in words:
            return "headphones"
        if _port_type(active_output) == "spdif":
            return "speakers"
    for route in routes:
        if _port_type(route) == "headset":
            return "headphones"
    if str(props.get("device.bus") or "").lower() == "bluetooth" or "bluetooth" in icon:
        return "bluetooth"
    return "speakers"


def _outputs(objects: list[dict], sinks: list[dict], default_sink: dict | None) -> list[dict]:
    """Every output the user can choose, one row per physical output.

    A monitor is an HDMI/DisplayPort port: every available one is its own row,
    which is what lets two monitors be offered. Any other card is one device,
    so only the port it is playing on is listed (an analog output and its
    S/PDIF sibling are the same speakers). A sink no card port represents (a
    virtual or combined one) is a row of its own.
    """
    by_card = {}
    for sink in sinks:
        by_card[(sink.get("card"), sink.get("profile"))] = sink
    default_id = default_sink.get("id") if default_sink else None
    entries: list[dict] = []
    covered = set()

    def add_route(obj, route, profile, index, sink, form):
        if sink is not None:
            covered.add(sink.get("id"))
        info = _route_info(route)
        detail = str(route.get("description") or "")
        label = str(
            (sink.get("nickname") or sink.get("description") if sink is not None else "")
            or info.get("device.product.name")
            or _props(obj).get("device.product.name")
            or _props(obj).get("device.description")
            or detail
            or ""
        )
        # A port with no sink yet (a PC's line out while it plays on S/PDIF)
        # is named by that port: the card's name alone would hide which one.
        if sink is None and not _is_video(route) and detail and detail not in label:
            label = f"{label} · {detail}"
        entries.append(
            {
                "kind": "route",
                "device": obj.get("id"),
                "profile": index,
                "profileName": str(profile.get("name") or ""),
                "sink": sink.get("id") if sink is not None else None,
                "label": label,
                "detail": detail,
                "icon": str(info.get("device.icon_name") or _props(obj).get("device.icon_name") or ""),
                "form": form,
                "active": sink is not None and sink.get("id") == default_id,
            }
        )

    for obj in objects:
        if obj.get("type") != DEVICE:
            continue
        props = _props(obj)
        if props.get("media.class") != DEVICE_CLASS:
            continue
        params = _params(obj)
        routes = params.get("EnumRoute")
        if not isinstance(routes, list):
            continue
        profiles = params.get("EnumProfile")
        by_index = {}
        if isinstance(profiles, list):
            by_index = {entry.get("index"): entry for entry in profiles if isinstance(entry, dict)}
        live = params.get("Route")
        # A card lists every active route, one per direction: the output is
        # only the one whose name is an output port.
        live_names = (
            {entry.get("name") for entry in live if isinstance(entry, dict)} if isinstance(live, list) else set()
        )
        current = params.get("Profile")
        current_index = (
            current[0].get("index") if isinstance(current, list) and current and isinstance(current[0], dict) else None
        )
        card = str(props.get("api.alsa.card.name") or props.get("alsa.card_name") or "")
        outputs = [
            route
            for route in routes
            if isinstance(route, dict)
            and route.get("direction") == "Output"
            and route.get("available") != "no"
            and route.get("profiles")
        ]
        video = [route for route in outputs if _is_video(route)]
        # The live route is a copy with the current volume: match it by name.
        active = next((route for route in outputs if route.get("name") in live_names), None)
        form = _form(props, routes, active)
        if video:
            chosen = video
        else:
            # The port playing plus any other port the card confirms: a PC's
            # line out is a choice even while the card plays on S/PDIF. An
            # unconfirmed sibling is the same physical device (a headset's two
            # jacks), so it is not listed twice.
            chosen = [
                route
                for route in outputs
                if (active is not None and route.get("name") == active.get("name")) or route.get("available") == "yes"
            ]
        for route in chosen:
            index = _best_profile(route, by_index, current_index)
            if index is None:
                continue
            profile = by_index.get(index) or {}
            sink = by_card.get((card, _profile_suffix(str(profile.get("name") or ""))))
            add_route(obj, route, profile, index, sink, form)

    # Two monitors of the same model share a name: the port tells them apart.
    counts = {}
    for entry in entries:
        counts[entry["label"]] = counts.get(entry["label"], 0) + 1
    for entry in entries:
        if counts.get(entry["label"], 0) > 1 and entry["detail"]:
            entry["label"] = f"{entry['label']} · {entry['detail']}"

    # A sink the cards do not expose as a port (a virtual or combined one).
    for sink in sinks:
        if sink.get("id") in covered:
            continue
        entries.append(
            {
                "kind": "sink",
                "sink": sink.get("id"),
                "label": str(sink.get("nickname") or sink.get("description") or sink.get("name") or ""),
                "detail": str(sink.get("profile") or ""),
                "icon": "",
                "form": "",
                "active": sink.get("id") == default_id,
            }
        )
    return entries


def _stream(obj: dict, media_class: str = STREAM_CLASS) -> dict | None:
    if obj.get("type") != NODE:
        return None
    props = _props(obj)
    if props.get("media.class") != media_class:
        return None
    volume, muted = _volume_mute(obj)
    target_key = "source" if media_class == INPUT_STREAM_CLASS else "sink"
    return {
        "id": obj.get("id"),
        "serial": _serial(obj, props),
        "app": str(
            props.get("application.name") or props.get("application.process.binary") or props.get("node.name") or ""
        ),
        "name": str(props.get("media.name") or props.get("node.description") or props.get("node.name") or ""),
        "icon": str(props.get("application.icon-name") or props.get("application.icon_name") or ""),
        "volume": volume,
        "muted": muted,
        "corked": bool(props.get("pulse.corked", False)),
        target_key: None,
    }


def _metadata_name(value: object) -> str | None:
    """A metadata value as a node name; WirePlumber has used both shapes."""
    if isinstance(value, dict):
        value = value.get("name")
    if isinstance(value, str) and value.startswith("{"):
        try:
            parsed = json.loads(value)
        except ValueError:
            parsed = None
        if isinstance(parsed, dict):
            value = parsed.get("name")
    return value if isinstance(value, str) and value else None


def _default_names(objects: list[dict]) -> dict[str, str]:
    found: dict[str, str] = {}
    for obj in objects:
        if obj.get("type") != METADATA:
            continue
        props = obj.get("props")
        if not isinstance(props, dict) or props.get("metadata.name") != "default":
            continue
        for entry in obj.get("metadata") or []:
            if not isinstance(entry, dict) or entry.get("key") not in DEFAULT_KEYS:
                continue
            name = _metadata_name(entry.get("value"))
            if name and DEFAULT_KEYS[entry["key"]] not in found:
                found[DEFAULT_KEYS[entry["key"]]] = name
    return found


def _sink_targets(objects: list[dict], sinks: list[dict]) -> dict[int, int]:
    """Stream node id -> its sink's node id, from the link objects."""
    ids = {entry["id"] for entry in sinks}
    targets: dict[int, int] = {}
    for obj in objects:
        if obj.get("type") != LINK:
            continue
        info = obj.get("info")
        if not isinstance(info, dict):
            continue
        output, sink = info.get("output-node-id"), info.get("input-node-id")
        if isinstance(output, int) and isinstance(sink, int) and sink in ids:
            targets.setdefault(output, sink)
    return targets


def _source_targets(objects: list[dict], sources: list[dict]) -> dict[int, int]:
    """Input stream node id -> its source's node id, from the link objects."""
    ids = {entry["id"] for entry in sources}
    targets: dict[int, int] = {}
    for obj in objects:
        if obj.get("type") != LINK:
            continue
        info = obj.get("info")
        if not isinstance(info, dict):
            continue
        source, input_node = info.get("output-node-id"), info.get("input-node-id")
        if isinstance(source, int) and isinstance(input_node, int) and source in ids:
            targets.setdefault(input_node, source)
    return targets


def parse_dump(text: str) -> dict:
    """A `pw-dump` JSON document as the state the popup and the bar read.

    The shape is `defaultSink`, `defaultSource` (a device or null), the `sinks`
    and `sources` lists, the playback `streams`, the capture `inputStreams`,
    and `error` (null when the graph could be read). A malformed document raises
    ValueError.
    """
    try:
        data = json.loads(text)
    except ValueError as error:
        raise ValueError("pw-dump did not return JSON") from error
    if not isinstance(data, list):
        raise ValueError("pw-dump did not return a list")
    objects = [obj for obj in data if isinstance(obj, dict)]

    sinks = [entry for obj in objects if (entry := _device(obj, SINK_CLASS)) is not None]
    sources = [entry for obj in objects if (entry := _device(obj, SOURCE_CLASS)) is not None]
    targets = _sink_targets(objects, sinks)
    source_targets = _source_targets(objects, sources)
    streams = []
    input_streams = []
    for obj in objects:
        entry = _stream(obj)
        if entry is not None:
            entry["sink"] = targets.get(entry["id"])
            streams.append(entry)
            continue
        input_entry = _stream(obj, INPUT_STREAM_CLASS)
        if input_entry is not None:
            input_entry["source"] = source_targets.get(input_entry["id"])
            input_streams.append(input_entry)

    defaults = _default_names(objects)
    by_name = {entry["name"]: entry for entry in sinks}
    sources_by_name = {entry["name"]: entry for entry in sources}
    default_sink = by_name.get(defaults.get("sink") or defaults.get("configured") or "")
    default_source = sources_by_name.get(defaults.get("source") or "")
    return {
        "defaultSink": default_sink,
        "defaultSource": default_source,
        "sinks": sinks,
        "sources": sources,
        "streams": streams,
        "inputStreams": input_streams,
        "outputs": _outputs(objects, sinks, default_sink),
        "error": None,
    }


def _empty(error: str) -> dict:
    return {
        "defaultSink": None,
        "defaultSource": None,
        "sinks": [],
        "sources": [],
        "streams": [],
        "inputStreams": [],
        "outputs": [],
        "error": error,
    }


def state(run: Runner = run_text) -> dict:
    """The graph as one JSON-able document; a missing or failed `pw-dump` is an
    empty graph with the reason in `error`, never an exception."""
    text = run(["pw-dump"])
    if text is None:
        return _empty("pw-dump is not installed or did not answer (package pipewire)")
    try:
        return parse_dump(text)
    except ValueError as error:
        return _empty(str(error))


def _unsupported(action: str, program: str, package: str) -> dict:
    return {
        "ok": False,
        "action": action,
        "error": f"unsupported: {program} is not installed or did not answer (package {package})",
    }


def set_volume(value: float, *, target: str = DEFAULT_SINK, delta: bool = False, run: Runner = run_text) -> dict:
    """Set a node's volume on the 0-100 scale, absolutely or by a delta.

    An absolute value is clamped to 0-100; a delta keeps its sign and its
    magnitude is capped at 100. `wpctl --limit 1.0` also stops a delta from
    taking the result past full.
    """
    number = float(value)
    if delta:
        amount = clamp_percent(abs(number))
        argument = f"{amount}%{'+' if number >= 0 else '-'}"
    else:
        amount = clamp_percent(number)
        argument = f"{amount}%"
    command = ["wpctl", "set-volume", "--limit", "1.0", str(target), argument]
    if run(command) is None:
        return _unsupported("set-volume", "wpctl", "wireplumber")
    return {"ok": True, "action": "set-volume", "target": str(target), "value": amount}


def toggle_mute(*, target: str = DEFAULT_SINK, run: Runner = run_text) -> dict:
    """Toggle the mute of the default sink, the default source or an id."""
    command = ["wpctl", "set-mute", str(target), "toggle"]
    if run(command) is None:
        return _unsupported("set-mute", "wpctl", "wireplumber")
    return {"ok": True, "action": "set-mute", "target": str(target)}


def move_stream(stream: int, sink: str, *, run: Runner = run_text) -> dict:
    """Move a playback stream to a sink; `stream` is the stream's `serial`.

    `pactl` names a sink input by its object serial and a sink by its node
    name, which are the `serial` and `name` fields of the snapshot.
    """
    command = ["pactl", "move-sink-input", str(stream), str(sink)]
    if run(command) is None:
        return _unsupported("move-stream", "pactl", "libpulse")
    return {"ok": True, "action": "move-stream", "stream": stream, "sink": str(sink)}


def move_input_stream(stream: int, source: str, *, run: Runner = run_text) -> dict:
    """Move a recording stream to a source; `stream` is the stream's `serial`."""
    command = ["pactl", "move-source-output", str(stream), str(source)]
    if run(command) is None:
        return _unsupported("move-input-stream", "pactl", "libpulse")
    return {"ok": True, "action": "move-input-stream", "stream": stream, "source": str(source)}


def _sink_for_device(dump_text: str, device: int, suffix: str) -> str | None:
    """Return the sink `node.name` owned by `device` matching `suffix`, or None."""
    try:
        data = json.loads(dump_text)
    except ValueError:
        return None
    if not isinstance(data, list):
        return None
    target = int(device)
    fallback: str | None = None
    for obj in data:
        if not isinstance(obj, dict):
            continue
        props = _props(obj)
        device_id = props.get("device.id")
        if props.get("media.class") != SINK_CLASS or isinstance(device_id, bool) or device_id != target:
            continue
        node_name = str(props.get("node.name") or "")
        if node_name == suffix or node_name.endswith("." + suffix):
            return node_name
        if fallback is None and node_name.endswith(suffix):
            fallback = node_name
    return fallback


def set_output(device: int, profile: int, name: str, *, run: Runner = run_text) -> dict:
    """Switch a card's output port (`wpctl set-profile`) and make the sink it
    exposes the default one. `name` is the profile's name
    (`output:hdmi-stereo-extra1`); its suffix names the new sink."""
    if run(["wpctl", "set-profile", str(device), str(profile)]) is None:
        return _unsupported("set-output", "wpctl", "wireplumber")
    suffix = _profile_suffix(name)
    for _attempt in range(10):
        sink: str | None = None
        dump = run(["pw-dump"])
        valid_dump = False
        if dump is not None:
            try:
                valid_dump = isinstance(json.loads(dump), list)
            except ValueError:
                valid_dump = False
        if valid_dump and dump is not None:
            sink = _sink_for_device(dump, int(device), suffix)
        else:
            listing = run(["pactl", "list", "short", "sinks"]) or ""
            for line in listing.splitlines():
                fields = line.split("\t")
                if len(fields) >= 2 and fields[1].endswith(suffix):
                    sink = fields[1]
                    break
        if sink is not None:
            if run(["pactl", "set-default-sink", sink]) is None:
                return _unsupported("set-output", "pactl", "libpulse")
            return {"ok": True, "action": "set-output", "device": int(device), "profile": name, "sink": sink}
        time.sleep(0.1)
    return {
        "ok": False,
        "action": "set-output",
        "device": int(device),
        "profile": name,
        "error": "the new sink did not appear",
    }


def set_default(node: int, *, run: Runner = run_text) -> dict:
    """Make a sink or a source (its node `id`) the default device."""
    if run(["wpctl", "set-default", str(node)]) is None:
        return _unsupported("set-default", "wpctl", "wireplumber")
    return {"ok": True, "action": "set-default", "target": int(node)}


USAGE = (
    "usage: audio state | volume <sink|source|id> <0-100|+n|-n> | mute <sink|source|id>"
    " | default <id> | move <stream-serial> <sink-name>"
    " | move-input <stream-serial> <source-name>"
    " | output <device-id> <profile-index> <profile-name>"
)
TARGETS = {"sink": DEFAULT_SINK, "source": DEFAULT_SOURCE}


def _target(word: str) -> str | None:
    """`sink`, `source` or a node id; anything else is not a target."""
    return TARGETS.get(word) or (word if word.isdecimal() else None)


def _volume_command(args: list[str], run: Runner) -> dict | None:
    """`volume <target> <value>`: `+5` / `-5` are steps, a bare number is absolute."""
    target = _target(args[0])
    amount = args[1]
    if target is None or not re.fullmatch(r"[+-]?[0-9]+", amount):
        return None
    return set_volume(int(amount), target=target, delta=amount[0] in "+-", run=run)


def act(args: list[str], run: Runner = run_text) -> dict | None:
    """Run the action `args` names, or None when they are not one."""
    if len(args) == 3 and args[0] == "volume":
        return _volume_command(args[1:], run)
    if len(args) == 2 and args[0] == "mute" and (target := _target(args[1])) is not None:
        return toggle_mute(target=target, run=run)
    if len(args) == 2 and args[0] == "default" and args[1].isdecimal():
        return set_default(int(args[1]), run=run)
    if len(args) == 3 and args[0] == "move" and args[1].isdecimal() and args[2]:
        return move_stream(int(args[1]), args[2], run=run)
    if len(args) == 3 and args[0] == "move-input" and args[1].isdecimal() and args[2]:
        return move_input_stream(int(args[1]), args[2], run=run)
    if len(args) == 4 and args[0] == "output" and args[1].isdecimal() and args[2].isdecimal() and args[3]:
        return set_output(int(args[1]), int(args[2]), args[3], run=run)
    return None


def main(argv: list[str] | None = None, run: Runner = run_text) -> int:
    args = list(sys.argv[1:] if argv is None else argv)
    if args == ["state"]:
        data = state(run)
        if data["error"] is not None:
            print(f"audio: {data['error']}", file=sys.stderr)
            return 1
        print(json.dumps(data, separators=(",", ":")))
        return 0
    result = act(args, run)
    if result is None:
        print(USAGE, file=sys.stderr)
        return 2
    print(json.dumps(result, separators=(",", ":")))
    return 0 if result["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
