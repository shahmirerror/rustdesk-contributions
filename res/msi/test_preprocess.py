import argparse
import os
from pathlib import Path
import tempfile
import unittest
import xml.etree.ElementTree as ET

import preprocess


class DistributionPathTests(unittest.TestCase):
    def test_generated_components_preserve_ampersands_in_paths(self):
        with tempfile.TemporaryDirectory(prefix="R&D build ") as directory:
            root = Path(directory)
            folder = root / "data & notes"
            folder.mkdir()
            source = folder / "file & details.txt"
            source.write_bytes(b"payload")
            lines = ["<Wix>\n", "</Wix>\n"]
            preprocess.insert_components_between_tags(lines, 0, "RustDesk", root)
            component = ET.fromstring("".join(lines)).find("Component")
            self.assertEqual(component.attrib["Subdirectory"], "data & notes")
            self.assertEqual(component.find("File").attrib["Source"], source.as_posix())

    @unittest.skipIf(os.name == "nt", "Windows executable metadata is exercised by the native runner probe")
    def test_reads_metadata_from_an_executable_in_a_path_with_shell_characters(self):
        with tempfile.TemporaryDirectory(prefix="RustDesk build & ") as directory:
            executable = Path(directory) / "RustDesk.exe"
            executable.write_text('#!/bin/sh\ncase "$1" in\n--version) echo 1.5.4;;\n--build-date) echo "2026-12-08 12:00";;\nesac\n')
            executable.chmod(0o755)
            args = argparse.Namespace(version="", revision_version=0)
            self.assertTrue(preprocess.init_global_vars(Path(directory), "RustDesk", args))
            self.assertEqual(preprocess.g_version, "1.5.4.0")
            self.assertEqual(preprocess.g_build_date, "2026-12-08 12:00")


if __name__ == "__main__":
    unittest.main()
