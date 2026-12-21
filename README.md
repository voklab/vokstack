# vokstack

My personal agent stack: one global rules file, six skills, a shared permission policy,
and setup for Claude Code, Codex CLI, Cursor, OpenCode, Pi, and Antigravity CLI (plus T3
Code through any of them).

Built for daily sysadmin and ICT infrastructure work and software engineering. It keeps
coding agents focused on solving the whole problem with minimal code to maintain and
proving the result works. Core rules and coding skills are language-agnostic,
harness-agnostic, and model-agnostic, and stay short so they do not eat your context
window (or your token budget ;)).

## Install

Run once to install, or re-run anytime to update and add newly installed harnesses (the
installer clones or pulls `~/.vokstack` automatically and is safe to run repeatedly):

**macOS / Linux / WSL:**

```bash
curl -fsSL https://raw.githubusercontent.com/voklab/vokstack/main/install.sh | bash
```

**Windows (PowerShell 5.1+ / 7+):**

```powershell
irm https://raw.githubusercontent.com/voklab/vokstack/main/install.ps1 | iex
```

Prefer to inspect before running? Clone first, review `install.sh` (or `install.ps1`),
then run `~/.vokstack/install.sh` (or `powershell -ExecutionPolicy Bypass -File "$HOME\.vokstack\install.ps1"`):

```bash
git clone https://github.com/voklab/vokstack.git ~/.vokstack
```

Or skip the prompt and install specific harnesses directly (existing `[linked]` harnesses
stay intact):

```bash
# macOS / Linux / WSL (targets: claude-code, codex, cursor, opencode, pi, antigravity, all)
~/.vokstack/install.sh claude-code
~/.vokstack/install.sh all
```

```powershell
# Windows PowerShell (same target names)
powershell -ExecutionPolicy Bypass -File "$HOME\.vokstack\install.ps1" claude-code
powershell -ExecutionPolicy Bypass -File "$HOME\.vokstack\install.ps1" all
```

Both installers link into `~/.vokstack` and never overwrite files they did not create
(printing `SKIP` and exiting `1` on conflicts, `MERGE` on existing JSON configs).
Antigravity skills are copied into `~/.gemini/config/skills/` because Antigravity's file
reader blocks symlinked skills whose target resolves outside its config directory; those
managed copies are overwritten on update. On Windows without Developer Mode, skill folders
use directory junctions and single files fall back to tracked copies (`.managed-copies`).
Hooks and tests require Python 3.

**Before installing (opinionated defaults):**

- **Local auto-commits:** [AGENTS.md](AGENTS.md) tells agents to commit completed, verified changes locally (staging by explicit path, never pushing without approval, skipping failed or exploratory work).
- **No agent attribution:** [adapters/claude-code/settings.json](adapters/claude-code/settings.json) disables commit and PR attribution lines.
- **Manual JSON merges:** if a harness config (`~/.claude/settings.json`, `~/.cursor/cli-config.json`, `~/.config/opencode/opencode.json`, `~/.gemini/antigravity-cli/settings.json`) already exists, the installer prints `MERGE` and leaves it untouched. Permissions and hooks in that file stay inactive until you merge the adapter entries by hand (or ask your agent to show the diff and merge them).
- **Claude Code hooks:** `receipt-check.py` (Stop hook) checks that a verification command ran after edits, and `pin-context.py` (SessionStart compact hook) reads the local transcript to re-inject up to ~6,000 characters of recent user prompts after compaction.

### For agents

Want your coding agent to install it for you? Paste this into a session:

```text
Install vokstack from https://github.com/voklab/vokstack.git into ~/.vokstack (or git pull if it already exists), then run install.sh (macOS/Linux) or install.ps1 (Windows PowerShell) for the harness you are running in. Never overwrite files reported as SKIP; if it reports MERGE on an existing config, show me the diff and ask before merging.
```

### Just want the skills (or rules)?

Skip the installer and copy only what you want into your harness's skills directory
(`~/.claude/skills`, `~/.agents/skills` for Codex, `~/.cursor/skills`, `~/.config/opencode/skills`,
`~/.pi/agent/skills`, or `~/.gemini/config/skills`):

```bash
# macOS / Linux (swap the destination for your harness)
mkdir -p ~/.claude/skills && cp -r ~/.vokstack/skills/* ~/.claude/skills/

# Cherry-pick one skill
cp -r ~/.vokstack/skills/code-change ~/.claude/skills/
```

```powershell
# Windows PowerShell
New-Item -ItemType Directory -Force "$HOME\.claude\skills" | Out-Null; Copy-Item -Recurse "$HOME\.vokstack\skills\*" "$HOME\.claude\skills\"
```

Only want the reply style or the ten principles? Copy the `## Replies` or `## Principles`
section straight from [AGENTS.md](AGENTS.md) into your own global instructions file.

## Skills

The global rules direct agents to the most relevant skill for non-trivial work.
With skills alone, automatic selection depends on the harness and model. Each skill
works on its own, with optional references for specific questions. To call one
explicitly, use `/<skill>` in Claude Code, Cursor, OpenCode, and Antigravity, `$<skill>`
in Codex CLI, or `/skill:<skill>` in Pi.

- **`/code-change`** scopes work before editing, blocks overbuilding, and pushes loose lifecycle flags into explicit states.
- **`/codebase-navigation`** locates ownership paths without reading the whole repo, traces failures using available evidence, and audits implicit state machines.
- **`/testing-strategy`** picks tests by risk (including state transitions), confirms regressions when safe, and treats flaky tests as defects.
- **`/ops-writing`** writes sanitized runbooks, incident reviews, and blameless postmortems.
- **`/ansible`** covers idempotent roles, playbooks and scoped validation on approved targets.
- **`/memory-curation`** verifies recalled memories against live state, fixes stale entries, and proposes durable rules for approval.

## The ten principles

The full rules live in [AGENTS.md](AGENTS.md):

- **Read first.** Find the code that owns the behavior before editing, and match existing conventions.
- **Own less.** Maintain as little logic as possible. Reuse existing code, platform features, or the standard library before writing new code.
- **Declare, don't script.** State the end state and let the tool handle how to get there safely on repeat runs.
- **Fewer moving parts.** Avoid pass-through variables, wrapper layers, and abstractions before a third real use.
- **One pass.** Write code that reads cleanly from top to bottom with straight control flow and early returns.
- **Data first.** Get the data shape right before writing logic, model lifecycles as explicit states rather than loose flags, and measure before optimizing.
- **Names over comments.** Let clear names explain the code. Use comments only for outside constraints or deliberate limits.
- **Guard at the edge.** Validate inputs where they enter, trust them inside, and never swallow errors.
- **Bound the outside.** Set timeouts on network and subprocess calls, cap retries on safe operations, and clean up on every path.
- **Prove it.** Define what done means before editing, then run the check and report what actually happened.

## Harness support

`✓` enforced  ·  `~` manual or partial  ·  `-` prose only

| Harness | Global rules | Skills | Command rules | Secret reads | Hooks |
|---|---|---|---|---|---|
| Claude Code | ✓ | ✓ | ✓ (deny + ask) | ✓ | ✓ |
| Codex CLI | ✓ | ✓ | ✓ (deny + ask) | - (sandbox) | - |
| Cursor | ~ (copy to User Rules) | ✓ | ~ (deny only) | ~ (deny only) | - |
| OpenCode | ✓ | ✓ | ✓ (deny + ask) | ✓ | - |
| Pi | ✓ | ✓ | - | - | - |
| Antigravity (`agy`) | ✓ | ✓ | ✓ (deny + ask) | - (sandbox) | - |

Using T3 Code? T3 Code delegates rules, skills, permissions, and hooks to whichever
provider harness you run per thread, so installing your provider(s) above (or `all`) sets
it up automatically. For T3 Code's isolated Antigravity provider
(`~/.t3/userdata/providers/antigravity/*/config/`), the installer also links `AGENTS.md`
into each provider `config/` directory alongside T3 Code's `skills` symlink; because T3
Code manages `antigravity-acp/settings.json` itself, command rules in T3 Code's
Antigravity sessions are prose-enforced via `AGENTS.md` while standalone `agy` enforces
`settings.json`.

Anything marked `-` still follows `AGENTS.md` as instructions, just without mechanical
enforcement. `install.sh` prints every path it links or copies.

Practical limits:

- Permission rules are guard rails, not a sandbox. You should be running your agents isolated regardless :).
- Secret-file deny rules block the agent's built-in file reader, not shell commands like `cat` or scripts opening files directly.
- The stop hook (`receipt-check.py`) checks that some command ran after the last file edit (or that the agent admitted it did not run one). It does not judge if it was the right test, skips subagents, and blocks at most once per turn so it never loops.
- The post-compaction hook (`pin-context.py`) re-injects up to ~6,000 characters of recent user prompts from the local transcript after compaction so constraints survive context summaries.
- No command `allow` rules ship by default (`adapters/opencode/opencode.json` sets `"read": { "*": "allow" }` as OpenCode's baseline before `ask` and `deny` overrides). `ansible-playbook` and `ssh` stay out of `ask` so you can allow safe subforms like `--syntax-check`.

## Update

Pull and re-run the installer (or re-run the install one-liner above). This refreshes
copied skills (Antigravity, or Windows without Developer Mode), links any newly added
skills, and prints `MERGE` if an adapter JSON config changed:

**macOS / Linux / WSL:**

```bash
git -C ~/.vokstack pull && ~/.vokstack/install.sh
```

**Windows (PowerShell 5.1+ / 7+):**

```powershell
git -C "$HOME\.vokstack" pull; if ($LASTEXITCODE -eq 0) { powershell -ExecutionPolicy Bypass -File "$HOME\.vokstack\install.ps1" }
```

If you only use symlinked harnesses and no new skills or configs were added,
`git -C ~/.vokstack pull` alone updates existing files immediately.

## Uninstall

Remove vokstack links interactively, or pass specific harness names (or `all`):

**macOS / Linux / WSL:**

```bash
~/.vokstack/install.sh --uninstall
~/.vokstack/install.sh all --uninstall
```

**Windows (PowerShell 5.1+ / 7+):**

```powershell
powershell -ExecutionPolicy Bypass -File "$HOME\.vokstack\install.ps1" --uninstall
powershell -ExecutionPolicy Bypass -File "$HOME\.vokstack\install.ps1" all --uninstall
```

Only links and managed copies created by vokstack are removed. JSON config files
(`settings.json`, `cli-config.json`, `opencode.json`) stay in place so your own settings
are never deleted; remove vokstack entries from them by hand if needed, then delete
`~/.vokstack` to remove the repo itself.

## Checks

```bash
python3 -m unittest discover -s tests
bash -n install.sh
```

## License

MIT
