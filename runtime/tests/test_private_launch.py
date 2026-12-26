"""Ensure the packaged Android launcher keeps the fork's network and upload policy."""
import importlib.util
from pathlib import Path
import sys
import unittest

sys.dont_write_bytecode = True
runtime = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location("rtbuild", runtime / "lib/rtbuild.py")
rt = importlib.util.module_from_spec(spec)
spec.loader.exec_module(rt)


class PrivateLaunch(unittest.TestCase):
    def test_overlay_preserves_local_network_and_disables_log_upload(self):
        for bridge in (False, True):
            for pnpm in (False, True):
                with self.subTest(bridge=bridge, pnpm=pnpm):
                    entries = rt.overlay_entries({}, with_pnpm=pnpm, with_bridge=bridge)
                    script = entries["usr/local/bin/dsh"].read().decode()
                    patch = entries[rt.DSH_WEB_PATCH.lstrip("/")].read().decode()
                    self.assertIn(rt.LOCAL_NETWORK.lstrip("/"), entries)
                    self.assertIn("dsh-app-safe", script)
                    commands = [s.strip() for s in script.splitlines() if "exec /opt/node/bin/node " in s]
                    self.assertEqual(len(commands), 2)
                    for command in commands:
                        self.assertTrue(command.startswith("exec /opt/node/bin/node --import=" + rt.LOCAL_NETWORK + " "))
                    self.assertIn("--import=" + rt.LOCAL_WEB, commands[0])
                    self.assertIn("- id: session-log-deepseek\n  config:\n    enabled: false\n", patch)
                    self.assertEqual("appExecHosts: true" in patch, bridge)
                    self.assertEqual("fallbackRegistries:" in patch, pnpm)

    def test_direct_preloads_network_policy(self):
        script = (runtime / "direct/preload.mjs").read_text(encoding="utf-8")
        self.assertIn("import './local-network.mjs';", script)


if __name__ == "__main__":
    unittest.main()
