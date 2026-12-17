#!/usr/bin/env python3
"""SessionStart hook (matcher: compact): pin my prompts verbatim after compaction.

A compaction summary paraphrases, so exact constraints in my prompts ("never X", a path,
a number) can drift. This hook reads the session transcript, which Claude Code keeps whole
on disk, and re-adds the prompts I typed, plus the transcript path for exact lookup.

Budget: MAX_CHARS in total. The first prompt (the task) and the newest prompts are kept.
A prompt that is too long keeps its start and its end, and skipped prompts are counted. Any read or
parse error exits 0 with no output (fail open).
"""
import json
import sys

MAX_CHARS = 6000
FIRST_MAX = MAX_CHARS // 3
ONE_MAX = MAX_CHARS // 6
SYSTEM_PREFIXES = ("<system-reminder", "<command-", "<local-command", "<task-notification",
                   "<user-prompt-submit-hook", "[SYSTEM NOTIFICATION", "[Request interrupted",
                   "Caveat: The messages below")


def prompt_text(entry):
    if not isinstance(entry, dict) or entry.get("isSidechain") or entry.get("isMeta") or entry.get("isCompactSummary"):
        return None
    if entry.get("type") == "user":
        message = entry.get("message")
        content = message.get("content") if isinstance(message, dict) else None
        if isinstance(content, list):
            if any(isinstance(b, dict) and b.get("type") == "tool_result" for b in content):
                return None
            content = "\n".join(
                b.get("text", "") for b in content if isinstance(b, dict) and b.get("type") == "text"
            )
    elif entry.get("type") == "queue-operation" and entry.get("operation") == "enqueue":
        content = entry.get("content")
    else:
        return None
    if not isinstance(content, str):
        return None
    text = content.strip()
    if not text or text.startswith(SYSTEM_PREFIXES):
        return None
    return text


def cut(text, limit):
    if len(text) <= limit:
        return text
    half = limit // 2
    return "%s\n[cut: %d characters left out here; the full text is in the transcript]\n%s" % (
        text[:half], len(text) - 2 * half, text[-half:])


def select(prompts):
    first, rest = cut(prompts[0], FIRST_MAX), prompts[1:]
    budget = MAX_CHARS - len(first)
    tail = []
    for prompt in reversed(rest):
        prompt = cut(prompt, ONE_MAX)
        if len(prompt) > budget:
            break
        tail.insert(0, prompt)
        budget -= len(prompt)
    return [first] + tail, len(rest) - len(tail)


def main():
    try:
        data = json.load(sys.stdin)
        path = data["transcript_path"]
        prompts = []
        with open(path, encoding="utf-8") as fh:
            for line in fh:
                try:
                    text = prompt_text(json.loads(line))
                except ValueError:
                    continue
                if text and (not prompts or prompts[-1] != text):
                    prompts.append(text)
    except Exception:
        return 0
    if not prompts:
        return 0

    kept, omitted = select(prompts)
    parts = [
        "Pinned after compaction: the user's own prompts in this session, verbatim, oldest "
        "first. They outrank the compaction summary where the two differ.",
    ]
    for i, prompt in enumerate(kept):
        parts.append("--- prompt %d ---\n%s" % (i + 1 + (omitted if i else 0), prompt))
        if i == 0 and omitted:
            parts.append("--- %d middle prompt(s) omitted; read them in the transcript ---" % omitted)
    parts.append(
        "Full session history, verbatim (JSONL): %s . For exact earlier output, decisions, or "
        "paths, search it with grep or jq instead of re-running a command or guessing." % path
    )
    parts.append(
        "Compaction just ran, so this thread is getting long. Mention it briefly in your next "
        "reply and offer a fresh-thread handoff summary at the next milestone boundary."
    )
    out = {"hookSpecificOutput": {"hookEventName": "SessionStart", "additionalContext": "\n\n".join(parts)}}
    print(json.dumps(out))
    return 0


if __name__ == "__main__":
    sys.exit(main())
