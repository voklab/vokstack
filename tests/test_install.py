"""Verify install.sh behavior: Antigravity skill copies, update hints, and bootstrap."""
import os
import shutil
import subprocess
import tempfile
import unittest

ROOT = os.path.realpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
INSTALL_SH = os.path.join(ROOT, "install.sh")


@unittest.skipIf(os.name == "nt", "bash installer test")
class AntigravityInstall(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.cfg_dir = os.path.join(self.tmp.name, "config")
        self.cli_dir = os.path.join(self.tmp.name, "cli")
        self.t3_dir = os.path.join(self.tmp.name, "t3")
        self.pi_dir = os.path.join(self.tmp.name, "pi")

    def tearDown(self):
        self.tmp.cleanup()

    def run_installer(self, *args):
        env = os.environ.copy()
        env["ANTIGRAVITY_CONFIG_DIR"] = self.cfg_dir
        env["ANTIGRAVITY_CLI_DIR"] = self.cli_dir
        env["T3_DATA_DIR"] = self.t3_dir
        env["PI_CODING_AGENT_DIR"] = self.pi_dir
        env["NO_COLOR"] = "1"
        return subprocess.run(
            ["bash", INSTALL_SH, *args],
            env=env,
            capture_output=True,
            text=True,
            timeout=15,
        )

    def test_copies_skills_as_real_directories_and_uninstalls(self):
        res = self.run_installer("antigravity")
        self.assertEqual(res.returncode, 0, res.stderr)
        self.assertIn("pull && ", res.stdout)
        self.assertIn("/install.sh\n", res.stdout)
        self.assertNotIn("install.sh antigravity", res.stdout)

        skill_dst = os.path.join(self.cfg_dir, "skills", "code-change")
        skill_md = os.path.join(skill_dst, "SKILL.md")
        self.assertTrue(os.path.isdir(skill_dst))
        self.assertFalse(os.path.islink(skill_dst))
        self.assertTrue(os.path.isfile(skill_md))
        self.assertTrue(os.path.isfile(os.path.join(skill_dst, ".vokstack")))

        # Re-running refreshes stale content in managed copies.
        with open(skill_md, "w", encoding="utf-8") as fh:
            fh.write("stale")
        res = self.run_installer("antigravity")
        self.assertEqual(res.returncode, 0, res.stderr)
        with open(skill_md, encoding="utf-8") as fh:
            self.assertNotEqual(fh.read(), "stale")

        # Uninstall removes managed copies cleanly.
        res = self.run_installer("antigravity", "--uninstall")
        self.assertEqual(res.returncode, 0, res.stderr)
        self.assertFalse(os.path.exists(skill_dst))

    def test_migrates_existing_vokstack_symlinks_without_touching_repo(self):
        skills_dir = os.path.join(self.cfg_dir, "skills")
        os.makedirs(skills_dir)
        src = os.path.join(ROOT, "skills", "code-change")
        dst = os.path.join(skills_dir, "code-change")
        os.symlink(src, dst)

        res = self.run_installer("antigravity")
        self.assertEqual(res.returncode, 0, res.stderr)
        self.assertTrue(os.path.isdir(dst))
        self.assertFalse(os.path.islink(dst))
        self.assertTrue(os.path.isfile(os.path.join(src, "SKILL.md")))

    def test_skips_foreign_skill_dir_and_keeps_it_on_uninstall(self):
        foreign_dir = os.path.join(self.cfg_dir, "skills", "code-change")
        os.makedirs(foreign_dir)
        marker = os.path.join(foreign_dir, "SKILL.md")
        with open(marker, "w", encoding="utf-8") as fh:
            fh.write("custom")

        res = self.run_installer("antigravity")
        self.assertEqual(res.returncode, 1)
        self.assertIn("SKIP", res.stderr)
        with open(marker, encoding="utf-8") as fh:
            self.assertEqual(fh.read(), "custom")

        res = self.run_installer("antigravity", "--uninstall")
        self.assertEqual(res.returncode, 0, res.stderr)
        self.assertTrue(os.path.isfile(marker))

    def test_links_and_uninstalls_agents_md_in_t3_antigravity_provider(self):
        t3_cfg = os.path.join(self.t3_dir, "providers", "antigravity", "abc123", "config")
        os.makedirs(t3_cfg)

        res = self.run_installer("antigravity")
        self.assertEqual(res.returncode, 0, res.stderr)
        t3_agents = os.path.join(t3_cfg, "AGENTS.md")
        self.assertTrue(os.path.islink(t3_agents))
        self.assertEqual(os.path.realpath(t3_agents), os.path.join(ROOT, "AGENTS.md"))

        res = self.run_installer("antigravity", "--uninstall")
        self.assertEqual(res.returncode, 0, res.stderr)
        self.assertFalse(os.path.lexists(t3_agents))

    def test_symlinked_harness_prints_general_update_hint(self):
        res = self.run_installer("pi")
        self.assertEqual(res.returncode, 0, res.stderr)
        self.assertIn("pull && ", res.stdout)
        self.assertIn("/install.sh\n", res.stdout)
        self.assertNotIn("install.sh antigravity", res.stdout)

    def test_skips_foreign_dangling_symlink_and_replaces_ours(self):
        os.makedirs(self.pi_dir)
        dst = os.path.join(self.pi_dir, "AGENTS.md")
        foreign_target = os.path.join(self.tmp.name, "missing-foreign-agents.md")
        os.symlink(foreign_target, dst)

        res = self.run_installer("pi")
        self.assertEqual(res.returncode, 1)
        self.assertIn("SKIP", res.stderr)
        self.assertEqual(os.readlink(dst), foreign_target)

        res = self.run_installer("pi", "--uninstall")
        self.assertEqual(res.returncode, 0, res.stderr)
        self.assertTrue(os.path.islink(dst))
        self.assertEqual(os.readlink(dst), foreign_target)

        # A dangling symlink pointing into this repo is still ours and gets repaired.
        os.unlink(dst)
        os.symlink(os.path.join(ROOT, "missing-vokstack-file"), dst)
        res = self.run_installer("pi")
        self.assertEqual(res.returncode, 0, res.stderr)
        self.assertEqual(os.path.realpath(dst), os.path.join(ROOT, "AGENTS.md"))


@unittest.skipIf(os.name == "nt", "bash installer test")
class BootstrapInstall(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.upstream = os.path.join(self.tmp.name, "upstream")
        self.install_dir = os.path.join(self.tmp.name, "vokstack")
        self.pi_dir = os.path.join(self.tmp.name, "pi")

        os.makedirs(os.path.join(self.upstream, "skills", "code-change"))
        shutil.copy2(os.path.join(ROOT, "AGENTS.md"), os.path.join(self.upstream, "AGENTS.md"))
        shutil.copy2(INSTALL_SH, os.path.join(self.upstream, "install.sh"))
        shutil.copy2(
            os.path.join(ROOT, "skills", "code-change", "SKILL.md"),
            os.path.join(self.upstream, "skills", "code-change", "SKILL.md"),
        )
        self._git(self.upstream, "init", "-b", "main")
        self._git(self.upstream, "config", "user.email", "test@example.invalid")
        self._git(self.upstream, "config", "user.name", "Test")
        self._git(self.upstream, "add", "AGENTS.md", "install.sh", "skills/code-change/SKILL.md")
        self._git(self.upstream, "commit", "-m", "Initial commit")

    def tearDown(self):
        self.tmp.cleanup()

    def _git(self, cwd, *args):
        subprocess.run(
            ["git", "-C", cwd, *args],
            check=True,
            capture_output=True,
            text=True,
            timeout=15,
        )

    def run_piped(self, *args):
        with open(INSTALL_SH, encoding="utf-8") as fh:
            script = fh.read()
        env = os.environ.copy()
        env["VOKSTACK_DIR"] = self.install_dir
        env["VOKSTACK_REPO"] = self.upstream
        env["PI_CODING_AGENT_DIR"] = self.pi_dir
        env["NO_COLOR"] = "1"
        return subprocess.run(
            ["bash", "-s", "--", *args],
            input=script,
            env=env,
            capture_output=True,
            text=True,
            timeout=15,
        )

    def test_piped_install_clones_when_missing_and_pulls_when_present(self):
        res = self.run_piped("pi")
        self.assertEqual(res.returncode, 0, res.stderr)
        self.assertTrue(os.path.isdir(os.path.join(self.install_dir, ".git")))
        self.assertEqual(
            os.path.realpath(os.path.join(self.pi_dir, "AGENTS.md")),
            os.path.realpath(os.path.join(self.install_dir, "AGENTS.md")),
        )

        # Add a new skill upstream and re-run piped install to verify pull + link.
        new_skill_dir = os.path.join(self.upstream, "skills", "extra-skill")
        os.makedirs(new_skill_dir)
        with open(os.path.join(new_skill_dir, "SKILL.md"), "w", encoding="utf-8") as fh:
            fh.write("# extra\n")
        self._git(self.upstream, "add", "skills/extra-skill/SKILL.md")
        self._git(self.upstream, "commit", "-m", "Add extra skill")

        res = self.run_piped("pi")
        self.assertEqual(res.returncode, 0, res.stderr)
        self.assertTrue(os.path.isfile(os.path.join(self.install_dir, "skills", "extra-skill", "SKILL.md")))
        self.assertTrue(os.path.islink(os.path.join(self.pi_dir, "skills", "extra-skill")))

    def test_piped_install_refuses_non_git_existing_dir(self):
        os.makedirs(self.install_dir)
        marker = os.path.join(self.install_dir, "keep.txt")
        with open(marker, "w", encoding="utf-8") as fh:
            fh.write("user data")

        res = self.run_piped("pi")
        self.assertEqual(res.returncode, 1)
        self.assertIn("not a git repository", res.stderr)
        with open(marker, encoding="utf-8") as fh:
            self.assertEqual(fh.read(), "user data")

    def test_piped_help_does_not_clone(self):
        res = self.run_piped("--help")
        self.assertEqual(res.returncode, 0, res.stderr)
        self.assertFalse(os.path.exists(self.install_dir))


class PowerShellInstallerSync(unittest.TestCase):
    def test_hook_replacement_strings_match_claude_settings(self):
        with open(os.path.join(ROOT, "install.ps1"), encoding="utf-8") as fh:
            ps1 = fh.read()
        with open(os.path.join(ROOT, "adapters", "claude-code", "settings.json"), encoding="utf-8") as fh:
            settings_raw = fh.read()
        for hook in ("receipt-check.py", "pin-context.py"):
            pattern = r'python3 \"${CLAUDE_CONFIG_DIR:-$HOME/.claude}/hooks/%s\"' % hook
            self.assertIn(pattern, ps1)
            self.assertIn(pattern, settings_raw)


@unittest.skipUnless(os.name == "nt", "Windows PowerShell installer test")
class WindowsPowerShellInstall(unittest.TestCase):
    def test_parse_and_iex_isolation_and_install_lifecycle(self):
        ps1_path = os.path.join(ROOT, "install.ps1")
        parse_cmd = (
            "$e=$null; [System.Management.Automation.Language.Parser]::ParseFile("
            f"'{ps1_path}', [ref]$null, [ref]$e) | Out-Null; "
            "if ($e.Count -gt 0) { $e; exit 1 }"
        )
        res = subprocess.run(
            ["powershell", "-NoProfile", "-Command", parse_cmd],
            capture_output=True,
            text=True,
            timeout=15,
        )
        self.assertEqual(res.returncode, 0, res.stderr)

        with tempfile.TemporaryDirectory() as tmp:
            pi_dir = os.path.join(tmp, "pi")
            env = os.environ.copy()
            env["PI_CODING_AGENT_DIR"] = pi_dir
            res = subprocess.run(
                ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", ps1_path, "pi"],
                env=env,
                capture_output=True,
                text=True,
                timeout=30,
            )
            self.assertEqual(res.returncode, 0, res.stderr)
            self.assertTrue(os.path.isfile(os.path.join(pi_dir, "AGENTS.md")))

            res = subprocess.run(
                ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", ps1_path, "pi", "--uninstall"],
                env=env,
                capture_output=True,
                text=True,
                timeout=30,
            )
            self.assertEqual(res.returncode, 0, res.stderr)
            self.assertFalse(os.path.exists(os.path.join(pi_dir, "AGENTS.md")))

            # Verify iex invocation does not pollute caller ErrorActionPreference or functions.
            iso_cmd = (
                "$ErrorActionPreference='Continue'; "
                f"Get-Content -Raw '{ps1_path}' | Invoke-Expression; "
                "if ($ErrorActionPreference -ne 'Continue') { exit 11 }; "
                "if (Get-Command Invoke-Bootstrap -ErrorAction SilentlyContinue) { exit 12 }"
            )
            iso_env = os.environ.copy()
            iso_env["VOKSTACK_DIR"] = os.path.join(tmp, "non-git-dir")
            os.makedirs(iso_env["VOKSTACK_DIR"])
            res = subprocess.run(
                ["powershell", "-NoProfile", "-Command", iso_cmd],
                env=iso_env,
                capture_output=True,
                text=True,
                timeout=30,
            )
            self.assertEqual(res.returncode, 0, res.stderr)


if __name__ == "__main__":
    unittest.main()
