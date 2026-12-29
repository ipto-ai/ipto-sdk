import os
from pathlib import Path
import shutil
import sys
import tempfile
import unittest
from unittest.mock import patch

from ipto_network import Client, NetworkError


FAKE = """#!/usr/bin/env python3
import json, os, sys
args = sys.argv if os.name == 'nt' else sys.argv[1:]
if args == ['request', 'fail']:
    sys.stderr.write('failure' * 4096)
    sys.stderr.flush()
    os._exit(7)
if args == ['request', 'invalid']:
    print('invalid', flush=True)
else:
    print(json.dumps([os.getenv('IPTO_NETWORK_ENV'), args]), flush=True)
os._exit(0)
"""


class ClientTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        directory = tempfile.TemporaryDirectory(dir=Path(__file__).parent)
        cls.addClassCleanup(directory.cleanup)
        root = Path(directory.name)
        env = {"PATH": str(root) + os.pathsep + os.environ["PATH"], "IPTO_NETWORK_ENV": "offline"}
        if os.name == "nt":
            # Windows needs a native executable. Run the fake at interpreter startup.
            shutil.copy(sys.executable, root / "ipto-network.exe")
            (root / "sitecustomize.py").write_text(FAKE)
            env.update(PYTHONHOME=sys.base_prefix, PYTHONPATH=str(root))
            env["PATH"] = os.pathsep.join([str(root), sys.base_prefix, os.environ["PATH"]])
        else:
            fake = root / "ipto-network"
            fake.write_text(FAKE)
            fake.chmod(0o755)
        environment = patch.dict(os.environ, env)
        environment.start()
        cls.addClassCleanup(environment.stop)
        cls.client = Client()

    def test_commands(self):
        for name in "me profile listings requests responses drives offers orders logout".split():
            self.assertEqual(getattr(self.client, name)(), ["offline", [name]])
        literal = 'a b; $(echo injected) & "quoted"'
        self.assertEqual(self.client.request(literal), ["offline", ["request", literal]])

    def test_confirmation(self):
        file = Path("my data & more.json")
        for method, args, expected in [
            (self.client.draft, [file], ["draft", str(file)]),
            (self.client.submit, ["id", "t"], ["submit", "id", "--updated-at", "t"]),
            (self.client.respond, ["id", file], ["respond", "id", str(file)]),
        ]:
            self.assertEqual(method(*args), ["offline", expected])
            self.assertEqual(method(*args, confirm=True), ["offline", expected + ["--confirm"]])
            with self.assertRaises(TypeError):
                method(*args, confirm="false")

    def test_option_injection(self):
        for call in (lambda: self.client.draft("--confirm"),
                     lambda: self.client.submit("id", "--confirm"),
                     lambda: self.client.respond("--confirm", "data.json")):
            with self.assertRaises(ValueError):
                call()

    def test_errors(self):
        with self.assertRaisesRegex(NetworkError, "7.*failure") as caught:
            self.client.request("fail")
        self.assertLess(len(str(caught.exception)), 1100)
        with self.assertRaisesRegex(NetworkError, "Invalid JSON"):
            self.client.request("invalid")
