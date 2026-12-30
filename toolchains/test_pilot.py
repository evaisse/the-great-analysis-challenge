import subprocess
import tempfile
import unittest
from pathlib import Path
from shutil import copy

from pilot import commands


class PilotTests(unittest.TestCase):
    def test_metadata(self):
        recipe = """LABEL org.chess.build="make build"
LABEL org.chess.analyze="make analyze"
LABEL org.chess.test="make test"
CMD ["engine", "two words"]"""
        self.assertEqual(commands(recipe)["run"], "engine 'two words'")
        self.assertEqual(commands(recipe + '\nLABEL org.chess.run="override"')["run"],
                         "override")
        with self.assertRaises(SystemExit):
            commands(recipe.split("CMD")[0])
        lua = commands(Path("implementations/lua/Dockerfile").read_text())
        self.assertEqual(lua["build"], '''lua -e "assert(loadfile('chess.lua'))"''')

    def test_corrupted_archive(self):
        with tempfile.TemporaryDirectory() as tmp:
            for name in ("build.sh", "manifest.md"):
                copy(Path("toolchains") / name, tmp)
            Path(tmp, "go.tar.gz").write_bytes(b"corrupt")
            result = subprocess.run(["bash", "build.sh"], cwd=tmp, capture_output=True)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn(b"go.tar.gz: FAILED", result.stdout)
