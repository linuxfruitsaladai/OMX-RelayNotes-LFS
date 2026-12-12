import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch
import json
import gkeepapi
import sync


class SyncTests(unittest.TestCase):
    def setUp(self):
        self.notes = {}
        self.state = {}
        mock = patch.object(sync, "board", self.board)
        mock.start()
        self.addCleanup(mock.stop)

    def board(self, action, *args, payload=None):
        if action == "list":
            return json.dumps(list(self.notes.values()))
        if action == "show":
            return json.dumps(self.notes[args[0]])
        if action == "import-note":
            uid = "n" + str(len(self.notes))
            self.notes[uid] = dict(id=uid, updated=1, **payload)
            return uid
        note = self.notes[payload["id"]]
        self.assertEqual(note["updated"], payload["ifUpdated"])
        note.update(body=payload["body"], updated=note["updated"] + 1)

    def run_sync(self, provider):
        return sync.exchange(provider, self.state, lambda: None)

    def test_folder(self):
        with tempfile.TemporaryDirectory() as root:
            file = Path(root) / "example.md"
            file.write_text("<img src='test'>\n")
            folder = sync.Folder(Path(root))
            self.run_sync(folder)
            self.assertEqual(self.notes["n0"]["body"], file.read_text())
            self.notes["n0"].update(body="edited", updated=2)
            self.run_sync(folder)
            self.assertEqual(file.read_text(), "edited")
            self.notes["n0"].update(body="local", updated=3)
            file.write_text("remote")
            self.assertEqual(self.run_sync(folder), 1)
            self.assertEqual(file.read_text(), "remote")
            file.unlink()
            self.run_sync(folder)
            self.assertFalse(file.exists())

    def test_failed_merge_keeps_confirmed_state(self):
        with tempfile.TemporaryDirectory() as root:
            file = Path(root) / "example.md"
            file.write_text("original")
            self.run_sync(sync.Folder(Path(root)))
            confirmed = json.dumps(self.state)
            file.write_text("incoming")

            def failed(action, *args, payload=None):
                if action == "merge-note":
                    raise OSError("write refused")
                return self.board(action, *args, payload=payload)

            with patch.object(sync, "board", failed):
                with self.assertRaisesRegex(OSError, "write refused"):
                    sync.exchange(sync.Folder(Path(root)), self.state,
                                  lambda: self.fail("unexpected checkpoint"))
            self.assertEqual(json.dumps(self.state), confirmed)
            self.run_sync(sync.Folder(Path(root)))
            self.assertEqual(self.notes["n0"]["body"], "incoming")

    def test_keep_offline(self):
        client = gkeepapi.Keep()
        with patch.object(sync.subprocess, "check_output", return_value="test"), \
             patch.object(gkeepapi, "Keep", return_value=client), \
             patch.object(client, "authenticate"), patch.object(client, "sync"):
            client.createNote("Unrelated", "private")
            self.board("import-note", payload={"body": "# Heading\nBody"})
            self.run_sync(sync.Keep("demo"))
            item = next(iter(sync.Keep("demo").items.values()))
            self.assertEqual(item.title, "Heading")
            item.text = "Remote edit"
            self.run_sync(sync.Keep("demo"))
            self.assertEqual(self.notes["n0"]["body"], "# Heading\nRemote edit")
            self.assertEqual(len(self.notes), 1)
