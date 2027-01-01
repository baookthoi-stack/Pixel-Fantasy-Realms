import re
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools"))
import validate_project as v


def handler(code, name):
    """Thân của một RemoteEvent handler phía server."""
    return re.search(rf"R\.{name}\.OnServerEvent:Connect\(.*?\n(.*?)\nend\)", code, re.S).group(1)


class Contract(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.files = v.sources()
        cls.server = cls.files["src/server/Main.server.lua"]

    def test_project(self):
        self.assertEqual(v.validate(), [])

    def test_checker_catches_errors(self):
        self.assertTrue(v.balance_errors("if a then"))
        self.assertTrue(v.balance_errors("x = (1"))
        self.assertFalse(v.balance_errors('for i = 1, 2 do print("end)") end'))

    def test_handlers_require_living_player(self):
        for name in ("Attack", "Skill", "Sprint", "Eat", "Drink", "ChooseSpecies"):
            self.assertIn("living(player)", handler(self.server, name), name)
        self.assertIn("hum.Health > 0", self.server)

    def test_handlers_have_cooldown(self):
        for name in ("Attack", "Skill", "Eat", "Drink", "ChooseSpecies"):
            self.assertIn("ready(player", handler(self.server, name), name)

    def test_vertical_distance_checked(self):
        self.assertIn("dy", self.files["src/server/Wildlife.lua"])
        self.assertIn("offset.Y", handler(self.server, "Drink"))

    def test_existing_players_and_safe_ai(self):
        self.assertIn("Players:GetPlayers()", self.server)
        self.assertIn("pcall(think", self.files["src/server/Wildlife.lua"])


if __name__ == "__main__":
    unittest.main()
