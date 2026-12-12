"""Torrents read from the clients' own local state.

qBittorrent 5 writes torrents with their final names (and preallocated), so the
file watcher cannot see them. Its `BT_backup` keeps one fastresume (save path
and the piece bitfield) and one .torrent (file list and piece length) per
torrent; together they say exactly how much is downloaded and uploaded.
"""

from __future__ import annotations

import tempfile
import unittest
from pathlib import Path

from vitrail import downloads, torrents


def bencode(value) -> bytes:
    if isinstance(value, bool):
        value = int(value)
    if isinstance(value, int):
        return b"i" + str(value).encode() + b"e"
    if isinstance(value, bytes):
        return str(len(value)).encode() + b":" + value
    if isinstance(value, str):
        return bencode(value.encode("utf-8"))
    if isinstance(value, list):
        return b"l" + b"".join(bencode(item) for item in value) + b"e"
    if isinstance(value, dict):
        pairs = sorted(value.items(), key=lambda pair: pair[0])
        return b"d" + b"".join(bencode(key) + bencode(item) for key, item in pairs) + b"e"
    raise TypeError(value)


def pieces_for(completed) -> bytes:
    bits = bytearray((len(completed) + 7) // 8)
    for index, done in enumerate(completed):
        if done:
            bits[index // 8] |= 0x80 >> (index % 8)
    return bytes(bits)


class Folder(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.home = self.root / "home"
        self.save = self.root / "Torrents"
        self.save.mkdir()
        self.roots = torrents.Roots(
            config=self.root / "config",
            data=self.home / ".local" / "share",
            home=self.home,
        )
        self.backup = self.roots.data / "qBittorrent" / "BT_backup"
        self.backup.mkdir(parents=True)

    def add_torrent(
        self,
        stem: str = "abc",
        name: str = "Big Pack",
        files=((4, ("a.bin",)), (4, ("sub", "b.bin"))),
        piece_length: int = 4,
        completed=(True, False),
        save: Path | None = None,
        paused: int = 0,
        seed_status: int = 0,
        uploaded: int = 0,
        downloaded: int = 0,
        seeding_time: int = 0,
    ) -> Path:
        info = {
            b"name": name.encode("utf-8"),
            b"piece length": piece_length,
            b"files": [{b"length": length, b"path": [part.encode("utf-8") for part in path]} for length, path in files],
        }
        (self.backup / f"{stem}.torrent").write_bytes(bencode({b"info": info}))
        bits = pieces_for(completed)
        resume = {
            b"save_path": str(save or self.save).encode("utf-8"),
            b"pieces": bits,
            b"paused": paused,
            b"qBt-seedStatus": seed_status,
            b"total_uploaded": uploaded,
            b"total_downloaded": downloaded,
            b"seeding_time": seeding_time,
        }
        path = self.backup / f"{stem}.fastresume"
        path.write_bytes(bencode(resume))
        return path

    def add_deluge(
        self,
        stem: str = "abc",
        name: str = "Big Pack",
        files=((4, ("a.bin",)), (4, ("sub", "b.bin"))),
        piece_length: int = 4,
        completed=(True, False),
        save: Path | None = None,
        paused: int = 0,
        uploaded: int = 0,
        downloaded: int = 0,
    ) -> Path:
        state = self.roots.config / "deluge" / "state"
        state.mkdir(parents=True, exist_ok=True)
        info = {
            b"name": name.encode("utf-8"),
            b"piece length": piece_length,
            b"files": [{b"length": length, b"path": [part.encode("utf-8") for part in path]} for length, path in files],
        }
        (state / f"{stem}.torrent").write_bytes(bencode({b"info": info}))
        resume = {
            b"save_path": str(save or self.save).encode("utf-8"),
            b"pieces": pieces_for(completed),
            b"paused": paused,
            b"total_uploaded": uploaded,
            b"total_downloaded": downloaded,
        }
        path = state / "torrents.fastresume"
        resumes = torrents.bdecode(path.read_bytes()) if path.exists() else {}
        resumes[stem.encode("utf-8")] = resume
        path.write_bytes(bencode(resumes))
        return state / f"{stem}.torrent"

    def add_transmission(
        self,
        stem: str = "abc",
        name: str = "Big Pack",
        files=((4, ("a.bin",)), (4, ("b.bin",))),
        piece_length: int = 4,
        complete: bool = True,
        pieces: bytes | None = None,
        save: Path | None = None,
        paused: int = 0,
        uploaded: int = 0,
        downloaded: int = 0,
        seeding_time: int = 3_600,
    ) -> tuple[Path, Path]:
        base = self.roots.config / "transmission"
        (base / "torrents").mkdir(parents=True, exist_ok=True)
        (base / "resume").mkdir(parents=True, exist_ok=True)
        info = {
            b"name": name.encode("utf-8"),
            b"piece length": piece_length,
            b"files": [{b"length": length, b"path": [part.encode("utf-8") for part in path]} for length, path in files],
        }
        torrent_file = base / "torrents" / f"{stem}.torrent"
        torrent_file.write_bytes(bencode({b"info": info}))
        bitfield = pieces if pieces is not None else (b"all" if complete else b"none")
        resume = {
            b"destination": str(save or self.save).encode("utf-8"),
            b"name": name.encode("utf-8"),
            b"uploaded": uploaded,
            b"downloaded": downloaded,
            b"paused": paused,
            b"seeding_time_seconds": seeding_time,
            b"progress": {b"pieces": bitfield},
        }
        resume_file = base / "resume" / f"{stem}.resume"
        resume_file.write_bytes(bencode(resume))
        return torrent_file, resume_file


class EntryTests(Folder):
    def test_an_incomplete_torrent_is_one_entry_with_its_progress(self) -> None:
        resume = self.add_torrent()
        entry = torrents.entries(self.roots)[0]
        self.assertEqual(entry["name"], "Big Pack")
        self.assertEqual(entry["path"], str(resume))
        self.assertEqual(entry["folder"], str(self.save))
        self.assertEqual(entry["final"], str(self.save / "Big Pack"))
        self.assertEqual((entry["size"], entry["total"]), (4, 8))
        self.assertEqual(entry["percent"], 50)
        self.assertEqual(entry["app"], "qBittorrent")
        self.assertEqual(entry["icon"], "qbittorrent")
        self.assertTrue(entry["torrent"])
        self.assertEqual(entry["state"], "live")
        self.assertEqual((entry["direction"], entry["uploaded"], entry["ratio"]), ("down", 0, 0.0))

    def test_a_complete_torrent_without_seeding_status_is_not_listed(self) -> None:
        self.add_torrent(completed=(True, True))
        self.assertEqual(torrents.entries(self.roots), [])

    def test_a_complete_torrent_that_seeds_is_an_upload(self) -> None:
        self.add_torrent(
            completed=(True, True),
            seed_status=1,
            uploaded=2_000,
            downloaded=1_000,
            seeding_time=3_600,
        )
        entry = torrents.entries(self.roots)[0]
        self.assertEqual(entry["direction"], "up")
        self.assertEqual(entry["percent"], 100)
        self.assertEqual(entry["uploaded"], 2_000)
        self.assertEqual(entry["ratio"], 2.0)
        self.assertEqual(entry["elapsed"], 3_600)

    def test_a_complete_but_paused_torrent_is_not_listed(self) -> None:
        self.add_torrent(completed=(True, True), seed_status=1, paused=1)
        self.assertEqual(torrents.entries(self.roots), [])

    def test_a_torrent_with_no_downloaded_bytes_still_gets_a_ratio(self) -> None:
        self.add_torrent(
            files=((4, ("a",)), (4, ("b",))), completed=(True, True), seed_status=1, uploaded=8, downloaded=0
        )
        self.assertEqual(torrents.entries(self.roots)[0]["ratio"], 1.0)

    def test_a_paused_torrent_is_not_listed(self) -> None:
        self.add_torrent(paused=1)
        self.assertEqual(torrents.entries(self.roots), [])

    def test_a_broken_fastresume_is_skipped(self) -> None:
        self.add_torrent(stem="good")
        (self.backup / "broken.fastresume").write_bytes(b"not bencode")
        entries = torrents.entries(self.roots)
        self.assertEqual([entry["name"] for entry in entries], ["Big Pack"])

    def test_the_save_paths_come_from_the_fastresume_and_the_config(self) -> None:
        self.add_torrent(save=self.save)
        config = self.roots.config / "qBittorrent"
        config.mkdir(parents=True)
        (config / "qBittorrent.conf").write_text(
            "Session\\DefaultSavePath=/data\nAddNewTorrentDialog\\SavePathHistory=/other\n/data\n",
            encoding="utf-8",
        )
        paths = torrents.save_paths(self.roots)
        self.assertEqual(paths[0], self.save)
        self.assertIn(Path("/data"), paths)
        self.assertIn(Path("/other"), paths)
        self.assertEqual(paths.count(Path("/data")), 1)


class DelugeTests(Folder):
    def test_deluge_lists_downloads_and_seeds(self) -> None:
        self.add_deluge(stem="abc", name="Big Pack", completed=(True, False))
        entry = torrents.entries(self.roots)[0]
        self.assertEqual((entry["app"], entry["icon"], entry["direction"]), ("Deluge", "deluge", "down"))

        self.add_deluge(stem="def", name="Big Pack 2", completed=(True, True), uploaded=2_000, downloaded=1_000)
        entries = {item["name"]: item for item in torrents.entries(self.roots)}
        self.assertEqual(entries["Big Pack 2"]["direction"], "up")
        self.assertEqual(entries["Big Pack 2"]["ratio"], 2.0)
        self.assertEqual(entries["Big Pack"]["direction"], "down")

    def test_deluge_save_paths_are_watched(self) -> None:
        self.add_deluge(stem="abc", completed=(True, False))
        self.assertIn(self.save, torrents.save_paths(self.roots))

    def test_a_malformed_deluge_resume_is_skipped(self) -> None:
        self.add_deluge(stem="abc", completed=(True, False))
        (self.roots.config / "deluge" / "state" / "torrents.fastresume").write_bytes(b"not bencode")
        self.assertEqual(torrents.entries(self.roots), [])

    def test_a_paused_deluge_torrent_is_not_listed(self) -> None:
        self.add_deluge(stem="abc", completed=(True, True), paused=1)
        self.assertEqual(torrents.entries(self.roots), [])


class TransmissionTests(Folder):
    def test_transmission_lists_a_seed_with_its_ratio(self) -> None:
        self.add_transmission(complete=True, uploaded=2_000, downloaded=1_000)
        entry = torrents.entries(self.roots)[0]
        self.assertEqual((entry["app"], entry["icon"], entry["direction"]), ("Transmission", "transmission", "up"))
        self.assertEqual((entry["uploaded"], entry["ratio"], entry["elapsed"]), (2_000, 2.0, 3_600))

    def test_transmission_reads_a_partial_piece_set(self) -> None:
        self.add_transmission(complete=False, pieces=b"\x80")
        entry = torrents.entries(self.roots)[0]
        self.assertEqual(entry["direction"], "down")
        self.assertEqual(entry["percent"], 50)

    def test_a_malformed_transmission_resume_is_skipped(self) -> None:
        self.add_transmission(complete=True)
        (self.roots.config / "transmission" / "resume" / "abc.resume").write_bytes(b"not bencode")
        self.assertEqual(torrents.entries(self.roots), [])

    def test_transmission_save_paths_are_watched(self) -> None:
        self.add_transmission(complete=True)
        self.assertIn(self.save, torrents.save_paths(self.roots))

    def test_a_paused_transmission_torrent_is_not_listed(self) -> None:
        self.add_transmission(complete=True, paused=1)
        self.assertEqual(torrents.entries(self.roots), [])


class DownloadsTests(Folder):
    def test_the_torrents_save_path_is_a_watched_download_folder(self) -> None:
        self.add_torrent(save=self.save)
        self.roots.config.mkdir()
        dirs = downloads.download_dirs(self.home, self.roots.config)
        self.assertIn(self.save, dirs)
        self.assertNotIn(self.home, dirs)

    def test_a_torrent_is_merged_into_the_snapshot_with_its_speed(self) -> None:
        files = ((4, ("a",)), (4, ("b",)), (4, ("c",)))
        self.add_torrent(files=files, completed=(True, False, False))
        cache = self.root / "cache"
        first = downloads.state(dirs=[], cache=cache, torrents_roots=self.roots, now=1000)
        entry = first["active"][0]
        self.assertTrue(entry["torrent"])
        self.assertEqual((entry["size"], entry["total"], entry["percent"]), (4, 12, 33))
        self.assertEqual(entry["elapsed"], 0)

        self.add_torrent(files=files, completed=(True, True, False))
        second = downloads.state(dirs=[], cache=cache, torrents_roots=self.roots, now=1002)
        entry = second["active"][0]
        self.assertEqual(entry["size"], 8)
        self.assertAlmostEqual(entry["speed"], 2.0)
        self.assertEqual(entry["elapsed"], 2)

    def test_a_seed_gets_its_upload_speed_from_the_previous_poll(self) -> None:
        self.add_torrent(completed=(True, True), seed_status=1, uploaded=1_000, downloaded=500)
        first = downloads.state(dirs=[], cache=self.root / "cache", torrents_roots=self.roots, now=1_000)["active"][0]
        self.assertEqual(first["direction"], "up")
        self.assertEqual(first["speed"], 0)

        self.add_torrent(completed=(True, True), seed_status=1, uploaded=3_000, downloaded=500)
        second = downloads.state(dirs=[], cache=self.root / "cache", torrents_roots=self.roots, now=1_002)["active"][0]
        self.assertEqual(second["speed"], 1_000)
        self.assertEqual(second["elapsed"], 2)

    def test_a_torrent_that_finishes_and_seeds_does_not_report_a_false_burst(self) -> None:
        self.add_torrent(completed=(True, False), seed_status=0, uploaded=0, downloaded=0)
        downloads.state(dirs=[], cache=self.root / "cache", torrents_roots=self.roots, now=1_000)
        self.add_torrent(completed=(True, True), seed_status=1, uploaded=9_000, downloaded=8)
        entry = downloads.state(dirs=[], cache=self.root / "cache", torrents_roots=self.roots, now=1_001)["active"][0]
        self.assertEqual((entry["direction"], entry["speed"]), ("up", 0))

    def test_a_partial_file_inside_the_torrent_folder_is_not_a_second_card(self) -> None:
        self.add_torrent()
        folder = self.save / "Big Pack"
        folder.mkdir()
        (folder / "part.bin.part").write_bytes(b"x" * 100)
        result = downloads.state(dirs=[self.save], cache=self.root / "cache", torrents_roots=self.roots, now=1000)
        self.assertEqual([entry.get("torrent") for entry in result["active"]], [True])


if __name__ == "__main__":
    unittest.main()
