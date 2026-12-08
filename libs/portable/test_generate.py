import pathlib
import subprocess
import sys
import tempfile
import unittest

SCRIPT = pathlib.Path(__file__).with_name("generate.py")


class ExecutablePathTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = pathlib.Path(self.temp.name)

    def package(self, *args):
        return subprocess.run(
            [sys.executable, str(SCRIPT), *args, "--package", "payload.bin", "-l", "0"],
            cwd=self.root, capture_output=True, text=True,
        )

    def executable(self):
        payload = (self.root / "payload.bin").read_bytes()
        at = 8
        while payload[at:at + 8] != b"rustdesk":
            path_length = int.from_bytes(payload[at:at + 4], "big")
            at += 4 + path_length
            data_length = int.from_bytes(payload[at:at + 4], "big")
            at += 4 + data_length + 32
        return payload[at + 8:].decode().replace("\\", "/")

    def test_source_prefixed_path_is_not_rebased_to_a_nested_executable(self):
        (self.root / "dist/dist").mkdir(parents=True)
        (self.root / "dist/main.exe").write_bytes(b"intended executable")
        (self.root / "dist/dist/main.exe").write_bytes(b"different executable")
        result = self.package("-f", "dist", "-e", "dist/main.exe")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.executable(), "./main.exe")

    def test_missing_executable_does_not_produce_a_package(self):
        (self.root / "dist").mkdir()
        result = self.package("-f", "dist", "-e", "missing.exe")
        self.assertNotEqual(result.returncode, 0)
        self.assertFalse((self.root / "payload.bin").exists())

    def test_default_executable_can_still_be_excluded_from_template_payload(self):
        (self.root / "rustdesk").mkdir()
        (self.root / "rustdesk/rustdesk.exe").write_bytes(b"executable")
        (self.root / "rustdesk/data.txt").write_bytes(b"data")
        result = self.package("-f", "rustdesk", "--exclude-exe")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.executable(), "./rustdesk.exe")
        payload = (self.root / "payload.bin").read_bytes()
        self.assertNotIn(b"rustdesk.exe", payload[:-len(self.executable())])


if __name__ == "__main__":
    unittest.main()
