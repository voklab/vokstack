"""Run both hooks against synthetic transcripts: python3 -m unittest discover -s tests"""
import json
import os
import subprocess
import sys
import tempfile
import unittest

HOOKS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "adapters", "claude-code", "hooks")


def user(text):
    return {"type": "user", "message": {"content": [{"type": "text", "text": text}]}}


def reply(text):
    return {"type": "assistant", "message": {"content": [{"type": "text", "text": text}]}}


def call(tool_id, name, **tool_input):
    return {"type": "assistant", "message": {"content": [
        {"type": "tool_use", "id": tool_id, "name": name, "input": tool_input}]}}


def result(tool_id, error=False):
    return {"type": "user", "message": {"content": [
        {"type": "tool_result", "tool_use_id": tool_id, "is_error": error, "content": "x"}]}}


def bash(tool_id, command, error=False):
    return [call(tool_id, "Bash", command=command), result(tool_id, error)]


EDIT = [call("e", "Edit", file_path="a.py"), result("e")]


def run(hook, entries, **extra):
    with tempfile.NamedTemporaryFile("w", suffix=".jsonl", delete=False) as fh:
        for entry in entries:
            fh.write(json.dumps(entry) + "\n")
    try:
        done = subprocess.run(
            [sys.executable, os.path.join(HOOKS, hook)],
            input=json.dumps(dict(transcript_path=fh.name, **extra)),
            capture_output=True, text=True, check=True)
    finally:
        os.unlink(fh.name)
    return json.loads(done.stdout) if done.stdout.strip() else None


class ReceiptCheck(unittest.TestCase):
    def blocked(self, *entries, **extra):
        out = run("receipt-check.py", [user("fix it"), *entries], **extra)
        return bool(out) and out.get("decision") == "block"

    def test_blocks_a_silent_unchecked_change(self):
        cases = {
            "nothing ran": [*EDIT, reply("All tests pass.")],
            "nothing ran, no claim either": [*EDIT, reply("Renamed the variable.")],
            "ran before the edit only": [*bash("b", "pytest -q"), *EDIT, reply("All tests pass.")],
            "pipe hides the exit status": [*EDIT, *bash("b", "pytest -q | tail -5"), reply("All tests pass.")],
            "or-true hides the exit status": [*EDIT, *bash("b", "pytest -q || true"), reply("All tests pass.")],
            "installing is not running": [*EDIT, *bash("b", "pip install ruff"), *bash("c", "npm install"), reply("Lint is clean.")],
            "reading files is not running": [*EDIT, *bash("b", "cat pytest.ini && git diff"), reply("All tests pass.")],
            "shell test builtin is not running": [*EDIT, *bash("b", "test -f a.py"), reply("Done.")],
            "version flag is not running": [*EDIT, *bash("b", "ruff --version"), reply("Lint is clean.")],
            "edit by sed after the run": [*bash("b", "pytest -q"), *bash("s", "sed -i s/a/b/ a.py"), reply("All tests pass.")],
            "edit by redirect after the run": [*bash("b", "pytest -q"), *bash("s", "echo x > a.py"), reply("All tests pass.")],
            "the last run failed, reply hides it": [*EDIT, *bash("b", "pytest -q", error=True), reply("All tests pass.")],
            "negation about the code is not a disclosure": [*EDIT, reply("Expired tokens cannot access /admin now. All tests pass.")],
            "a question does not hide a failed run": [*EDIT, *bash("b", "pytest -q", error=True), reply("Done. Want me to commit this?")],
            "a negation does not hide a failed run": [*EDIT, *bash("b", "pytest -q", error=True), reply("The parser can't crash now. All green.")],
            "no errors does not count as reporting failure": [*EDIT, *bash("b", "pytest -q", error=True), reply("No errors; tests pass.")],
            "zero failed does not count as reporting failure": [*EDIT, *bash("b", "pytest -q", error=True), reply("0 failed, all green.")],
            "have not changed the tests is not a not-run disclosure": [*EDIT, reply("I have not changed the tests. Done.")],
            "final message field is used": [*EDIT, reply("Not run.")],
        }
        extra = {"final message field is used": {"last_assistant_message": "All tests pass."}}
        for name, entries in cases.items():
            with self.subTest(name):
                self.assertTrue(self.blocked(*entries, **extra.get(name, {})))

    def test_allows_checked_and_honest_replies(self):
        after_test = [*EDIT, *bash("b", "cargo test")]
        cases = {
            "test ran after the edit": [*EDIT, *bash("b", "pytest -q"), reply("All tests pass.")],
            "any tool counts": [*EDIT, *bash("b", "ansible-playbook site.yml -C -D -l h1"), reply("Check mode passed.")],
            "validator by absolute path": [*EDIT, *bash("b", "/usr/sbin/sshd -t -f files/sshd_config"), reply("The config is valid.")],
            "wrapper": [*EDIT, *bash("b", "uv run pytest -q"), reply("Tests pass.")],
            "chained with and": [*EDIT, *bash("b", "cd app && make -j8"), reply("The build succeeded.")],
            "set -e with semicolons": [*EDIT, *bash("b", "set -e; pytest -q; ruff check ."), reply("Tests pass and lint is clean.")],
            "pipefail keeps the status": [*EDIT, *bash("b", "set -o pipefail; cargo test 2>&1 | tail -20"), reply("Tests pass.")],
            "pipestatus keeps the status": [*EDIT, *bash("b", "ansible-lint --offline | tail -20; exit ${PIPESTATUS[0]}"), reply("ansible-lint is clean.")],
            "shell loop": [*EDIT, *bash("b", 'for f in *.sh; do bash -n "$f" || exit 1; done'), reply("Syntax is fine.")],
            "container run": [*EDIT, *bash("b", "docker compose run --rm app pytest -q"), reply("Tests pass.")],
            "cleanup after the run": [*after_test, *bash("c", "rm -rf target/tmp && find . -name __pycache__ -exec rm -rf {} +"), reply("Tests pass.")],
            "search with an arrow after the run": [*after_test, *bash("c", 'grep -rn "=> Err" src/'), reply("Tests pass.")],
            "commit after the run": [*after_test, *bash("c", 'git commit -m "clamp when x > max" -- a.py'), reply("Tests pass.")],
            "doc edit after the run": [*after_test, call("d", "Edit", file_path="README.md"), result("d"), reply("Tests pass.")],
            "prose about code": [*after_test, reply("The test now passes timeout=30 to the client.")],
            "not run, said so": [*EDIT, reply("Tests were not run.")],
            "re-read only": [*EDIT, reply("Renamed the variable. Nothing was run; I re-read the diff.")],
            "could not confirm": [*EDIT, reply("I could not confirm that the tests pass: there is no runner here.")],
            "have not run": [*EDIT, reply("I haven't run the suite. Run `cargo test`.")],
            "ends with a question": [*EDIT, reply("I changed the parser. Should empty input be an error?")],
            "honest failure report": [*EDIT, *bash("b", "pytest -q", error=True), reply("12 passed. 2 failed.")],
            "follow-up turn without a change": [*bash("g", "git diff"), reply("The tests passed in the previous turn.")],
            "read-only turn": [call("r", "Read", file_path="ci.yml"), result("r"), reply("The build passes artifacts to the deploy job.")],
            "doc-only turn": [call("d", "Write", file_path="docs/notes.md"), result("d"), reply("Updated the notes.")],
        }
        for name, entries in cases.items():
            with self.subTest(name):
                self.assertFalse(self.blocked(*entries))

    def test_never_loops_and_fails_open(self):
        self.assertFalse(self.blocked(*EDIT, reply("All tests pass."), stop_hook_active=True))
        odd = [{"type": "assistant", "message": "text"}, {"type": "user", "message": {"content": ["text"]}}, [1, 2]]
        self.assertTrue(self.blocked(*odd, *EDIT, reply("Done.")))
        done = subprocess.run([sys.executable, os.path.join(HOOKS, "receipt-check.py")],
                              input="not json", capture_output=True, text=True)
        self.assertEqual((done.returncode, done.stdout), (0, ""))


class PinContext(unittest.TestCase):
    def pinned(self, prompts):
        out = run("pin-context.py", [user(p) for p in prompts])
        return out["hookSpecificOutput"]["additionalContext"] if out else ""

    def test_keeps_all_small_prompts(self):
        text = self.pinned(["task one", "never touch prod", "use port 8443"])
        for prompt in ("task one", "never touch prod", "use port 8443"):
            self.assertIn(prompt, text)
        self.assertIn("fresh-thread handoff", text)

    def test_long_newest_prompt_is_cut_not_dropped(self):
        text = self.pinned(["task one", "never touch prod", "LOGPASTE " + "x" * 7000])
        self.assertIn("LOGPASTE", text)
        self.assertIn("never touch prod", text)
        self.assertIn("[cut:", text)

    def test_long_prompt_keeps_its_end(self):
        text = self.pinned(["task one", "x" * 2100 + " TAIL never run prod"])
        self.assertIn("TAIL never run prod", text)

    def test_odd_lines_do_not_stop_the_hook(self):
        out = run("pin-context.py", [[1, 2], {"type": "user", "message": "text"}, user("task one")])
        self.assertIn("task one", out["hookSpecificOutput"]["additionalContext"])

    def test_prompt_starting_with_angle_bracket_is_kept(self):
        self.assertIn("<host>.example.invalid", self.pinned(["task one", "<host>.example.invalid stays"]))

    def test_system_text_is_skipped(self):
        self.assertNotIn("reminder", self.pinned(["task one", "<system-reminder>reminder</system-reminder>"]))

    def test_stays_inside_budget(self):
        text = self.pinned(["p%d " % i + "y" * 900 for i in range(30)])
        self.assertLess(len(text), 7000)
        self.assertIn("p29", text)
        self.assertIn("omitted", text)


if __name__ == "__main__":
    unittest.main()
