---
name: ansible
description: Write, review or troubleshoot Ansible roles, playbooks and AAP/AWX jobs. Skip standalone host administration.
---

# Ansible

The repo wins: match an existing file's conventions exactly (indentation, module-name style, naming, tags). What follows applies to new files and where the repo is silent. Never reformat untouched code inside a functional change.

## The principles in Ansible

- **Own less.** Stop at the first that holds: it does not need to exist; a module does it (`ansible.builtin.*` or a collection already installed); the OS does it (systemd, firewalld, SELinux, dnf); it is already here (a role, handler, default); only then the smallest idempotent role.
- **Declare, don't script.** One module that owns the logic and the idempotency beats a chain of `command` or `shell` tasks, even when the module needs a few more lines of parameters.
- **Fewer moving parts.** `register` a result and use it where it is needed (`result.stdout`, `result.rc`). No `set_fact` that only renames or reshapes a value; shape it inline with `default()`, `ternary`, `map`, `select`.
- **Guard at the edge.** `when`, `changed_when`, and `failed_when` on the task itself. `assert` is for operator inputs at the top of the play or role, not before every step.
- **One pass.** An inline filter chain stays while it reads in one pass. Past that, one `set_fact` with a name that says what the value is.

Use `references/patterns.md` only for a specific module pattern or the relevant
file in `examples/` when scaffolding a role.

## Layout

- Anything deployed from git or a controller is a role. Flat playbooks are for one-offs.
- A new role is `tasks/main.yml`, `defaults/main.yml`, `handlers/`, `files/`, `templates/`, `meta/`, `README.md`, with one tasks file.
- Names use underscores and match: repo, role, variable prefix. A role name says what it does, verb first: `install_filebeat`, `join_ad_sssd`.
- A role owns its variables: every value it reads is `<role>_*` from its defaults. An input without a safe default is `""` and asserted at the top. The playbook maps its inputs to role variables (play `vars:`, or `add_host` in play 1), so a role runs alone from any playbook.

## Playbook shape

- For AAP/AWX surveys or ad-hoc host lists, use Play 1 on `localhost` to assert inputs and `add_host` into named groups, then one play per host type, each running one role. A separate play beats `delegate_to`, `run_once`, and `hostvars` lookups.
- `name`, `hosts`, `become`, `gather_facts` are always explicit. One verb per playbook (`onboard.yml`, `offboard.yml`).
- An environment selector (`prod`/`test`) has no default; assert it. Never `hosts: all` for one tier.

## Tasks

- Every path, package, list, and threshold is a prefixed variable in `defaults/main.yml`.
- YAML block style only, one argument per line, `state:` explicit, FQCN in new code.
- No narrative comments in tasks, defaults, or templates: names and variables explain. An outside constraint (an OS quirk, an upstream bug) gets one line.
- Read every boolean input as `| bool` where it is used: `-e flag=false` is the string `"false"`, which is truthy.
- `command` only when no module exists. Then: a truthful `changed_when`, `failed_when` where the rc lies, and `check_mode: false` on a read-only probe so `--check` still works. `shell` only for an unavoidable pipe. No `ignore_errors`.
- Handlers for restarts. `meta: flush_handlers` before a verify step. Verify at the end.
- `loop_control: label` on loops over result lists.
- No temp files. If a tool forces one, remove it in `block`/`always`.
- Package `state: present`, not `latest`, outside patching.

## Secrets

- `no_log: true` and `diff: false` on anything secret-bearing. A `no_log` task still fails on its rc with a non-secret message.
- A secret comes from vault or a prompt and reaches a command through `environment:`, never argv. Vault the value, never a whole script.
- Never open, decrypt, or `--diff` a vault file without approval.

## Risky surfaces

These get a precheck, a backup, a validation step, a rollback note, and an explicit approval flag: sudoers, PAM, SSH, SSSD/LDAP/Kerberos, firewall, SELinux, crypto policy, repositories, patching, kernel, bootloader, reboots, filesystems and LVM, monitoring and backup agents, privileged cron and systemd units, databases.

- SELinux stays enforcing: ship a policy module, never `setenforce 0`.
- Validate before reload: `visudo -cf`, `sshd -t`, the service's own config check.
- Never an unconditional reboot. Branch on facts for OS major versions.

## Validation before done

- Respect plan-only and no-run instructions. Drafting a playbook grants no execution rights.
- Use applicable local checks (`ansible-playbook --syntax-check`, `ansible-lint`). Verify unfamiliar module options
  with `ansible-doc <module>` on the intended runtime.
- Ask with one short, simple, standalone command before sudo or remote operations,
  including check mode (never chain unrelated setup or checks into the approval).
  Review tasks that run even under `--check`. Use `--diff` only for non-sensitive output.
- With approval, start on one scoped target, review predicted changes, then apply
  only as authorized. Verify actual state and idempotence before expanding.
  Report observed results and any untested hosts or runtimes separately.

## Debugging

- Trace the exact message, line and variable to the failing task.
- An injected empty value beats a mapped default. Look for empty strings from surveys or extra vars before blaming the mapping.
- A rename is a graph, not a find-and-replace: list every producer and consumer (surveys, defaults, templates, docs) and change them in one pass.
- Inspect your diff first, then check for changes in inputs and runtime.
