"""Verify every harness adapter config matches policy.json."""
import ast
import json
import os
import unittest

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")


def load_json(*parts):
    with open(os.path.join(ROOT, *parts), encoding="utf-8") as fh:
        return json.load(fh)


def fmt_cmd(entry, tool):
    cmd = entry["cmd"]
    match = entry["match"]
    if match == "exact":
        return "%s(%s)" % (tool, cmd)
    if match == "prefix":
        return "%s(%s*)" % (tool, cmd)
    if match == "word":
        return "%s(%s *)" % (tool, cmd)
    raise ValueError("unknown match mode: %s" % match)


def parse_codex_rules(path):
    with open(path, encoding="utf-8") as fh:
        tree = ast.parse(fh.read(), filename=path)
    rules = []
    for node in tree.body:
        if not (isinstance(node, ast.Expr) and isinstance(node.value, ast.Call)):
            raise AssertionError("unexpected statement in %s" % path)
        call = node.value
        if not (isinstance(call.func, ast.Name) and call.func.id == "prefix_rule"):
            raise AssertionError("unexpected call in %s" % path)
        kwargs = {kw.arg: ast.literal_eval(kw.value) for kw in call.keywords}
        rules.append((tuple(kwargs["pattern"]), kwargs["decision"]))
    return rules


class PolicySync(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.policy = load_json("policy.json")

    def test_claude_code_matches_policy(self):
        cfg = load_json("adapters", "claude-code", "settings.json")
        perms = cfg["permissions"]
        expected_deny = (
            [fmt_cmd(e, "Bash") for e in self.policy["commands"]["deny"]]
            + ["Read(%s)" % p for p in self.policy["read"]["deny"]]
        )
        expected_ask = (
            [fmt_cmd(e, "Bash") for e in self.policy["commands"]["ask"]]
            + ["Read(%s)" % p for p in self.policy["read"]["ask"]]
        )
        self.assertEqual(perms["deny"], expected_deny)
        self.assertEqual(perms["ask"], expected_ask)

    def test_codex_matches_policy(self):
        actual = parse_codex_rules(os.path.join(ROOT, "adapters", "codex", "vokstack.rules"))
        expected = []
        for verdict, decision in (("deny", "forbidden"), ("ask", "prompt")):
            for entry in self.policy["commands"][verdict]:
                for cmd in [entry["cmd"], *entry.get("aliases", [])]:
                    expected.append((tuple(cmd.split()), decision))
        self.assertEqual(actual, expected)

    def test_cursor_matches_policy(self):
        cfg = load_json("adapters", "cursor", "cli-config.json")
        expected_deny = (
            [fmt_cmd(e, "Shell") for e in self.policy["commands"]["deny"]]
            + ["Read(%s)" % p for p in self.policy["read"]["deny"]]
        )
        self.assertEqual(cfg["permissions"]["deny"], expected_deny)

    def test_opencode_matches_policy(self):
        cfg = load_json("adapters", "opencode", "opencode.json")
        expected_bash = []
        for verdict in ("ask", "deny"):
            for entry in self.policy["commands"][verdict]:
                cmd, match = entry["cmd"], entry["match"]
                if match == "exact":
                    expected_bash.append((cmd, verdict))
                elif match == "prefix":
                    expected_bash.append((cmd + "*", verdict))
                elif match == "word":
                    if entry.get("bare"):
                        expected_bash.append((cmd, verdict))
                    expected_bash.append((cmd + " *", verdict))
        expected_read = (
            [("*", "allow")]
            + [(p, "ask") for p in self.policy["read"]["ask"]]
            + [(p, "deny") for p in self.policy["read"]["deny"]]
        )
        self.assertEqual(list(cfg["permission"]["bash"].items()), expected_bash)
        self.assertEqual(list(cfg["permission"]["read"].items()), expected_read)

    def test_antigravity_matches_policy(self):
        cfg = load_json("adapters", "antigravity", "settings.json")
        perms = cfg["permissions"]
        expected_deny = [
            "command(%s)" % cmd
            for e in self.policy["commands"]["deny"]
            for cmd in [e["cmd"], *e.get("aliases", [])]
        ]
        expected_ask = [
            "command(%s)" % cmd
            for e in self.policy["commands"]["ask"]
            for cmd in [e["cmd"], *e.get("aliases", [])]
        ]
        self.assertEqual(perms["deny"], expected_deny)
        self.assertEqual(perms["ask"], expected_ask)


if __name__ == "__main__":
    unittest.main()
