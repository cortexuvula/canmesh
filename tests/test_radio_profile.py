"""Keep the CanMesh reference profile in sync with Ratspeak's published defaults.

Core 1.0.1: crates/ratspeak-common/src/radio.rs at f55aa6a802d981b17b7cf4f6e57d90cd906e8d3c.
Handheld 2.4.0: Cardputer BoardConfig.h and RadioPresets.h at b3622814245cc1c5e86c8927ebecba34f9681e15.
This checks published settings, not a connected radio or its permitted power.
"""

import base64
import hashlib
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(name):
    return (ROOT / name).read_text(encoding="utf-8")


class RadioProfile(unittest.TestCase):
    def test_published_tables(self):
        expected = {
            "Frequency": "915 MHz (915,000,000 Hz)",
            "Bandwidth": "250 kHz",
            "Spreading factor": "SF9",
            "Coding rate": "4/5",
            "Preamble": "18 symbols",
        }
        for filename in (
            "README.md",
            "site/index.html",
            "site/docs.html",
            "site/flash.html",
        ):
            with self.subTest(filename=filename):
                text = read(filename)
                if filename.endswith(".md"):
                    rows = re.findall(
                        r"^\| ([^|\n]+) \| ([^|\n]+) \|$", text, re.MULTILINE
                    )
                else:
                    rows = re.findall(r"<td>([^<]+)</td>\s*<td>([^<]+)</td>", text)
                self.assertEqual({k: v for k, v in rows if k in expected}, expected)
                self.assertIn("Medium Fast", text)

    def test_join_instructions(self):
        for filename in (
            "AGENTS.md",
            "site/agent.html",
            "site/connect.html",
            "config/reticulum-915.conf",
            "setup.sh",
        ):
            with self.subTest(filename=filename):
                text = read(filename)
                if filename == "site/agent.html":
                    text = text.split('id="agent-prompt"', 1)[1].split("</pre>", 1)[0]
                self.assertIn("915 MHz, 250 kHz, SF9, CR 4/5", text)
                self.assertIn("Medium Fast", text)
                self.assertNotRegex(text, r"\b(?:125 kHz|SF8)\b")
        self.assertIn("Americas", read("site/connect.html"))
        self.assertIn("US915 Auto", read("site/docs.html"))

    def test_newcomers_can_join_without_flashing_a_p1(self):
        for filename in ("README.md", "site/docs.html", "site/connect.html"):
            with self.subTest(filename=filename):
                text = read(filename)
                self.assertIn("Ratspeak Core", text)
                self.assertIn("Americas", text)
                self.assertIn("Medium Fast", text)
                self.assertIn("RNode", text)
        connect = read("site/connect.html")
        self.assertIn("Network → Radio", connect)
        self.assertIn("Connect radio", connect)
        self.assertIn("Settings → LoRa", connect)
        self.assertNotIn("it generates a controller identity", read("site/flash.html"))

    def test_first_radio_setup_and_migration(self):
        hero = (
            read("site/index.html").split('id="hero"', 1)[1].split("</section>", 1)[0]
        )
        self.assertIn("Ratspeak", hero)
        self.assertLess(hero.index('href="/connect#lora"'), hero.index('href="/flash"'))
        join = (
            read("site/connect.html").split('id="lora"', 1)[1].split("</section>", 1)[0]
        )
        self.assertIn("Set up a radio", join)
        self.assertIn("Meshtastic", join)
        self.assertIn('href="/docs#migration"', join)
        self.assertIn("Network → Announce", join)
        self.assertIn('id="migration"', read("site/docs.html"))

    def test_p1_preflight_and_direct_link_check(self):
        docs = read("site/docs.html")
        quick_start = docs.split("<h3>Quick start</h3>", 1)[1].split("</section>", 1)[0]
        self.assertIn('href="#p1-readback"', quick_start)
        self.assertLess(quick_start.index("#p1-readback"), quick_start.index("/flash"))
        self.assertIn('href="/docs#p1-readback"', read("site/connect.html"))
        # Check the instructions, not the shared navigation above them.
        agent = read("site/agent.html").split("<main ", 1)[1]
        self.assertLess(
            agent.index('href="/docs#p1-readback"'), agent.index('href="/flash"')
        )
        migration = docs.split('id="migration"', 1)[1].split("<h3", 1)[0]
        for term in ("15 seconds", "six hours", "node page", "LXMF", "USB"):
            self.assertIn(term, migration)

    def test_cardputer_peer_list_is_not_a_p1_radio_test(self):
        docs = read("site/docs.html").split('id="migration"', 1)[1].split("<h3", 1)[0]
        for term in ("nomadnetwork.node", "lxmf.delivery", "Cardputer", "peer list"):
            self.assertIn(term, docs)
        connect = (
            read("site/connect.html").split('id="lora"', 1)[1].split("</section>", 1)[0]
        )
        self.assertIn("peer list", connect)
        self.assertIn("Enter", connect)

    def test_p1_announce_is_not_the_default_ratspeak_test(self):
        # Discovery is distinct from matching the modem or forwarding a peer's packet.
        for page in ("README.md", "site/docs.html", "site/connect.html"):
            with self.subTest(page=page):
                text = read(page)
                self.assertRegex(text, r"(?i)unstamped")
                self.assertRegex(text, r"(?i)two Ratspeak (?:radios|peers)")
        docs = read("site/docs.html")
        self.assertIn('id="p1-discovery"', docs)
        for page in ("site/connect.html", "site/flash.html"):
            with self.subTest(page=page):
                self.assertIn('href="/docs#p1-discovery"', read(page))

    def test_host_transport_is_not_the_p1_relay_switch(self):
        agent = read("site/agent.html")
        prompt = agent.split('id="agent-prompt"', 1)[1].split("</pre>", 1)[0]
        self.assertRegex(prompt, r"enable_transport = False[^\n]*host")
        self.assertIn("/docs#p1-discovery", agent)
        self.assertIn("unstamped", prompt)
        self.assertNotIn(
            "With transport disabled, the node is configured as a leaf", agent
        )

    def test_usb_discovery_does_not_promise_a_configured_bridge(self):
        home = read("site/index.html").split('id="how"', 1)[1].split("</section>", 1)[0]
        for name, text in (("home", home), ("README", read("README.md"))):
            with self.subTest(page=name):
                self.assertNotIn("PrnsUsbAuto → Hopspot-LoRa (915 MHz)", text)
                self.assertNotIn("Bridges LoRa to TCP, I2P, other RNS", text)
                self.assertIn("second working interface", text)
                self.assertIn("transport mode", text)
        self.assertIn('href="/docs#p1-discovery"', home)

    def test_field_acceptance_requires_messages_and_a_separate_relay(self):
        docs = read("site/docs.html").split('id="migration"', 1)[1].split("<h3", 1)[0]
        direct, relay = docs.split('id="p1-discovery"', 1)
        self.assertIn("restore both previous profiles", direct)
        self.assertIn("message and reply", " ".join(direct.split()))
        self.assertIn("third node", relay)
        self.assertIn("P1 off", relay)
        self.assertIn("two-hop", relay)
        self.assertIn("unconfigured", relay)
        self.assertIn("restore", relay)

    def test_p1_readback_example(self):
        # Prns v0.3.8: region index 0 = US915; frequency is kHz, BW code 2 = 250 kHz.
        # 17 is an example power, not part of matching a peer.
        docs = read("site/docs.html")
        self.assertIn("L,0,915000,9,2,5,17,18", docs)
        self.assertIn("InventoryInterfaceConfig", docs)
        self.assertIn("SetInterfaceLoRaProfile", docs)

    def test_p1_deep_link_exposes_controller_requirements(self):
        docs = read("site/docs.html")
        target = re.search(r'<details\b[^>]*\bid="p1-readback"[^>]*>', docs)
        if target is None:
            self.fail("Missing P1 controller instructions at #p1-readback")
        self.assertRegex(target.group(), r"\sopen(?:\s|>|=)")
        details = docs[target.end() :].split("</details>", 1)[0]
        for operation in ("SetInterfaceLoRaProfile", "InventoryInterfaceConfig"):
            self.assertIn(operation, details)

    def test_p1_controller_needed_before_flashing(self):
        before_button = read("site/flash.html").split('id="flash-button"', 1)[0]
        self.assertIn('href="/docs#p1-readback"', before_button)
        self.assertIn('href="/connect#lora"', before_button)
        self.assertIn("authorized controller", before_button)
        self.assertNotIn("site/docs.html#p1-readback", read("README.md"))

    def test_rnode_example_and_hopspot_boundary(self):
        template = read("config/reticulum-915.conf")
        hopspot, example = template.split("# [[Heltec-T114-LoRa]]")
        # Only the RNode host controls modulation. Never set it on PrnsUsbAuto.
        active = hopspot.split("[[Hopspot-LoRa]]")[1]
        self.assertEqual(
            dict(re.findall(r"^\s*(\w+)\s*=\s*(\S+)", active, re.MULTILINE)),
            {"type": "PrnsUsbAuto", "interface_enabled": "Yes"},
        )
        fields = dict(re.findall(r"^\s*#\s*(\w+)\s*=\s*(\S+)", example, re.MULTILINE))
        self.assertEqual(
            {
                k: fields.get(k)
                for k in ("frequency", "bandwidth", "spreadingfactor", "codingrate")
            },
            {
                "frequency": "915000000",
                "bandwidth": "250000",
                "spreadingfactor": "9",
                "codingrate": "5",
            },
        )

    def test_flasher_reports_usb_not_a_radio_readback(self):
        flash = read("site/flash.html")
        verify = flash.split("async function verifyHopspot()", 1)[1].split(
            "</script>", 1
        )[0]
        self.assertNotRegex(verify, r"(?i)radio defaults|125 kHz|SF8")
        self.assertIn("Radio settings were not checked", verify)

    def test_inline_scripts_allowed_by_site_policy(self):
        policy = read("site/_headers").split("script-src ", 1)[1].split(";", 1)[0]
        for page in ("site/flash.html", "site/agent.html"):
            with self.subTest(page=page):
                scripts = re.findall(r"<script>(.*?)</script>", read(page), re.DOTALL)
                self.assertTrue(scripts)
                for script in scripts:
                    digest = hashlib.sha256(script.encode()).digest()
                    self.assertIn(
                        "'sha256-" + base64.b64encode(digest).decode() + "'", policy
                    )


if __name__ == "__main__":
    unittest.main()
