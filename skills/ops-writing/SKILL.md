---
name: ops-writing
description: Draft full runbooks, incident reviews and postmortems. Skip short checklists, command snippets and status updates.
---

# Ops writing

Short, low-format Markdown: headings, bullets, code blocks. Plain words, one idea per
sentence. Use only the relevant template and omit empty sections. Follow the requested format.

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
- Writing a procedure authorizes no execution. Include prerequisites, one approved target,
  review, approved apply, verification, stop conditions and rollback where relevant.
- Separate proposed commands from completed actions. Tie material claims to supplied
  records or observed results. Use only real source identifiers when citing evidence.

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
