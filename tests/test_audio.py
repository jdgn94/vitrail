"""Audio: PipeWire's graph as one snapshot, and the actions that change it."""

from __future__ import annotations

import contextlib
import io
import json
import unittest

from vitrail import audio

ANALOG = "alsa_output.pci-0000_0d_00.6.analog-stereo"
USB_SINK = "alsa_output.usb-HyperX.analog-stereo"
ANALOG_IN = "alsa_input.pci-0000_0d_00.6.analog-stereo"
USB_IN = "alsa_input.usb-HyperX.analog-stereo"


def node(
    node_id: int,
    serial: int,
    media_class: str,
    name: str,
    description: str,
    volumes: list[float],
    mute: bool = False,
    **props: object,
) -> dict:
    """One `PipeWire:Interface:Node` as `pw-dump` prints it, minus what we ignore."""
    return {
        "id": node_id,
        "type": "PipeWire:Interface:Node",
        "info": {
            "state": "suspended",
            "props": {
                "media.class": media_class,
                "node.name": name,
                "node.description": description,
                "object.serial": serial,
                **props,
            },
            "params": {"Props": [{"volume": 1.0, "mute": mute, "channelVolumes": volumes}]},
        },
    }


def link(link_id: int, output: int, sink: int) -> dict:
    """One `PipeWire:Interface:Link` from a stream's output to a sink's input."""
    return {
        "id": link_id,
        "type": "PipeWire:Interface:Link",
        "info": {
            "output-node-id": output,
            "input-node-id": sink,
            "props": {"link.output.node": output, "link.input.node": sink},
        },
    }


def device(
    device_id: int,
    card: str,
    product: str,
    routes: list[tuple[str, str, str, int]],
    input_port: str = "",
    port_type: str = "hdmi",
    unknown: tuple[str, ...] = (),
) -> dict:
    """One `PipeWire:Interface:Device` (a card) with its output ports.

    `routes` is (port name, description, profile name, profile index) per
    available output port. `input_port` adds the card's microphone route, live
    first as WirePlumber lists it (a card's `Route` holds one per direction).
    """
    profiles = [
        {"index": index, "name": name, "description": name, "available": "yes", "classes": []}
        for _, _, name, index in routes
    ]
    enum = []
    live = []
    if input_port:
        info = [
            8,
            "port.type",
            "headset",
            "device.icon_name",
            "audio-input-microphone",
            "device.product.name",
            product,
            "card.profile.port",
            "9",
        ]
        entry = {
            "index": 99,
            "direction": "Input",
            "name": input_port,
            "description": "Headset Microphone",
            "priority": 9000,
            "available": "unknown",
            "info": info,
            "profiles": [],
            "devices": [],
        }
        enum.append(entry)
        live.append(entry)
    for at, (port, description, name, index) in enumerate(routes):
        info = [
            8,
            "port.type",
            port_type,
            "device.icon_name",
            "video-display",
            "device.product.name",
            product,
            "card.profile.port",
            str(at),
        ]
        entry = {
            "index": at,
            "direction": "Output",
            "name": port,
            "description": description,
            "priority": 5900 - at,
            "available": "unknown" if port in unknown else "yes",
            "info": info,
            "profiles": [index],
            "devices": [at + 1],
        }
        enum.append(entry)
        if at == 0:
            live.append(entry)
    return {
        "id": device_id,
        "type": "PipeWire:Interface:Device",
        "info": {
            "props": {"media.class": "Audio/Device", "api.alsa.card.name": card, "device.description": product},
            "params": {"EnumProfile": profiles, "Profile": profiles[:1], "EnumRoute": enum, "Route": live},
        },
    }


DUMP = [
    node(
        34,
        58,
        "Audio/Sink",
        ANALOG,
        "Ryzen HD Audio Controller Analog Stereo",
        [0.125, 0.125],
        **{
            "node.nick": "ALC897 Analog",
            "device.profile.name": "analog-stereo",
            "api.alsa.card.name": "HD-Audio Generic",
        },
    ),
    node(
        45,
        60,
        "Audio/Sink",
        USB_SINK,
        "HyperX Virtual Surround Sound Analog Stereo",
        [0.015625, 0.015625],
        mute=True,
        **{
            "node.nick": "HyperX Virtual Surround Sound",
            "device.profile.name": "analog-stereo",
            "api.alsa.card.name": "HyperX",
        },
    ),
    node(46, 59, "Audio/Source", ANALOG_IN, "Ryzen HD Audio Controller Analog Stereo", [1.0, 1.0]),
    node(44, 61, "Audio/Source", USB_IN, "HyperX Virtual Surround Sound Analog Stereo", [1.0, 1.0]),
    node(
        79,
        299,
        "Stream/Output/Audio",
        "spotify",
        "Spotify",
        [1.0, 1.0],
        **{"application.name": "Spotify", "media.name": "Spotify", "pulse.corked": True},
    ),
    node(
        83,
        407,
        "Stream/Output/Audio",
        "Firefox",
        "Firefox",
        [0.512, 0.512],
        **{
            "application.name": "Firefox",
            "application.process.binary": "firefox",
            "application.icon-name": "firefox",
            "media.name": "09-ATaleoftheSecretSaint",
        },
    ),
    node(
        90,
        450,
        "Stream/Output/Audio",
        "orphan",
        "Orphan",
        [1.0, 1.0],
        **{"application.name": "Orphan", "media.name": "Nothing"},
    ),
    node(
        91,
        451,
        "Stream/Input/Audio",
        "capture",
        "Capture",
        [1.0, 1.0],
        **{"application.name": "Recorder", "media.name": "Microphone"},
    ),
    device(
        51,
        "HDA ATI HDMI",
        "MSI MAG 275QF",
        [
            ("hdmi-output-0", "HDMI / DisplayPort", "output:hdmi-stereo", 1),
            ("hdmi-output-1", "HDMI / DisplayPort 2", "output:hdmi-stereo-extra1", 2),
        ],
    ),
    link(80, 79, 34),
    link(81, 79, 34),
    link(88, 83, 34),
    link(89, 90, 999),
    link(92, 44, 91),
    {
        "id": 40,
        "type": "PipeWire:Interface:Metadata",
        "props": {"metadata.name": "default"},
        "metadata": [
            {"key": "default.configured.audio.sink", "value": {"name": USB_SINK}},
            {"key": "default.audio.sink", "value": {"name": ANALOG}},
            {"key": "default.audio.source", "value": {"name": USB_IN}},
        ],
    },
    {
        "id": 41,
        "type": "PipeWire:Interface:Metadata",
        "props": {"metadata.name": "settings"},
        "metadata": [{"key": "clock.rate", "value": 48000}],
    },
]

DUMP_TEXT = json.dumps(DUMP)


class Recorder:
    """A fake runner: records the command and answers with a canned stdout."""

    def __init__(self, answer: str | None = "") -> None:
        self.answer = answer
        self.calls: list[list[str]] = []

    def __call__(self, cmd: list[str]) -> str | None:
        self.calls.append(cmd)
        return self.answer


class WpctlTextTests(unittest.TestCase):
    def test_a_default_volume_is_a_percentage(self) -> None:
        self.assertEqual(audio.parse_get_volume("Volume: 0.50\n"), {"volume": 50, "muted": False})
        self.assertEqual(audio.parse_get_volume("Volume: 1.00\n"), {"volume": 100, "muted": False})

    def test_the_muted_suffix_sets_the_flag(self) -> None:
        self.assertEqual(audio.parse_get_volume("Volume: 0.50 [MUTED]\n"), {"volume": 50, "muted": True})
        self.assertEqual(audio.parse_get_volume("Volume: 0.07 [muted]\n"), {"volume": 7, "muted": True})

    def test_an_unknown_reading_has_no_volume(self) -> None:
        self.assertEqual(audio.parse_get_volume(""), {"volume": None, "muted": False})
        self.assertEqual(audio.parse_get_volume("no sink\n"), {"volume": None, "muted": False})


class LevelTests(unittest.TestCase):
    def test_pipewires_cubic_level_reads_like_the_osd(self) -> None:
        self.assertEqual(audio.level_percent(0.125), 50)
        self.assertEqual(audio.level_percent(0.015625), 25)
        self.assertEqual(audio.level_percent(0.512), 80)
        self.assertEqual(audio.level_percent(1.0), 100)
        self.assertEqual(audio.level_percent(0.0), 0)

    def test_a_level_above_full_is_clamped(self) -> None:
        self.assertEqual(audio.level_percent(8.0), 100)

    def test_percentages_stay_on_the_scale(self) -> None:
        self.assertEqual(audio.clamp_percent(150), 100)
        self.assertEqual(audio.clamp_percent(-5), 0)
        self.assertEqual(audio.clamp_percent(49.5), 50)


class SnapshotTests(unittest.TestCase):
    def setUp(self) -> None:
        self.data = audio.parse_dump(DUMP_TEXT)
        self.sinks = {entry["name"]: entry for entry in self.data["sinks"]}
        self.sources = {entry["name"]: entry for entry in self.data["sources"]}
        self.streams = {entry["app"]: entry for entry in self.data["streams"]}

    def test_the_default_sink_and_source_are_metadata(self) -> None:
        self.assertEqual(self.data["defaultSink"], self.sinks[ANALOG])
        self.assertEqual(self.data["defaultSource"], self.sources[USB_IN])
        self.assertEqual(self.data["defaultSink"]["id"], 34)
        self.assertEqual(self.data["defaultSink"]["volume"], 50)

    def test_every_sink_and_source_has_the_same_fields(self) -> None:
        self.assertEqual(
            self.data["sinks"],
            [
                {
                    "id": 34,
                    "serial": 58,
                    "name": ANALOG,
                    "description": "Ryzen HD Audio Controller Analog Stereo",
                    "nickname": "ALC897 Analog",
                    "profile": "analog-stereo",
                    "card": "HD-Audio Generic",
                    "volume": 50,
                    "muted": False,
                },
                {
                    "id": 45,
                    "serial": 60,
                    "name": USB_SINK,
                    "description": "HyperX Virtual Surround Sound Analog Stereo",
                    "nickname": "HyperX Virtual Surround Sound",
                    "profile": "analog-stereo",
                    "card": "HyperX",
                    "volume": 25,
                    "muted": True,
                },
            ],
        )
        self.assertEqual([entry["name"] for entry in self.data["sources"]], [ANALOG_IN, USB_IN])
        self.assertEqual(self.data["sources"][0]["volume"], 100)

    def test_a_stream_carries_its_app_track_icon_and_state(self) -> None:
        self.assertEqual(
            self.streams["Spotify"],
            {
                "id": 79,
                "serial": 299,
                "app": "Spotify",
                "name": "Spotify",
                "icon": "",
                "volume": 100,
                "muted": False,
                "corked": True,
                "sink": 34,
            },
        )
        self.assertEqual(self.streams["Firefox"]["icon"], "firefox")
        self.assertEqual(self.streams["Firefox"]["volume"], 80)
        self.assertEqual(self.streams["Firefox"]["name"], "09-ATaleoftheSecretSaint")

    def test_streams_group_their_links_onto_one_sink(self) -> None:
        self.assertEqual([entry["id"] for entry in self.data["streams"]], [79, 83, 90])
        self.assertEqual(self.streams["Spotify"]["sink"], 34)
        self.assertIsNone(self.streams["Orphan"]["sink"])

    def test_capture_streams_are_not_playback_streams(self) -> None:
        self.assertNotIn("Recorder", self.streams)
        self.assertEqual(len(self.data["streams"]), 3)

    def test_input_streams_are_extracted_and_linked_to_their_source(self) -> None:
        self.assertEqual(
            self.data["inputStreams"],
            [
                {
                    "id": 91,
                    "serial": 451,
                    "app": "Recorder",
                    "name": "Microphone",
                    "icon": "",
                    "volume": 100,
                    "muted": False,
                    "corked": False,
                    "source": 44,
                }
            ],
        )

    def test_unlinked_input_stream_has_none_source(self) -> None:
        objects = [entry for entry in DUMP if entry.get("id") != 92]
        data = audio.parse_dump(json.dumps(objects))
        self.assertEqual(len(data["inputStreams"]), 1)
        self.assertIsNone(data["inputStreams"][0]["source"])

    def test_a_dump_without_metadata_has_no_defaults(self) -> None:
        objects = [entry for entry in DUMP if entry["type"] != "PipeWire:Interface:Metadata"]
        data = audio.parse_dump(json.dumps(objects))
        self.assertIsNone(data["defaultSink"])
        self.assertIsNone(data["defaultSource"])

    def test_the_configured_sink_is_the_fallback(self) -> None:
        metadata = next(entry for entry in DUMP if entry.get("id") == 40)
        only_configured = [entry for entry in DUMP if entry is not metadata] + [
            {
                "id": 40,
                "type": "PipeWire:Interface:Metadata",
                "props": {"metadata.name": "default"},
                "metadata": [{"key": "default.configured.audio.sink", "value": {"name": USB_SINK}}],
            }
        ]
        data = audio.parse_dump(json.dumps(only_configured))
        self.assertEqual(data["defaultSink"]["name"], USB_SINK)

    def test_a_metadata_value_stored_as_json_still_names_the_node(self) -> None:
        text = DUMP_TEXT.replace(json.dumps({"name": ANALOG}), json.dumps(json.dumps({"name": ANALOG})))
        self.assertEqual(audio.parse_dump(text)["defaultSink"]["name"], ANALOG)

    def test_the_document_has_exactly_the_documented_shape(self) -> None:
        self.assertEqual(
            set(self.data),
            {"defaultSink", "defaultSource", "sinks", "sources", "streams", "inputStreams", "outputs", "error"},
        )
        self.assertIsNone(self.data["error"])
        json.dumps(self.data)


class OutputTests(unittest.TestCase):
    def setUp(self) -> None:
        self.data = audio.parse_dump(json.dumps(DUMP))

    def test_the_two_monitor_ports_are_two_outputs(self) -> None:
        # The card exposes one sink per port; the popup lists the ports, so
        # the second monitor is a choice of its own.
        routes = [entry for entry in self.data["outputs"] if entry["kind"] == "route"]
        self.assertEqual(
            [entry["profileName"] for entry in routes], ["output:hdmi-stereo", "output:hdmi-stereo-extra1"]
        )
        self.assertEqual(len({entry["label"] for entry in routes}), 2, "the two monitors need different names")
        self.assertFalse(any(entry["active"] for entry in routes), "the card is not the default output")

    def test_a_sink_no_card_port_exposes_is_still_a_choice(self) -> None:
        sinks = [entry for entry in self.data["outputs"] if entry["kind"] == "sink"]
        self.assertEqual([entry["sink"] for entry in sinks], [34, 45])
        self.assertTrue(sinks[0]["active"], "the default sink is marked")

    def test_a_card_on_spdif_still_offers_its_line_out(self) -> None:
        # A built-in card playing on S/PDIF still has its analog line out: one
        # physical output per row, so both are offered.
        card = device(
            53,
            "Built-in Audio",
            "Built-in Audio",
            [
                ("iec958-stereo-output", "Digital Output (S/PDIF)", "output:iec958-stereo", 4),
                ("analog-output-lineout", "Line Out", "output:analog-stereo", 2),
            ],
            port_type="analog",
            unknown=("iec958-stereo-output",),
        )
        data = audio.parse_dump(json.dumps(DUMP + [card]))
        routes = [entry for entry in data["outputs"] if entry["kind"] == "route" and entry["device"] == 53]
        self.assertEqual([entry["profileName"] for entry in routes], ["output:iec958-stereo", "output:analog-stereo"])
        self.assertEqual(routes[1]["label"], "Built-in Audio · Line Out")

    def test_a_headset_lists_one_output_and_keeps_its_microphone(self) -> None:
        # A card's live routes hold one per direction, the microphone first.
        # The output is still the port it plays on: one row, headphones, and
        # no bare sink row beside it. Its unconfirmed S/PDIF sibling is the
        # same headset, so it is not a second choice.
        card = device(
            52,
            "HyperX",
            "HyperX Virtual Surround Sound",
            [
                ("analog-output", "Analog Output", "output:analog-stereo", 3),
                ("iec958-stereo-output", "Digital Output (S/PDIF)", "output:iec958-stereo", 6),
            ],
            input_port="analog-input-headset-mic",
            port_type="analog",
            unknown=("iec958-stereo-output",),
        )
        sink = node(
            58,
            58,
            "Audio/Sink",
            USB_SINK,
            "HyperX Virtual Surround Sound Analog Stereo",
            [0.25, 0.25],
            **{
                "node.nick": "HyperX Virtual Surround Sound",
                "device.profile.name": "analog-stereo",
                "api.alsa.card.name": "HyperX",
            },
        )
        data = audio.parse_dump(json.dumps(DUMP + [card, sink]))
        routes = [entry for entry in data["outputs"] if entry["kind"] == "route" and entry["device"] == 52]
        self.assertEqual(len(routes), 1, "one physical device, one row")
        self.assertEqual(routes[0]["form"], "headphones")
        self.assertEqual(routes[0]["sink"], 58)
        self.assertFalse(
            any(entry["kind"] == "sink" and entry["sink"] == 58 for entry in data["outputs"]),
            "the port covers the sink",
        )

    def test_switching_a_port_sets_the_profile_and_the_default_sink(self) -> None:
        answers = {
            ("wpctl", "set-profile", "51", "2"): "",
            ("pactl", "list", "short", "sinks"): (
                "57\talsa_output.pci-0000_03_00.1.hdmi-stereo\tPipeWire\tfloat32le 2ch 48000Hz\tSUSPENDED\n"
                "58\talsa_output.pci-0000_03_00.1.hdmi-stereo-extra1\tPipeWire\tfloat32le 2ch 48000Hz\tSUSPENDED\n"
            ),
            ("pactl", "set-default-sink", "alsa_output.pci-0000_03_00.1.hdmi-stereo-extra1"): "",
        }
        calls = []

        def run(cmd: list[str]) -> str | None:
            calls.append(cmd)
            return answers.get(tuple(cmd), "")

        result = audio.set_output(51, 2, "output:hdmi-stereo-extra1", run=run)
        self.assertTrue(result["ok"], result)
        self.assertEqual(result["sink"], "alsa_output.pci-0000_03_00.1.hdmi-stereo-extra1")
        self.assertEqual(calls[0], ["wpctl", "set-profile", "51", "2"])
        self.assertEqual(calls[-1], ["pactl", "set-default-sink", "alsa_output.pci-0000_03_00.1.hdmi-stereo-extra1"])

    def test_switching_port_matches_the_cards_own_sink_when_two_cards_share_a_profile_suffix(self) -> None:
        hyperx = "alsa_output.usb-HP__Inc_HyperX_Virtual_Surround_Sound_00000000-00.analog-stereo"
        alc897 = "alsa_output.pci-0000_0d_00.6.analog-stereo"
        dump = json.dumps(
            [
                node(57, 57, "Audio/Sink", hyperx, "HyperX", [1.0, 1.0], **{"device.id": 51}),
                node(45, 45, "Audio/Sink", alc897, "ALC897 Analog", [1.0, 1.0], **{"device.id": 53}),
            ]
        )
        answers = {
            ("wpctl", "set-profile", "53", "1"): "",
            ("pw-dump",): dump,
            ("pactl", "list", "short", "sinks"): (
                f"57\t{hyperx}\tPipeWire\tfloat32le 2ch 48000Hz\tSUSPENDED\n"
                f"45\t{alc897}\tPipeWire\tfloat32le 2ch 48000Hz\tSUSPENDED\n"
            ),
            ("pactl", "set-default-sink", alc897): "",
        }
        calls = []

        def run(cmd: list[str]) -> str | None:
            calls.append(cmd)
            return answers.get(tuple(cmd), "")

        result = audio.set_output(53, 1, "output:analog-stereo+input:analog-stereo", run=run)
        self.assertTrue(result["ok"], result)
        self.assertEqual(result["sink"], alc897)
        self.assertIn(["pactl", "set-default-sink", alc897], calls)

    def test_choosing_an_output_keeps_the_cards_input(self) -> None:
        # A card with a microphone offers duplex profiles; the output-only one
        # would take the microphone away, so the duplex one is chosen.
        by_index = {
            3: {
                "index": 3,
                "name": "output:analog-stereo",
                "classes": [1, ["Audio/Sink", 1, "card.profile.devices", [4]]],
            },
            1: {
                "index": 1,
                "name": "output:analog-stereo+input:analog-stereo",
                "classes": [
                    2,
                    ["Audio/Source", 1, "card.profile.devices", [0]],
                    ["Audio/Sink", 1, "card.profile.devices", [4]],
                ],
            },
        }
        route = {"name": "analog-output", "profiles": [3, 1]}
        self.assertEqual(audio._best_profile(route, by_index, 3), 1)
        self.assertEqual(audio._profile_suffix("output:analog-stereo+input:analog-stereo"), "analog-stereo")

    def test_an_output_only_card_keeps_its_output_profile(self) -> None:
        by_index = {
            1: {
                "index": 1,
                "name": "output:hdmi-stereo",
                "classes": [1, ["Audio/Sink", 1, "card.profile.devices", [4]]],
            },
            2: {
                "index": 2,
                "name": "output:hdmi-stereo-extra1",
                "classes": [1, ["Audio/Sink", 1, "card.profile.devices", [5]]],
            },
        }
        route = {"name": "hdmi-output-1", "profiles": [2]}
        self.assertEqual(audio._best_profile(route, by_index, 1), 2)

    def test_the_output_action_is_wired(self) -> None:
        result = audio.act(
            ["output", "51", "2", "output:hdmi-stereo-extra1"],
            run=Recorder("1\talsa_output.x.hdmi-stereo-extra1\tPipeWire\n"),
        )
        self.assertEqual(result["action"], "set-output")
        self.assertIsNone(audio.act(["output", "51", "x", "p"], run=Recorder("")))


class ActionTests(unittest.TestCase):
    def test_an_absolute_volume_is_clamped_and_sent_as_a_percentage(self) -> None:
        run = Recorder()
        self.assertTrue(audio.set_volume(150, target="34", run=run)["ok"])
        audio.set_volume(-4, run=run)
        audio.set_volume(65, run=run)
        self.assertEqual(
            run.calls,
            [
                ["wpctl", "set-volume", "--limit", "1.0", "34", "100%"],
                ["wpctl", "set-volume", "--limit", "1.0", audio.DEFAULT_SINK, "0%"],
                ["wpctl", "set-volume", "--limit", "1.0", audio.DEFAULT_SINK, "65%"],
            ],
        )

    def test_a_delta_keeps_its_direction(self) -> None:
        run = Recorder()
        audio.set_volume(10, delta=True, run=run)
        audio.set_volume(-10, delta=True, run=run)
        audio.set_volume(-150, delta=True, run=run)
        self.assertEqual([call[-1] for call in run.calls], ["10%+", "10%-", "100%-"])

    def test_mute_toggles_the_default_sink_source_or_an_id(self) -> None:
        run = Recorder()
        audio.toggle_mute(run=run)
        audio.toggle_mute(target=audio.DEFAULT_SOURCE, run=run)
        audio.toggle_mute(target=45, run=run)
        self.assertEqual(
            run.calls,
            [
                ["wpctl", "set-mute", audio.DEFAULT_SINK, "toggle"],
                ["wpctl", "set-mute", audio.DEFAULT_SOURCE, "toggle"],
                ["wpctl", "set-mute", "45", "toggle"],
            ],
        )

    def test_a_stream_moves_with_pactl(self) -> None:
        run = Recorder()
        result = audio.move_stream(299, USB_SINK, run=run)
        self.assertTrue(result["ok"])
        self.assertEqual(run.calls, [["pactl", "move-sink-input", "299", USB_SINK]])

    def test_an_input_stream_moves_with_pactl(self) -> None:
        run = Recorder()
        result = audio.move_input_stream(210, ANALOG_IN, run=run)
        self.assertTrue(result["ok"])
        self.assertEqual(result, {"ok": True, "action": "move-input-stream", "stream": 210, "source": ANALOG_IN})
        self.assertEqual(run.calls, [["pactl", "move-source-output", "210", ANALOG_IN]])

    def test_an_action_whose_program_is_missing_is_unsupported(self) -> None:
        missing = Recorder(None)
        actions = [
            (audio.set_volume(50, run=missing), "wpctl"),
            (audio.toggle_mute(run=missing), "wpctl"),
            (audio.move_stream(299, USB_SINK, run=missing), "pactl"),
            (audio.move_input_stream(210, ANALOG_IN, run=missing), "pactl"),
        ]
        for result, program in actions:
            with self.subTest(program=program):
                self.assertFalse(result["ok"])
                self.assertIn("unsupported", result["error"])
                self.assertIn(program, result["error"])


class StateTests(unittest.TestCase):
    def test_the_snapshot_comes_from_pw_dump(self) -> None:
        run = Recorder(DUMP_TEXT)
        data = audio.state(run)
        self.assertEqual(run.calls, [["pw-dump"]])
        self.assertEqual(data["defaultSink"]["name"], ANALOG)
        self.assertIsNone(data["error"])

    def test_a_missing_pw_dump_is_one_clear_error_with_the_empty_shape(self) -> None:
        data = audio.state(Recorder(None))
        self.assertIn("pw-dump", data["error"])
        self.assertEqual(
            (data["defaultSink"], data["sinks"], data["streams"], data["inputStreams"]), (None, [], [], [])
        )

    def test_a_dump_that_is_not_json_is_an_error_not_a_traceback(self) -> None:
        data = audio.state(Recorder("not json"))
        self.assertIn("JSON", data["error"])
        self.assertEqual(data["sources"], [])


class MainTests(unittest.TestCase):
    def test_state_prints_the_json(self) -> None:
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            self.assertEqual(audio.main(["state"], run=Recorder(DUMP_TEXT)), 0)
        self.assertEqual(json.loads(out.getvalue())["defaultSink"]["name"], ANALOG)

    def test_a_missing_program_exits_non_zero_with_one_line_on_stderr(self) -> None:
        out, errors = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(errors):
            self.assertEqual(audio.main(["state"], run=Recorder(None)), 1)
        self.assertEqual(out.getvalue(), "")
        lines = errors.getvalue().strip().splitlines()
        self.assertEqual(len(lines), 1)
        self.assertIn("pw-dump", lines[0])

    def test_an_unknown_action_prints_the_usage(self) -> None:
        errors = io.StringIO()
        with contextlib.redirect_stderr(errors):
            self.assertEqual(audio.main(["now"], run=Recorder(DUMP_TEXT)), 2)
        self.assertIn("usage: audio state", errors.getvalue())

    def run_action(self, args: list[str], run: Recorder) -> tuple[int, dict | None]:
        out = io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(io.StringIO()):
            code = audio.main(args, run=run)
        return code, json.loads(out.getvalue()) if out.getvalue() else None

    def test_a_volume_step_is_one_wpctl_call(self) -> None:
        run = Recorder("")
        code, result = self.run_action(["volume", "sink", "-5"], run)
        self.assertEqual(code, 0)
        self.assertEqual(run.calls, [["wpctl", "set-volume", "--limit", "1.0", "@DEFAULT_AUDIO_SINK@", "5%-"]])
        self.assertTrue(result["ok"])

    def test_an_absolute_volume_goes_to_a_node_id(self) -> None:
        run = Recorder("")
        self.assertEqual(self.run_action(["volume", "57", "40"], run)[0], 0)
        self.assertEqual(run.calls, [["wpctl", "set-volume", "--limit", "1.0", "57", "40%"]])

    def test_mute_and_default_and_move(self) -> None:
        run = Recorder("")
        self.assertEqual(self.run_action(["mute", "source"], run)[0], 0)
        self.assertEqual(self.run_action(["default", "52"], run)[0], 0)
        self.assertEqual(self.run_action(["move", "91", USB_SINK], run)[0], 0)
        self.assertEqual(self.run_action(["move-input", "210", ANALOG_IN], run)[0], 0)
        self.assertEqual(
            run.calls,
            [
                ["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"],
                ["wpctl", "set-default", "52"],
                ["pactl", "move-sink-input", "91", USB_SINK],
                ["pactl", "move-source-output", "210", ANALOG_IN],
            ],
        )

    def test_an_action_that_cannot_run_exits_one_and_says_why(self) -> None:
        code, result = self.run_action(["default", "52"], Recorder(None))
        self.assertEqual(code, 1)
        self.assertFalse(result["ok"])
        self.assertIn("wpctl", result["error"])

    def test_a_bad_target_or_value_runs_nothing(self) -> None:
        run = Recorder("")
        for args in (
            ["volume", "sink; reboot", "5"],
            ["volume", "sink", "loud"],
            ["mute", "everything"],
            ["default", "sink"],
            ["move", "x", USB_SINK],
            ["move-input", "x", ANALOG_IN],
            ["volume", "sink"],
        ):
            with self.subTest(args=args):
                self.assertEqual(self.run_action(args, run)[0], 2)
        self.assertEqual(run.calls, [])


if __name__ == "__main__":
    unittest.main()
