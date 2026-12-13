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

    def test_png_embeds(self):
        import base64
        png = base64.b64decode("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=")
        cover = self.root / "Cover art.png"
        cover.write_bytes(png)
        extra = self.vault / "More.png"
        extra.write_bytes(png)
        (self.root / "other.png").write_bytes(png)
        (self.root / "fake.png").write_text("not a PNG")
        (self.root / "linked.png").symlink_to(cover)
        note = self.root / "Post.md"
        note.write_text("![[Cover art.png|400]]\n![again](Cover%20art.png)\n"
                        "![more](../More.png)\n![[missing.png]]\n![[fake.png]]\n"
                        "```\n![[other.png]]\n```\n![[linked.png]]\n")
        self.assertEqual(self.scan()[0]["images"], [cover.as_uri(), extra.as_uri()])
        for bad in ("linked.png", "https://example.org/a.png", "../../escape.png", "file:///tmp/a.png"):
            self.assertIsNone(projects.local_png(self.vault, note, bad))
