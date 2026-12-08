#!/usr/bin/env python3
# =============================================================================
# Test Package Comparison
#
# Purpose:  Check package identity and malformed archive handling without network
#           access, including differences hidden by equivalent ZIP containers.
# Usage:    python3 .github/scripts/test-compare-packages.py
# =============================================================================
import subprocess
import sys
import tempfile
import unittest
import warnings
from pathlib import Path
from zipfile import ZipFile, ZipInfo

SCRIPT = Path(__file__).resolve().parents[2] / "nuget-release/compare-packages.py"


class PackageComparisonTests(unittest.TestCase):
    def compare(self, first, second, expected):
        with tempfile.TemporaryDirectory() as directory:
            paths = [Path(directory) / name for name in ("first.nupkg", "second.nupkg")]
            for path, entries in zip(paths, (first, second)):
                with ZipFile(path, "w") as package:
                    with warnings.catch_warnings():
                        warnings.simplefilter("ignore", UserWarning)
                        for name, contents, year in entries:
                            package.writestr(ZipInfo(name, (year, 1, 1, 0, 0, 0)), contents)
            result = subprocess.run([sys.executable, str(SCRIPT), *map(str, paths)], capture_output=True)
            self.assertEqual(expected, result.returncode, result.stderr.decode())

    def test_timestamps_and_order_do_not_change_contents(self):
        self.compare([("a", b"a", 2000), ("b", b"b", 2000)],
                     [("b", b"b", 2020), ("a", b"a", 2020)], 0)

    def test_changed_file_fails(self):
        self.compare([("a", b"first", 2000)], [("a", b"other", 2000)], 1)

    def test_renamed_file_fails(self):
        self.compare([("a", b"same", 2000)], [("b", b"same", 2000)], 1)

    def test_added_file_fails(self):
        self.compare([("a", b"same", 2000)], [("a", b"same", 2000), ("b", b"new", 2000)], 1)

    def test_duplicate_entries_fail_even_in_identical_archives(self):
        entries = [("a", b"first", 2000), ("a", b"other", 2000)]
        self.compare(entries, entries, 1)

    def test_malformed_archives_fail(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "invalid.nupkg"
            path.write_bytes(b"not a ZIP")
            result = subprocess.run([sys.executable, str(SCRIPT), str(path), str(path)], capture_output=True)
            self.assertEqual(1, result.returncode)


if __name__ == "__main__":
    unittest.main()
