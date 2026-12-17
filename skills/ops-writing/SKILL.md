---
name: ops-writing
description: Load automatically when writing operational documents (runbooks, procedures, incident reviews, timelines, root-cause write-ups, or blameless postmortems) from a plan, diff, notes, or sanitized log excerpts.
---

# Ops writing

Short, low-format Markdown: headings, bullets, code blocks. Plain words, one idea per
sentence. Skip a section that would be empty.

## Safety

- No secrets, vault content, tokens, keys, customer or personal data, raw credential logs.
- Redact with placeholders: `<host>`, `<service>`, `<customer>`, `<ticket>`, `<ip>`.
- If supplied material holds secrets, say so without repeating them.
- Do not store incident details in memory.

## Rules

- Facts and hypotheses stay apart. Unknowns are labeled "not confirmed".
- Never invent timestamps, owners, or certainty.
- Blameless and neutral. Roles, not names.
- Commands are exact, copy-paste ready, with placeholders for hosts, groups, paths, change IDs.
- Call out approval gates. Never suggest disabling a security control as a shortcut.
- A change procedure goes: check, dry run on one target, review, approved apply, verify.

## Runbook

```markdown
# <title>
## Purpose
## Scope            hosts/groups, systems
## Preconditions
## Procedure        bash blocks
## Verification     bash blocks
## Rollback         bash blocks
## Risks
```

## Incident review (while facts are still coming in)

```markdown
# Incident review: <title>
## Summary
## Impact           affected service/users, duration if known
## Timeline         <time>: <event>
## Cause hypotheses hypothesis and its evidence
## Mitigations taken
## Follow-ups       - [ ] <action>
## Open questions
```

## Postmortem (once the facts are sanitized and stable)

```markdown
# Postmortem: <title>
## Summary
## Impact           who/what, duration, severity if known
## Timeline
## Root cause       confirmed cause, or "not confirmed"
## Contributing factors
## Detection
## Response
## Prevention
## Action items     - [ ] <action> (owner: <role>, due: <date or TBD>)
## Open questions
```
