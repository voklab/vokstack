#!/usr/bin/env python3
"""Stop hook: no silent, unchecked change.

When a turn changed a file, the reply must rest on something: a command that ran after
the last change, or a plain statement of what was not run. The stop is blocked once when
neither is there, or when the last command failed and the reply does not say so.

It does not parse claims, and it does not know one tool from another. Any command that is
not plain file or text handling counts as "something ran". A pipe without pipefail does
not count, because it hides the exit status. Edits and commands inside a subagent are not
seen. Any error exits 0 (fail open), and stop_hook_active prevents a block loop.
"""
import json
import re
import sys

WRAPPER = re.compile(
    r"(?:(?:sudo|time|nice|nohup|env|command|exec|timeout\s+\S+|uv\s+run|poetry\s+run|"
    r"pipenv\s+run|hatch\s+run|npx|pnpm\s+exec|bundle\s+exec)\s+|[A-Za-z_]\w*=\S*\s+)+"
)
FILE_HANDLING = {
    "cat", "less", "head", "tail", "grep", "rg", "ls", "find", "tree", "echo", "printf", "cd",
    "pwd", "git", "pip", "pip3", "apt", "apt-get", "dnf", "yum", "brew", "mkdir", "touch", "rm",
    "cp", "mv", "ln", "chmod", "chown", "sed", "awk", "sort", "uniq", "cut", "tr", "wc", "stat",
    "file", "which", "type", "test", "[", "export", "source", "set", "exit", "true", "tee",
    "date", "sleep", "du", "df",
}
NOT_A_RUN = re.compile(
    r"^(?:npm|pnpm|yarn|bun|cargo|uv|poetry|go|gem|composer)\s+(?:install|add|get|i|update)\b"
    r"|\s--(?:help|version)\b"
)
IGNORES_FAILURE = re.compile(r"^(?:true|:|echo\b)")
CHANGES = re.compile(
    r"^(?:sed\s+(?:-\S+\s+)*-i|perl\s+-\S*i|patch\b|"
    r"git\s+(?:apply|restore|merge|rebase|cherry-pick|pull|stash\s+(?:pop|apply)|reset\s+--hard)\b)"
    r"|^(?:cat|echo|printf)\b[^|]*>>?\s*(?!/tmp/|/dev/)[\w./~$-]"
)
EDIT_TOOLS = {"Edit", "Write", "MultiEdit", "NotebookEdit"}
PROSE_FILE = re.compile(r"\.(?:md|rst|adoc)$", re.IGNORECASE)
RUN_VERB = r"(?:run|re-?run|ran|check|test|verify|confirm|execute)\w*"
SAYS_NOT_RUN = re.compile(
    r"\bnot (?:been )?" + RUN_VERB + r"\b|"
    r"\b(?:did|have|could|can)(?:n'?t| ?not|'t)(?: \w+){0,3}? (?<!\bthe )" + RUN_VERB + r"\b|"
    r"\bunable to " + RUN_VERB + r"\b|\bun(?:tested|verified|checked)\b|"
    r"\bnothing (?:was )?(?:run|ran|to run|to check)\b|\bno (?:check|test|command)s? (?:was |were )?(?:run|ran)\b|"
    r"\bre-?read the diff\b",
    re.IGNORECASE,
)
SAYS_FAILED = re.compile(
    r"(?<!\bno )(?<!\b0 )(?<!\bzero )(?<!\bwithout )\b(?:fail\w*|errors?|broken|red|not passing|does not pass|doesn't pass)\b",
    re.IGNORECASE,
)
SYSTEM_PREFIXES = ("<system-reminder", "<command-", "<local-command", "<task-notification",
                   "<user-prompt-submit-hook", "[SYSTEM NOTIFICATION", "[Request interrupted",
                   "Caveat: The messages below")


def blocks(entry):
    message = entry.get("message")
    content = message.get("content") if isinstance(message, dict) else None
    if isinstance(content, str):
        return [{"type": "text", "text": content}]
    return [b for b in content if isinstance(b, dict)] if isinstance(content, list) else []


def is_prompt(entry):
    if entry.get("type") != "user" or entry.get("isMeta") or entry.get("isCompactSummary"):
        return False
    parts = blocks(entry)
    if any(b.get("type") == "tool_result" for b in parts):
        return False
    text = "\n".join(b.get("text") or "" for b in parts if b.get("type") == "text").strip()
    return bool(text) and not text.startswith(SYSTEM_PREFIXES)


def read_command(command):
    """Return (ran something whose exit status reaches the caller, changed a file)."""
    parts = re.split(r"\s*(\|\||&&|;|\||\n)\s*", command.strip())
    pipes_fail = "pipefail" in command or "PIPESTATUS" in command
    ran = changed = False
    for i in range(0, len(parts), 2):
        segment = parts[i].strip().lstrip("({ ")
        wrapped = WRAPPER.match(segment)
        if wrapped:
            segment = segment[wrapped.end():]
        program = segment.split(" ", 1)[0].rsplit("/", 1)[-1]
        if CHANGES.search(segment):
            changed = True
        if not program or program in FILE_HANDLING or NOT_A_RUN.search(segment):
            continue
        operator = parts[i + 1] if i + 1 < len(parts) else ""
        following = parts[i + 2].strip() if i + 2 < len(parts) else ""
        hidden = (operator == "|" and not pipes_fail) or (operator == "||" and IGNORES_FAILURE.match(following))
        ran = ran or not hidden
    return ran, changed


def judge(data):
    if data.get("stop_hook_active"):
        return None
    entries = []
    with open(data["transcript_path"], encoding="utf-8") as fh:
        for line in fh:
            try:
                entry = json.loads(line)
            except ValueError:
                continue
            if isinstance(entry, dict) and not entry.get("isSidechain"):
                entries.append(entry)

    start = max((i for i, e in enumerate(entries) if is_prompt(e)), default=-1)
    last_text, changed, last_run = "", False, None
    passed = {}
    for entry in entries[start + 1:]:
        for b in blocks(entry):
            kind = b.get("type")
            if kind == "text" and entry.get("type") == "assistant":
                last_text = b.get("text") or ""
            elif kind == "tool_use":
                tool_input = b.get("input") if isinstance(b.get("input"), dict) else {}
                if b.get("name") in EDIT_TOOLS:
                    if not PROSE_FILE.search(str(tool_input.get("file_path") or "")):
                        changed, last_run = True, None
                elif b.get("name") == "Bash":
                    ran, changes = read_command(str(tool_input.get("command") or ""))
                    if changes:
                        changed, last_run = True, None
                    elif ran:
                        last_run = b.get("id")
            elif kind == "tool_result":
                passed[b.get("tool_use_id")] = not b.get("is_error", False)
    if not changed:
        return None

    final = data.get("last_assistant_message")
    if not isinstance(final, str) or not final.strip():
        final = last_text
    if last_run is not None:
        if passed.get(last_run, True) or SAYS_FAILED.search(final):
            return None
        return "The last command after the change failed and the reply does not say so. Report the real result."
    if final.rstrip().endswith("?") or SAYS_NOT_RUN.search(final):
        return None
    return (
        "Files changed and nothing ran after the last change. Run the cheapest check that "
        "covers the change, or say in the reply what was not run. To keep output short "
        "without hiding the exit status: set -o pipefail; <command> 2>&1 | tail -n 30"
    )

def main():
    try:
        reason = judge(json.load(sys.stdin))
    except Exception:
        return 0
    if reason:
        print(json.dumps({"decision": "block", "reason": reason}))
    return 0


if __name__ == "__main__":
    sys.exit(main())
