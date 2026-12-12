import tempfile
import unittest
import os
from pathlib import Path

import projects
import sync


class ProjectTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.vault = Path(tmp.name)
        self.root = self.vault / "Projects"
        self.root.mkdir()

    def scan(self):
        return projects.scan(self.vault, "vault")

    def test_tasks(self):
        folder = self.root / "Sub"
        folder.mkdir()
        (folder / "A & B.md").write_text(
            "---\nstatus: active\n---\n# Plan\n## Today\n"
            "- [ ] <img src='x'>\n  * [X] shipped\n1. [x] done\n"
            "~~~md\n- [ ] example\n~~~\n```\n- [ ] code\n```\n")
        item, = self.scan()
        self.assertEqual(item["title"], "Plan")
        self.assertEqual(item["pending"], 1)
        self.assertEqual(item["status"], "active")
        self.assertEqual(len(item["tasks"]), 3)
        self.assertEqual(item["tasks"][0]["label"], "<img src='x'>")
        self.assertIn("A%20%26%20B.md", item["uri"])

    def test_exclusions(self):
        note = self.vault / "Private.md"
        note.write_text("private")
        (self.root / "link.md").symlink_to(note)
        (self.root / "folder").symlink_to(self.vault)
        os.link(note, self.root / "hardlink.md")
        (self.root / ".hidden.md").write_text("ignored")
        self.assertEqual(self.scan(), [])
        self.assertEqual(list(sync.Folder(self.root).read()), [])
        with self.assertRaises(ValueError):
            sync.Folder(self.root / "folder")

    def test_large(self):
        (self.root / "large.md").write_bytes(b"x" * 524289)
        with self.assertRaises(ValueError):
            self.scan()

    def test_project_root_link(self):
        self.root.rmdir()
        self.root.symlink_to(self.vault)
        self.assertEqual(self.scan(), [])

    def test_project_without_tasks(self):
        (self.root / "Roadmap.md").write_text("No tasks yet")
        project, = self.scan()
        self.assertEqual(project["title"], "Roadmap")
        self.assertEqual(project["pending"], 0)
